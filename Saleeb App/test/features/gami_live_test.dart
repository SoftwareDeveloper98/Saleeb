@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/gamification/data/remote_gami_repository.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(RemoteGamiRepository, dynamic)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (RemoteGamiRepository(dio), user);
}

void main() {
  test('live gamification', skip: _student.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (stu, su) = await _login(_student);
    final (mgr, mu) = await _login(_staff);
    final fam = su.familyId as String;

    // manager creates + publishes a challenge that needs review
    final created = await mgr.saveChallenge(mu, Challenge(id: '', familyId: fam, titleAr: 'تحدي اختبار حي', descAr: 'x', points: 25, start: DateTime.now().toUtc().subtract(const Duration(hours: 1)), end: DateTime.now().toUtc().add(const Duration(days: 2)), approvalRequired: true, status: GStatus.draft, createdAt: DateTime.now().toUtc()));
    expect(created.failureOrNull, isNull);
    final ch = created.valueOrNull!;
    expect((await mgr.setChallengeStatus(mu, ch.id, GStatus.active)).failureOrNull, isNull);

    // student sees it as submit-able, submits, state becomes underReview
    final before = (await stu.myChallenges(su)).valueOrNull!.firstWhere((c) => c.challenge.id == ch.id);
    expect(before.canSubmit, isTrue);
    final ov0 = (await stu.overview(su)).valueOrNull!;
    final sub = await stu.submit(su, ch.id, note: 'عملتها');
    expect(sub.failureOrNull, isNull);
    expect(sub.valueOrNull!.state, MyState.underReview);
    // second submit is refused by the server
    expect((await stu.submit(su, ch.id, note: 'again')).isErr, isTrue);

    // manager reviews -> points awarded exactly once
    final pending = (await mgr.submissions(mu, fam)).valueOrNull!.where((s) => s.challenge.id == ch.id && s.submission.status == SubStatus.submitted).toList();
    expect(pending, hasLength(1));
    expect((await mgr.review(mu, pending.single.submission.id, approve: true)).failureOrNull, isNull);
    expect((await mgr.review(mu, pending.single.submission.id, approve: true)).isErr, isTrue);
    final ov1 = (await stu.overview(su)).valueOrNull!;
    expect(ov1.totalPoints, ov0.totalPoints + 25);
    expect((await stu.challengeFor(su, ch.id)).valueOrNull!.state, MyState.completed);

    // ledger, boards, achievements, stats
    final ledger = (await mgr.ledger(mu, fam)).valueOrNull!;
    expect(ledger.any((t) => t.studentId == su.id && t.amount == 25), isTrue);
    final board = (await stu.studentBoard(su, family: true, period: Period.all)).valueOrNull!;
    expect(board.rows, isNotEmpty);
    expect(board.rows.first.entry.rank, 1);
    final stats = (await mgr.stats(mu, fam)).valueOrNull!;
    // ignore: avoid_print
    print('overview total=${ov1.totalPoints} famRank=${ov1.familyRank} board=${board.rows.length} stats approved=${stats.approved} pointsAwarded=${stats.pointsAwarded}');
    expect(stats.approved, greaterThan(0));

    // manual award + adjustment
    expect((await mgr.distribute(mu, fam, su.id, 5, 'مكافأة اختبار')).failureOrNull, isNull);
    expect((await mgr.adjust(mu, fam, su.id, -5, 'تصحيح اختبار')).failureOrNull, isNull);
    expect((await stu.overview(su)).valueOrNull!.totalPoints, ov1.totalPoints);

    // competition round trip
    final comp = (await mgr.saveCompetition(mu, Competition(id: '', familyId: fam, titleAr: 'مسابقة اختبار', start: DateTime.now().toUtc(), end: DateTime.now().toUtc().add(const Duration(days: 3)), createdAt: DateTime.now().toUtc(), prizePoints: const [50]))).valueOrNull!;
    expect((await mgr.setCompetitionStatus(mu, comp.id, GStatus.active)).failureOrNull, isNull);
    expect((await stu.myCompetitions(su)).valueOrNull!.any((c) => c.id == comp.id && c.status == GStatus.active), isTrue);
    expect((await mgr.deleteCompetition(mu, comp.id)).failureOrNull, isNull);

    // rich fields round-trip + join + competition board + extra statuses
    final comp2 = (await mgr.saveCompetition(mu, Competition(id: '', familyId: fam, titleAr: 'مسابقة غنية', titleEn: 'Rich', start: DateTime.now().toUtc().subtract(const Duration(hours: 1)), end: DateTime.now().toUtc().add(const Duration(days: 3)), createdAt: DateTime.now().toUtc(), prizePoints: const [30, 20], autoEnroll: false, milestones: const [10, 20]))).valueOrNull!;
    expect(comp2.titleEn, 'Rich');
    expect(comp2.prizePoints, [30, 20]);
    expect(comp2.autoEnroll, isFalse);
    expect((await mgr.setCompetitionStatus(mu, comp2.id, GStatus.active)).failureOrNull, isNull);
    expect((await stu.joinedCompetitionIds(su)).valueOrNull!.contains(comp2.id), isFalse);
    expect((await stu.joinCompetition(su, comp2.id)).failureOrNull, isNull);
    expect((await stu.joinedCompetitionIds(su)).valueOrNull!.contains(comp2.id), isTrue);
    expect((await stu.studentBoard(su, family: true, period: Period.all, competitionId: comp2.id)).failureOrNull, isNull);
    expect((await mgr.setCompetitionStatus(mu, comp2.id, GStatus.paused)).failureOrNull, isNull);
    expect((await mgr.publishResults(mu, comp2.id)).isErr, isTrue); // not ended yet
    expect((await mgr.deleteCompetition(mu, comp2.id)).failureOrNull, isNull);
    final cross = await mgr.saveCompetition(mu, Competition(id: '', familyId: fam, titleAr: 'x', scope: CompScope.crossFamily, start: DateTime.now().toUtc(), end: DateTime.now().toUtc().add(const Duration(days: 1)), createdAt: DateTime.now().toUtc()));
    expect(cross.failureOrNull, isNot(isA<ApiUnsupportedFailure>()));
    expect(cross.isErr, isTrue); // needs the cross-family permission and at least two families

    // config round trip, audit trail, achievements of another student
    final cfg = (await mgr.config(mu, fam)).valueOrNull!;
    expect((await mgr.saveConfig(mu, cfg.copyWith(reminderHours: 12, servantMaxPoints: 111))).failureOrNull, isNull);
    final cfg2 = (await mgr.config(mu, fam)).valueOrNull!;
    expect(cfg2.reminderHours, 12);
    expect(cfg2.servantMaxPoints, 111);
    expect((await mgr.audit(mu, fam)).valueOrNull!, isNotEmpty);
    expect((await mgr.achievementsOf(mu, su.id)).failureOrNull, isNull);

    // a challenge for named students; pending submission can be cancelled
    final targeted = (await mgr.saveChallenge(mu, Challenge(id: '', familyId: fam, titleAr: 'تحدي مخصص', points: 5, studentIds: [su.id as String], start: DateTime.now().toUtc().subtract(const Duration(hours: 1)), end: DateTime.now().toUtc().add(const Duration(days: 2)), approvalRequired: true, createdAt: DateTime.now().toUtc()))).valueOrNull!;
    expect(targeted.studentIds, [su.id]);
    expect((await mgr.setChallengeStatus(mu, targeted.id, GStatus.active)).failureOrNull, isNull);
    expect((await stu.submit(su, targeted.id, note: 'ok')).failureOrNull, isNull);
    expect((await stu.cancelParticipation(su, targeted.id)).valueOrNull!.state, MyState.joined); // cancelled → open again
    expect((await mgr.deleteChallenge(mu, targeted.id)).failureOrNull, isNull);

    // student cannot use manager endpoints
    expect((await stu.distribute(su, fam, su.id, 100, 'cheat')).isErr, isTrue);
    expect((await stu.audit(su, fam)).isErr, isTrue);
  });
}
