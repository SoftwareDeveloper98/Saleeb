import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';

/// Scripted HTTP adapter: matches "METHOD path" and answers with JSON.
class _Fake implements HttpClientAdapter {
  final routes = <String, List<ResponseBody Function(RequestOptions)>>{};
  final seen = <RequestOptions>[];

  void on(String key, ResponseBody Function(RequestOptions) h) => (routes[key] ??= []).add(h);

  static ResponseBody json(Object body, [int status = 200]) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {Headers.contentTypeHeader: ['application/json']},
  );

  static ResponseBody problem(int status, String code, [Map<String, List<String>>? errors, String title = 'x']) =>
      json({'status': status, 'code': code, 'title': title, 'errors': errors}, status);

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    seen.add(o);
    final list = routes['${o.method} ${o.path}'];
    if (list == null || list.isEmpty) {
      throw DioException(requestOptions: o, type: DioExceptionType.connectionError, message: 'offline');
    }
    return (list.length > 1 ? list.removeAt(0) : list.first)(o);
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _auth({String access = 'a1', String refresh = 'r1'}) => {
  'user': {
    'id': '0f0e0d0c-0000-0000-0000-000000000001',
    'role': 'student',
    'fullName': 'مينا جرجس',
    'displayName': 'مينا',
    'phone': '01012345678',
    'email': null,
    'accountId': 'STU-0001',
    'mustChangePassword': false,
    'avatar': null,
    'gradeId': 'g-1',
    'classId': 'c-1',
    'familyId': 'f-1',
    'churchId': null,
    'classIds': ['c-1'],
  },
  'accessToken': access,
  'refreshToken': refresh,
  'expiresIn': 900,
};

void main() {
  late _Fake fake;
  late InMemoryTokenStore tokens;
  late Dio dio;
  late RemoteAuthRepository repo;

  setUp(() {
    fake = _Fake();
    tokens = InMemoryTokenStore();
    dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens, dio: Dio()..httpClientAdapter = fake));
    dio.httpClientAdapter = fake;
    repo = RemoteAuthRepository(dio, tokens, deviceId: 'test');
  });

  test('login: maps the user, stores both tokens, sends the national ID', () async {
    fake.on('POST auth/login', (_) => _Fake.json(_auth()));
    final r = await repo.logIn(identifier: ' 01012345678 ', password: 'secret1');
    final user = r.valueOrNull!;
    expect(user.fullName, 'مينا جرجس');
    expect(user.role.id, 'student');
    expect(user.accountId, 'STU-0001');
    expect(user.classIds, ['c-1']);
    expect(tokens.accessToken, 'a1');
    expect(tokens.refreshToken, 'r1');
    final body = fake.seen.single.data as Map;
    expect(body['nationalId'], '01012345678');
    expect(body['deviceId'], 'test');
  });

  test('login: server error codes become domain failures and store no token', () async {
    final cases = <String, (int, Type)>{
      'invalid_credentials': (401, InvalidCredentialsFailure),
      'locked': (423, TooManyAttemptsFailure),
      'account_inactive': (403, AccountDisabledFailure),
    };
    for (final e in cases.entries) {
      fake.routes.clear();
      fake.on('POST auth/login', (_) => _Fake.problem(e.value.$1, e.key));
      final r = await repo.logIn(identifier: 'x', password: 'y');
      expect(r.failureOrNull.runtimeType, e.value.$2, reason: e.key);
      expect(tokens.accessToken, isNull);
    }
  });

  test('login: empty input never reaches the network', () async {
    final r = await repo.logIn(identifier: '  ', password: '');
    expect(r.failureOrNull, isA<EmptyCredentialsFailure>());
    expect(fake.seen, isEmpty);
  });

  test('login: no connection -> NetworkFailure (no mock fallback)', () async {
    final r = await repo.logIn(identifier: 'a', password: 'b');
    expect(r.failureOrNull, isA<NetworkFailure>());
  });

  test('register: duplicate phone and validation', () async {
    fake.on('POST auth/register', (_) => _Fake.problem(409, 'duplicate_phone'));
    var r = await repo.register(fullName: 'مينا جرجس', phone: '01012345678', password: 'secret1', gradeId: 'g-1', groupId: 'group-1', egyptianFootballTeamId: 'eg-1', internationalFootballTeamId: 'intl-1', nationalId: '30101010000001', fatherPhone: '01000000002', motherPhone: '01000000003', confessionFather: 'Father Mark', confessionChurch: 'St Mark Church', isDeacon: false, outsideArea: false);
    expect(r.failureOrNull, isA<PhoneAlreadyRegisteredFailure>());

    fake.routes.clear();
    fake.on('POST auth/register', (_) => _Fake.problem(400, 'validation_failed', {'phone': ['Phone must be 8-15 digits.']}));
    r = await repo.register(fullName: 'مينا جرجس', phone: '12', password: 'secret1', gradeId: 'g-1', groupId: 'group-1', egyptianFootballTeamId: 'eg-1', internationalFootballTeamId: 'intl-1', nationalId: '30101010000001', fatherPhone: '01000000002', motherPhone: '01000000003', confessionFather: 'Father Mark', confessionChurch: 'St Mark Church', isDeacon: false, outsideArea: false);
    expect(r.failureOrNull, isA<InvalidPhoneFailure>());

    r = await repo.register(fullName: 'مينا جرجس', phone: '01012345678', password: 'secret1', gradeId: '', groupId: 'group-1', egyptianFootballTeamId: 'eg-1', internationalFootballTeamId: 'intl-1', nationalId: '30101010000001', fatherPhone: '01000000002', motherPhone: '01000000003', confessionFather: 'Father Mark', confessionChurch: 'St Mark Church', isDeacon: false, outsideArea: false);
    expect(r.failureOrNull, isA<MissingGradeFailure>());
  });

  test('register: receives a pending receipt without signing in', () async {
    fake.on('POST auth/register', (_) => _Fake.json({
      'id': 'registration-1',
      'fullName': 'مينا جرجس',
      'nationalId': '30101010000001',
      'status': 'pending',
    }, 201));
    final r = await repo.register(fullName: 'مينا جرجس', phone: '01012345678', password: 'secret1', gradeId: 'g-1', groupId: 'group-1', egyptianFootballTeamId: 'eg-1', internationalFootballTeamId: 'intl-1', nationalId: '30101010000001', fatherPhone: '01000000002', motherPhone: '01000000003', confessionFather: 'Father Mark', confessionChurch: 'St Mark Church', isDeacon: false, outsideArea: false, whatsAppPhone: '01000000004', registrationNotes: 'Note');
    expect(r.valueOrNull?.status, 'pending');
    expect(r.valueOrNull?.id, 'registration-1');
    expect(tokens.refreshToken, isNull);
    final payload = fake.seen.single.data as Map;
    expect(payload['nationalId'], '30101010000001');
    expect(payload['fatherPhone'], '01000000002');
    expect(payload['motherPhone'], '01000000003');
    expect(payload['isDeacon'], false);
    expect(payload['outsideArea'], false);
    expect(payload['whatsAppPhone'], '01000000004');
    expect(payload['registrationNotes'], 'Note');
    expect(payload['groupId'], 'group-1');
  });

  test('getGrades parses id/name', () async {
    fake.on('GET auth/grades', (_) => _Fake.json([{'id': 'g-1', 'name': 'ابتدائي'}, {'id': 'g-2', 'name': 'إعدادي'}]));
    final r = await repo.getGrades();
    expect(r.valueOrNull!.map((g) => g.name), ['ابتدائي', 'إعدادي']);
  });

  test('getFootballTeams loads typed searchable catalog entries', () async {
    fake.on('GET auth/teams', (_) => _Fake.json([
      {'id': 'team-club', 'name': 'Al Ahly', 'country': 'Egypt', 'kind': 'club', 'nameAr': 'الأهلي', 'countryAr': 'مصر', 'logoUrl': 'assets/football/clubs/team-club.webp'},
      {'id': 'team-national', 'name': 'Egypt', 'country': 'Egypt', 'kind': 'national_team'},
    ]));
    final result = await repo.getFootballTeams('international');
    expect(result.valueOrNull!.map((team) => team.label).toList(), ['Al Ahly · Egypt']);
    expect(result.valueOrNull!.every((team) => team.kind == 'club'), isTrue);
    expect(result.valueOrNull!.single.nameAr, 'الأهلي');
    expect(result.valueOrNull!.single.countryAr, 'مصر');
    expect(result.valueOrNull!.single.logoUrl, 'assets/football/clubs/team-club.webp');
    expect(fake.seen.single.queryParameters['category'], 'international');
  });

  test('restoreSession: no tokens -> signed out without a request', () async {
    final r = await repo.restoreSession();
    expect(r.valueOrNull, isNull);
    expect(r.isOk, isTrue);
    expect(fake.seen, isEmpty);
  });

  test('restoreSession: valid token loads /auth/me with bearer header', () async {
    await tokens.save(accessToken: 'a1', refreshToken: 'r1');
    fake.on('GET auth/me', (_) => _Fake.json(_auth()['user']!));
    final r = await repo.restoreSession();
    expect(r.valueOrNull!.accountId, 'STU-0001');
    expect(fake.seen.single.headers['Authorization'], 'Bearer a1');
  });

  test('restoreSession: expired access token is refreshed (rotation) and retried', () async {
    await tokens.save(accessToken: 'old', refreshToken: 'r1');
    fake.on('GET auth/me', (o) => o.headers['Authorization'] == 'Bearer old' ? _Fake.problem(401, 'unauthorized') : _Fake.json(_auth()['user']!));
    fake.on('POST auth/refresh', (_) => _Fake.json(_auth(access: 'a2', refresh: 'r2')));
    final r = await repo.restoreSession();
    expect(r.valueOrNull, isNotNull);
    expect(tokens.accessToken, 'a2');
    expect(tokens.refreshToken, 'r2');
  });

  test('restoreSession: refresh refused -> tokens cleared, signed out', () async {
    await tokens.save(accessToken: 'old', refreshToken: 'dead');
    fake.on('GET auth/me', (_) => _Fake.problem(401, 'unauthorized'));
    fake.on('POST auth/refresh', (_) => _Fake.problem(401, 'token_reused'));
    final r = await repo.restoreSession();
    expect(r.isOk, isTrue);
    expect(r.valueOrNull, isNull);
    expect(tokens.accessToken, isNull);
    expect(tokens.refreshToken, isNull);
  });

  test('restoreSession: offline keeps the tokens and reports a failure', () async {
    await tokens.save(accessToken: 'a1', refreshToken: 'r1');
    final r = await repo.restoreSession();
    expect(r.failureOrNull, isA<NetworkFailure>());
    expect(tokens.refreshToken, 'r1');
  });

  test('concurrent 401s share a single refresh call', () async {
    await tokens.save(accessToken: 'old', refreshToken: 'r1');
    fake.on('GET auth/me', (o) => o.headers['Authorization'] == 'Bearer old' ? _Fake.problem(401, 'unauthorized') : _Fake.json(_auth()['user']!));
    fake.on('POST auth/refresh', (_) => _Fake.json(_auth(access: 'a2', refresh: 'r2')));
    await Future.wait([repo.refreshUser('x'), repo.refreshUser('x'), repo.refreshUser('x')]);
    expect(fake.seen.where((o) => o.path == 'auth/refresh').length, 1);
    expect(tokens.accessToken, 'a2');
  });

  test('changePassword maps field errors and stores the new token pair', () async {
    fake.on('POST auth/change-password', (_) => _Fake.problem(400, 'validation_failed', {'current': ['Current password is incorrect.']}));
    var r = await repo.changePassword(userId: 'u', currentPassword: 'bad', newPassword: 'secret2');
    expect(r.failureOrNull, isA<WrongCurrentPasswordFailure>());

    fake.routes.clear();
    fake.on('POST auth/change-password', (_) => _Fake.json(_auth(access: 'a9', refresh: 'r9')));
    r = await repo.changePassword(userId: 'u', currentPassword: 'good1', newPassword: 'secret2');
    expect(r.isOk, isTrue);
    expect(tokens.accessToken, 'a9');
    final body = fake.seen.last.data as Map;
    expect(body, {'current': 'good1', 'next': 'secret2', 'confirm': 'secret2'});
  });

  test('logOut revokes the refresh token and always clears locally', () async {
    await tokens.save(accessToken: 'a1', refreshToken: 'r1');
    fake.on('POST auth/logout', (_) => _Fake.json({}, 204));
    expect((await repo.logOut()).isOk, isTrue);
    expect((fake.seen.single.data as Map)['refreshToken'], 'r1');
    expect(tokens.accessToken, isNull);

    await tokens.save(accessToken: 'a1', refreshToken: 'r1');
    fake.routes.clear(); // offline
    expect((await repo.logOut()).isOk, isTrue);
    expect(tokens.refreshToken, isNull);
  });

  test('password reset requests a code and confirms it', () async {
    fake.on('POST auth/password-reset/request', (_) => _Fake.json({'code': '123456'}));
    final requested = await repo.requestPasswordReset(' 01012345678 ');
    expect(requested.valueOrNull, '123456');
    expect((fake.seen.last.data as Map)['identifier'], '01012345678');

    fake.on('POST auth/password-reset/confirm', (_) => _Fake.json({}, 204));
    final confirmed = await repo.resetPassword(identifier: '01012345678', code: '123456', newPassword: 'secret2');
    expect(confirmed.isOk, isTrue);
    expect(fake.seen.last.data, {'identifier': '01012345678', 'code': '123456', 'newPassword': 'secret2'});
  });

  test('password reset maps invalid code and weak password fields', () async {
    fake.on('POST auth/password-reset/request', (_) => _Fake.json({'code': null}));
    expect((await repo.requestPasswordReset('nobody')).valueOrNull, isNull);
    expect((await repo.requestPasswordReset('  ')).failureOrNull, isA<EmptyCredentialsFailure>());

    fake.on('POST auth/password-reset/confirm', (_) => _Fake.problem(400, 'validation_failed', {'code': ['The recovery code is invalid or has expired.']}));
    expect((await repo.resetPassword(identifier: 'x', code: '000000', newPassword: 'secret2')).failureOrNull, isA<InvalidResetCodeFailure>());

    fake.routes.clear();
    fake.on('POST auth/password-reset/confirm', (_) => _Fake.problem(400, 'validation_failed', {'password': ['Too weak.']}));
    expect((await repo.resetPassword(identifier: 'x', code: '123456', newPassword: '1')).failureOrNull, isA<WeakPasswordFailure>());
  });
}
