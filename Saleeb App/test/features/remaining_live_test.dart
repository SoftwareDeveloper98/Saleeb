@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/data/remote_interaction_repository.dart';
import 'package:saleeb_app/features/competition/data/remote_competition_repository.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';
import 'package:saleeb_app/features/families/data/remote_family_repository.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/rewards/data/remote_rewards_repository.dart';
import 'package:saleeb_app/features/settings/data/remote_about_info_repository.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';
import 'package:saleeb_app/features/staff/data/remote_staff_repository.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _admin = String.fromEnvironment('LIVE_ADMIN');
const _pw = String.fromEnvironment('LIVE_PASSWORD');
const _adminPw = String.fromEnvironment('LIVE_ADMIN_PASSWORD');

Future<(Dio, AppUser)> _login(String id, String pw) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  final skip = _student.isEmpty || _staff.isEmpty || _admin.isEmpty ? 'needs LIVE_USER, LIVE_STAFF, LIVE_ADMIN' : null;

  test('live family, staff, competition, rewards, about, interaction, unsupported', skip: skip, () async {
    final (ds, us) = await _login(_student, _pw);
    final (dm, um) = await _login(_staff, _pw);
    final (da, ua) = await _login(_admin, _adminPw);

    // ---- families (admin)
    final fams = RemoteFamilyRepository(da);
    final list = (await fams.families(ua)).valueOrNull!;
    expect(list, isNotEmpty);
    final famId = us.familyId!;
    final detail = (await fams.detail(ua, famId)).valueOrNull!;
    expect(detail.members.any((m) => m.id == us.id), isTrue);
    expect(detail.family.stats.students, greaterThan(0));
    final created = (await fams.create(ua, const FamilyDraft(name: 'أسرة اختبار الـlive', tagline: 't'))).valueOrNull!;
    expect((await fams.update(ua, created.id, const FamilyDraft(name: 'أسرة اختبار 2'))).valueOrNull!.name, 'أسرة اختبار 2');
    expect((await fams.setEnabled(ua, created.id, false)).failureOrNull, isNull);
    final cands = (await fams.candidates(ua, created.id)).valueOrNull!;
    final servant = cands.firstWhere((c) => c.role == UserRole.servant);
    expect((await fams.assign(ua, familyId: created.id, userId: servant.id, role: UserRole.servant)).failureOrNull, isNull);
    expect((await fams.detail(ua, created.id)).valueOrNull!.members.map((m) => m.id), contains(servant.id));
    expect((await fams.delete(ua, created.id)).isErr, isTrue, reason: 'not empty -> server refuses');
    expect((await fams.remove(ua, familyId: created.id, userId: servant.id)).failureOrNull, isNull);
    expect((await fams.delete(ua, created.id)).failureOrNull, isNull);
    expect((await fams.structure(ua)).valueOrNull, isNotEmpty);
    expect((await RemoteFamilyRepository(ds).create(us, const FamilyDraft(name: 'x'))).isErr, isTrue, reason: 'student cannot create families');

    // ---- staff
    final staff = RemoteStaffRepository(dm, () => um.familyId);
    final studs = (await staff.students(um.id)).valueOrNull!;
    expect(studs, isNotEmpty);
    final one = (await staff.student(um.id, studs.first.id)).valueOrNull!;
    expect(one.row.id, studs.first.id);
    final before = one.row.balance;
    expect((await staff.awardPoints(actorId: um.id, studentId: one.row.id, amount: 5, reason: 'اختبار')).failureOrNull, isNull);
    expect((await staff.student(um.id, one.row.id)).valueOrNull!.row.balance, before + 5);
    expect((await staff.classes(um.id)).valueOrNull, isNotNull);
    expect((await staff.families(um.id)).valueOrNull, isNotNull);

    // ---- competition + rewards (student)
    final board = (await RemoteCompetitionRepository(ds, () => us.familyId).getLeaderboard(studentId: us.id, period: LeaderboardPeriod.month)).valueOrNull!;
    expect(board.entries, isNotEmpty);
    final rew = RemoteRewardsRepository(ds, () => us.familyId);
    expect((await rew.getBalance(us.id)).valueOrNull, isNotNull);
    expect((await rew.getRewards()).valueOrNull, isNotNull);

    // ---- about (public read, admin write)
    final about = RemoteAboutInfoRepository(da);
    final rows = await about.entries();
    expect(rows.any((e) => e.id == 'flavor'), isTrue);
    expect(rows.any((e) => e.id == 'mockNotice'), isFalse);
    final custom = [
      ...rows,
      const AboutEntry(id: 'live-test', titleAr: 'عنوان', titleEn: 'Title', valueAr: 'قيمة', valueEn: 'Value'),
    ];
    expect((await about.save(ua, custom)).failureOrNull, isNull);
    expect((await about.entries()).any((e) => e.id == 'live-test' && e.titleAr == 'عنوان'), isTrue);
    expect((await RemoteAboutInfoRepository(ds).save(us, custom)).isErr, isTrue, reason: 'student cannot edit');
    expect((await about.save(ua, rows)).failureOrNull, isNull);
    expect((await about.entries()).any((e) => e.id == 'live-test'), isFalse);

    // ---- interaction: grants + unsupported
    final inter = RemoteInteractionRepository(dm, () => um.familyId);
    final ps = (await inter.publishStudents(um, famId)).valueOrNull!;
    final target = ps.first;
    expect((await inter.setStudentPublishing(um, familyId: famId, studentId: target.id, community: true)).failureOrNull, isNull);
    expect((await inter.publishStudents(um, famId)).valueOrNull!.firstWhere((s) => s.id == target.id).community, isTrue);
    expect((await inter.setStudentPublishing(um, familyId: famId, studentId: target.id, community: false)).failureOrNull, isNull);
    expect((await inter.publishStudents(um, famId)).valueOrNull!.firstWhere((s) => s.id == target.id).community, isFalse);


  });
}
