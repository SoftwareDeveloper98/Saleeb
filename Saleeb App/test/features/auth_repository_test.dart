import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _userJson({
  String role = 'secretary',
  bool mustChangePassword = true,
}) => {
  'id': 'u-1',
  'role': role,
  'fullName': 'Secretary One',
  'phone': '01000000001',
  'accountId': 'SEC-1001',
  'mustChangePassword': mustChangePassword,
  'avatar': '/a.png',
  'gradeId': null,
  'classId': null,
  'familyId': 'fam-1',
  'churchId': 'church-1',
  'classIds': ['c-1', 'c-2'],
};

Map<String, Object?> _sessionJson() => {
  'user': _userJson(),
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
  'expiresIn': 900,
};

void main() {
  late FakeApi fake;
  late InMemoryTokenStore tokens;
  late RemoteAuthRepository repo;

  setUp(() {
    fake = FakeApi();
    tokens = InMemoryTokenStore();
    repo = RemoteAuthRepository(testDio(fake), tokens, deviceId: 'device-9');
  });

  group('mapping', () {
    test('userFromJson falls back for missing optional fields and unknown role', () {
      final user = RemoteAuthRepository.userFromJson({
        'id': 42,
        'role': 'not_a_role',
        'fullName': 'Only Full Name',
      });

      expect(user.id, '42');
      expect(user.role, UserRole.student);
      expect(user.fullName, 'Only Full Name');
      expect(user.displayName, 'Only Full Name');
      expect(user.phone, '');
      expect(user.email, isNull);
      expect(user.accountId, isNull);
      expect(user.mustChangePassword, isFalse);
      expect(user.classIds, isEmpty);
    });

    test('userFromJson keeps displayName, account fields and class ids when present', () {
      final user = RemoteAuthRepository.userFromJson(_userJson());

      expect(user.role, UserRole.secretary);
      expect(user.displayName, 'Secretary One');
      expect(user.phone, '01000000001');
      expect(user.accountId, 'SEC-1001');
      expect(user.mustChangePassword, isTrue);
      expect(user.avatar, '/a.png');
      expect(user.familyId, 'fam-1');
      expect(user.churchId, 'church-1');
      expect(user.classIds, ['c-1', 'c-2']);
    });

    test('mapError maps every backend code and validation field to a domain failure', () {
      DioException problem(int status, String code, {Map<String, dynamic>? errors, String title = 'Request failed'}) {
        final options = RequestOptions(path: 'auth/login');
        return DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: {'status': status, 'code': code, 'title': title, 'errors': ?errors},
          ),
        );
      }

      Failure map(DioException e) => RemoteAuthRepository.mapError(e);

      expect(map(problem(401, 'invalid_credentials')), const InvalidCredentialsFailure());
      expect(map(problem(423, 'locked')), const TooManyAttemptsFailure());
      expect(map(problem(403, 'account_inactive')), const AccountDisabledFailure());
      expect(map(problem(409, 'duplicate_phone')), const PhoneAlreadyRegisteredFailure());
      expect(map(problem(429, 'rate_limited')), const TooManyAttemptsFailure());
      expect(map(problem(400, 'validation_failed', errors: {'code': ['bad']})), const InvalidResetCodeFailure());
      expect(map(problem(400, 'validation_failed', errors: {'phone': ['bad']})), const InvalidPhoneFailure());
      expect(map(problem(400, 'validation_failed', errors: {'fullName': ['bad']})), const InvalidNameFailure());
      expect(map(problem(400, 'validation_failed', errors: {'gradeId': ['bad']})), const MissingGradeFailure());
      expect(map(problem(400, 'validation_failed', errors: {'password': ['bad']})), const WeakPasswordFailure());
      expect(map(problem(400, 'validation_failed', errors: {'newPassword': ['bad']})), const WeakPasswordFailure());
      expect(
        map(problem(400, 'validation_failed', errors: {'next': ['x']}, title: 'New password must differ from the current one')),
        const SamePasswordFailure(),
      );
      expect(map(problem(400, 'validation_failed', errors: {'next': ['x']}, title: 'Too weak')), const WeakPasswordFailure());
      expect(map(problem(400, 'validation_failed', errors: {'current': ['x']})), const WrongCurrentPasswordFailure());
      expect(map(problem(400, 'validation_failed', errors: {'confirm': ['x']})), const PasswordMismatchFailure());
      expect(map(problem(400, 'validation_failed', errors: {'nationalId': ['x']})), const InvalidNationalIdFailure());
      expect(map(problem(409, 'duplicate_national_id')), const NationalIdAlreadyRegisteredFailure());
      expect(map(problem(400, 'validation_failed', title: 'Generic problem')), const ValidationFailure('Generic problem'));
      expect(map(problem(500, 'server_error')), isA<UnexpectedFailure>());
    });

    test('register rejects a missing grade before reaching the network', () async {
      final result = await repo.register(fullName: 'A', phone: '01000000001', password: 'Passw0rd!', gradeId: '', groupId: 'group-1', egyptianFootballTeamId: 'eg-1', internationalFootballTeamId: 'intl-1', nationalId: '30101010000001', fatherPhone: '01000000002', motherPhone: '01000000003', confessionFather: 'Father Mark', confessionChurch: 'St Mark Church', isDeacon: false, outsideArea: false);
      expect(result.failureOrNull, const MissingGradeFailure());
      expect(fake.requests, isEmpty);
    });
  });

  group('session lifecycle', () {
    test('login stores the refreshed session and sends the device id', () async {
      fake.json('POST', 'auth/login', _sessionJson());

      final user = (await repo.logIn(identifier: ' SEC-1001 ', password: 'Passw0rd!')).valueOrNull!;

      expect(user.role, UserRole.secretary);
      expect(user.accountId, 'SEC-1001');
      expect(tokens.accessToken, 'access-1');
      expect(tokens.refreshToken, 'refresh-1');
      expect(FakeApi.bodyOf(fake.last('POST', 'auth/login')), {
        'nationalId': 'SEC-1001',
        'password': 'Passw0rd!',
        'deviceId': 'device-9',
      });
    });

    test('restoreSession returns null without a request when there are no tokens', () async {
      final result = await repo.restoreSession();
      expect(result.valueOrNull, isNull);
      expect(fake.requests, isEmpty);
    });

    test('restoreSession clears tokens on 403 and keeps them on server failure', () async {
      await tokens.save(accessToken: 'a', refreshToken: 'r');
      fake.problem('GET', 'auth/me', 403, 'forbidden');

      final denied = await repo.restoreSession();
      expect(denied.valueOrNull, isNull);
      expect(tokens.accessToken, isNull);
      expect(tokens.refreshToken, isNull);

      await tokens.save(accessToken: 'a', refreshToken: 'r');
      fake.routes.clear();
      fake.problem('GET', 'auth/me', 500, 'server_error');
      final failed = await repo.restoreSession();
      expect(failed.failureOrNull, isA<UnexpectedFailure>());
      expect(tokens.refreshToken, 'r');
    });

    test('logOut without a refresh token skips the revocation call and clears locally', () async {
      await tokens.save(accessToken: 'a');
      final result = await repo.logOut();
      expect(result.isOk, isTrue);
      expect(fake.requests, isEmpty);
      expect(tokens.accessToken, isNull);
    });

    test('logOut still clears local tokens when the revoke call fails', () async {
      await tokens.save(accessToken: 'a', refreshToken: 'r');
      fake.problem('POST', 'auth/logout', 500, 'server_error');

      final result = await repo.logOut();

      expect(result.isOk, isTrue);
      expect(tokens.accessToken, isNull);
      expect(tokens.refreshToken, isNull);
      expect(FakeApi.bodyOf(fake.last('POST', 'auth/logout')), {'refreshToken': 'r'});
    });

    test('refreshUser re-reads auth/me', () async {
      fake.json('GET', 'auth/me', _userJson());
      final user = (await repo.refreshUser('u-1')).valueOrNull!;
      expect(user.id, 'u-1');
      expect(user.familyId, 'fam-1');
      expect(fake.sent('GET', 'auth/me'), hasLength(1));
    });

    test('refreshUser maps server errors to auth failures', () async {
      fake.problem('GET', 'auth/me', 401, 'invalid_credentials');
      expect((await repo.refreshUser('u-1')).failureOrNull, const InvalidCredentialsFailure());
    });
  });

  group('password reset', () {
    test('requestPasswordReset trims the identifier and returns the demo code or null', () async {
      fake.json('POST', 'auth/password-reset/request', {'code': '123456'});
      expect((await repo.requestPasswordReset(' 01000000001 ')).valueOrNull, '123456');
      expect(FakeApi.bodyOf(fake.last('POST', 'auth/password-reset/request')), {'identifier': '01000000001'});

      fake.routes.clear();
      fake.on('POST', 'auth/password-reset/request', (_) => FakeApi.jsonBody({'code': null}));
      expect((await repo.requestPasswordReset('01000000001')).valueOrNull, isNull);
    });

    test('requestPasswordReset rejects a blank identifier without a request', () async {
      final result = await repo.requestPasswordReset('   ');
      expect(result.failureOrNull, const EmptyCredentialsFailure());
      expect(fake.requests, isEmpty);
    });

    test('requestPasswordReset maps rate limiting and server errors', () async {
      fake.problem('POST', 'auth/password-reset/request', 429, 'rate_limited');
      expect((await repo.requestPasswordReset('01000000001')).failureOrNull, const TooManyAttemptsFailure());

      fake.routes.clear();
      fake.problem('POST', 'auth/password-reset/request', 500, 'server_error');
      expect((await repo.requestPasswordReset('01000000001')).failureOrNull, isA<UnexpectedFailure>());
    });

    test('resetPassword posts trimmed identifier and code with the new password', () async {
      fake.noContent('POST', 'auth/password-reset/confirm');
      final ok = await repo.resetPassword(identifier: ' 01000000001 ', code: ' 123456 ', newPassword: 'NewPassw0rd!');
      expect(ok.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'auth/password-reset/confirm')), {
        'identifier': '01000000001',
        'code': '123456',
        'newPassword': 'NewPassw0rd!',
      });
    });

    test('resetPassword maps invalid code and weak password failures', () async {
      fake.problem('POST', 'auth/password-reset/confirm', 400, 'validation_failed', errors: {'code': ['Invalid']});
      expect(
        (await repo.resetPassword(identifier: '01000000001', code: '000000', newPassword: 'NewPassw0rd!')).failureOrNull,
        const InvalidResetCodeFailure(),
      );

      fake.routes.clear();
      fake.problem('POST', 'auth/password-reset/confirm', 400, 'validation_failed', errors: {'newPassword': ['Weak']});
      expect(
        (await repo.resetPassword(identifier: '01000000001', code: '123456', newPassword: 'weak')).failureOrNull,
        const WeakPasswordFailure(),
      );
    });
  });
}
