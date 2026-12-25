@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/accounts/data/remote_accounts_repository.dart';
import 'package:saleeb_app/features/accounts/data/remote_reset_repository.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/data/remote_user_admin_repository.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/features/gamification/data/remote_gami_repository.dart';

const _staff = String.fromEnvironment('LIVE_STAFF');
const _student = String.fromEnvironment('LIVE_USER');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(Dio, AppUser)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  final skip = _staff.isEmpty || _student.isEmpty ? 'needs LIVE_STAFF, LIVE_USER' : null;

  test('live accounts: guardian, set password, history, reset-request chain, achievement grant/count', skip: skip, () async {
    final (dm, um) = await _login(_staff);
    final users = RemoteUserAdminRepository(dm);
    final accounts = RemoteAccountsRepository(dm);
    final resets = RemoteResetRepository(dm);
    final anon = RemoteResetRepository(DioClient.create(tokenStore: InMemoryTokenStore(), refreshHandler: ApiRefreshHandler(InMemoryTokenStore())));

    // a student with a guardian, in the secretary's family
    final lookups = (await users.lookups()).valueOrNull!;
    final groupId = lookups.classes.first.id;
    final phone = '0128${DateTime.now().millisecondsSinceEpoch % 10000000}'.padRight(11, '0').substring(0, 11);
    final nationalId = '3${(DateTime.now().microsecondsSinceEpoch % 10000000000000).toString().padLeft(13, '0')}';
    final created = await users.create(
      um,
      UserDraft(role: UserRole.student, fullName: 'Live Guardian Test', displayName: 'Live Guardian Test', phone: phone, nationalId: nationalId, classId: groupId, familyId: um.familyId, guardianName: 'Dad', guardianPhone: '01234567890'),
    );
    expect(created.isOk, isTrue, reason: '${created.failureOrNull}');
    final id = created.valueOrNull!.id;

    // the password is chosen by staff and works
    expect((await users.resetPassword(um, id, 'Chosen_Pass_1')).isOk, isTrue);
    final login = await RemoteAuthRepository(DioClient.create(tokenStore: InMemoryTokenStore(), refreshHandler: ApiRefreshHandler(InMemoryTokenStore())), InMemoryTokenStore()).logIn(identifier: nationalId, password: 'Chosen_Pass_1');
    expect(login.isOk, isTrue, reason: '${login.failureOrNull}');

    // history shows what was done
    final hist = (await accounts.history(um)).valueOrNull!;
    expect(hist.any((h) => h.createdUserName.contains('Live Guardian')), isTrue);

    // a forgotten-password request: same answer for unknown accounts, then the chain processes it
    expect((await anon.submit(identifier: 'no-such-account', studentMode: false)).isOk, isTrue);
    expect((await anon.submit(identifier: phone, studentMode: false)).isOk, isTrue);
    final open = (await resets.list(um, status: ResetStatus.pending)).valueOrNull!;
    final req = open.firstWhere((r) => r.targetUserId == id);
    expect(req.canProcess, isTrue);
    expect((await resets.startReview(um, req.id)).isOk, isTrue);
    expect((await resets.addNote(um, req.id, 'called')).isOk, isTrue);
    final temp = (await resets.generateTemporary(um, req.id)).valueOrNull;
    expect(temp, isNotNull);
    expect((await resets.detail(um, req.id)).valueOrNull!.status, ResetStatus.completed);
    expect((await resets.history(um, req.id)).valueOrNull!.map((e) => e.action), contains('temporary_generated'));

    // achievements: grant + counts (gamification)
    final gami = RemoteGamiRepository(dm);
    final defs = (await gami.achievementDefs(um, um.familyId!)).valueOrNull!;
    if (defs.isNotEmpty) {
      expect((await gami.grantAchievement(um, um.familyId!, id, defs.first.id)).isOk, isTrue);
      expect((await gami.achievementCounts(um, um.familyId!)).valueOrNull![defs.first.id], greaterThanOrEqualTo(1));
    }

    // admin-only delete: the secretary is refused
    expect((await users.delete(um, id)).isErr, isTrue);
  });
}
