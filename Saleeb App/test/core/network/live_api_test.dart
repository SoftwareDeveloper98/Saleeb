@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';

/// Runs against a real API: flutter test --dart-define=API_BASE_URL=http://localhost:5221/api/v1/
///   --dart-define=LIVE_USER=32000000000001 --dart-define=LIVE_PASSWORD=...
const _user = String.fromEnvironment('LIVE_USER');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

void main() {
  test('live: login, restore, refresh, grades, register, logout, wrong password', skip: _user.isEmpty ? 'set LIVE_USER / LIVE_PASSWORD / API_BASE_URL' : null, () async {
    final tokens = InMemoryTokenStore();
    final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
    final repo = RemoteAuthRepository(dio, tokens, deviceId: 'live-test');

    expect((await repo.logIn(identifier: _user, password: 'wrong-pass')).failureOrNull, isA<InvalidCredentialsFailure>());

    final login = await repo.logIn(identifier: _user, password: _pw);
    expect(login.failureOrNull, isNull);
    final u = login.valueOrNull!;
    // ignore: avoid_print
    print('login ok: ${u.role.id} ${u.accountId} family=${u.familyId} class=${u.classId}');

    // New process: tokens persisted -> /auth/me
    final restored = await repo.restoreSession();
    expect(restored.valueOrNull?.id, u.id);

    // Force the refresh path with a broken access token.
    await tokens.save(accessToken: 'garbage', refreshToken: tokens.refreshToken);
    final again = await repo.refreshUser(u.id);
    expect(again.valueOrNull?.id, u.id);
    expect(tokens.accessToken, isNot('garbage'));

    var gradeId = '';
    var groupId = '';
    for (final grade in (await repo.getGrades()).valueOrNull!) {
      final options = (await repo.getGroups(grade.id)).valueOrNull!;
      if (options.isNotEmpty) {
        gradeId = grade.id;
        groupId = options.first.id;
        break;
      }
    }
    expect(gradeId, isNotEmpty, reason: 'seed has a grade with an active class');

    final egyptianTeams = (await repo.getFootballTeams('egyptian')).valueOrNull!;
    final internationalTeams = (await repo.getFootballTeams('international')).valueOrNull!;
    expect(egyptianTeams, isNotEmpty);
    expect(internationalTeams, isNotEmpty);
    final phone = '0155${DateTime.now().millisecondsSinceEpoch % 10000000}';
    final nationalId = '3${(DateTime.now().microsecondsSinceEpoch % 10000000000000).toString().padLeft(13, '0')}';
    expect((await repo.register(
      fullName: 'اختبار طالب بيانات جديد', phone: phone, password: 'Live!pass_9', gradeId: gradeId, groupId: groupId,
      egyptianFootballTeamId: egyptianTeams.first.id,
      internationalFootballTeamId: internationalTeams.first.id,
      nationalId: nationalId, fatherPhone: '01012345678', motherPhone: '01112345678',
      confessionFather: 'أب الاختبار', confessionChurch: 'كنيسة الاختبار', isDeacon: false, outsideArea: false,
    )).failureOrNull, isNull);
    final dup = await repo.register(
      fullName: 'اختبار طالب بيانات جديد', phone: phone, password: 'Live!pass_9', gradeId: gradeId, groupId: groupId,
      egyptianFootballTeamId: egyptianTeams.first.id,
      internationalFootballTeamId: internationalTeams.first.id,
      nationalId: nationalId, fatherPhone: '01012345678', motherPhone: '01112345678',
      confessionFather: 'أب الاختبار', confessionChurch: 'كنيسة الاختبار', isDeacon: false, outsideArea: false,
    );
    expect(dup.failureOrNull, isA<PhoneAlreadyRegisteredFailure>());

    expect((await repo.logOut()).isOk, isTrue);
    expect(tokens.accessToken, isNull);
    expect((await repo.restoreSession()).valueOrNull, isNull);
  });
}
