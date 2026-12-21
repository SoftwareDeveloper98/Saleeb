import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// One scripted HTTP reply. [RequestOptions] carries the path, query, body
/// and headers that the repository sent, so tests can branch or assert on it.
typedef ApiHandler = ResponseBody Function(RequestOptions options);

/// In-memory [HttpClientAdapter] for offline repository contract tests.
///
/// Routes are keyed by `'METHOD path'` (the path as passed to Dio, relative to
/// the `/api/v1/` base URL). Registering more than one handler for the same
/// route serves them in order and then repeats the last one, which keeps
/// paginated and stateful flows readable. Every request is recorded in
/// [requests], whether or not a route matched.
class FakeApi implements HttpClientAdapter {
  final Map<String, List<ApiHandler>> routes = {};
  final List<RequestOptions> requests = [];

  // ------------------------------------------------------------ registering

  void on(String method, String path, ApiHandler handler) => (routes['$method $path'] ??= []).add(handler);

  /// Registers a JSON response for `'METHOD path'`.
  void json(String method, String path, Object? body, {int status = 200}) =>
      on(method, path, (_) => jsonBody(body, status));

  /// Registers an empty `204 No Content` response for `'METHOD path'`.
  void noContent(String method, String path) =>
      on(method, path, (_) => ResponseBody.fromString('', 204));

  /// Registers an RFC 7807 problem response for `'METHOD path'`.
  void problem(
    String method,
    String path,
    int status,
    String code, {
    Map<String, List<String>>? errors,
    String title = 'Request failed',
    String? detail,
  }) => on(
    method,
    path,
    (_) => problemBody(status, code, errors: errors, title: title, detail: detail),
  );

  static ResponseBody jsonBody(Object? body, [int status = 200]) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  static ResponseBody problemBody(
    int status,
    String code, {
    Map<String, List<String>>? errors,
    String title = 'Request failed',
    String? detail,
  }) => jsonBody({
    'status': status,
    'code': code,
    'title': title,
    'detail': ?detail,
    'errors': ?errors,
  }, status);

  // --------------------------------------------------------------- transport

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final queue = routes['${options.method} ${options.path}'];
    if (queue == null || queue.isEmpty) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'No scripted response for ${options.method} ${options.path}',
      );
    }
    final handler = queue.length > 1 ? queue.removeAt(0) : queue.first;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}

  // ---------------------------------------------------------------- querying

  /// Every request sent for `METHOD path`, in order.
  List<RequestOptions> sent(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  /// The most recent request sent for `METHOD path`.
  RequestOptions last(String method, String path) => sent(method, path).last;

  /// The most recent request, whatever its route.
  RequestOptions get lastRequest => requests.last;

  /// Request body decoded as a JSON object.
  static Map<String, dynamic> bodyOf(RequestOptions r) => Map<String, dynamic>.from(r.data as Map);

  /// Request body decoded as a JSON list.
  static List<dynamic> listBodyOf(RequestOptions r) => r.data as List<dynamic>;
}

/// A bare [Dio] pointed at the test API with [api] as its adapter.
///
/// Repositories under test only need transport + error mapping; the auth
/// refresh and retry interceptors are exercised by their own focused tests in
/// `test/core/network`, so contract tests stay fast and deterministic.
Dio testDio(FakeApi api, {String? token}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://saleeb.test/api/v1/',
      headers: {
        Headers.acceptHeader: 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ),
  );
  dio.httpClientAdapter = api;
  return dio;
}

/// Common signed-in users used across repository and cubit tests.
const studentUser = AppUser(
  id: '11111111-1111-4111-8111-111111111111',
  role: UserRole.student,
  fullName: 'Student One',
  displayName: 'Student',
  accountId: 'STU-0001',
  familyId: 'fam-1',
  gradeId: 'grade-1',
  classId: 'class-1',
);

const otherStudentUser = AppUser(
  id: '22222222-2222-4222-8222-222222222222',
  role: UserRole.student,
  fullName: 'Student Two',
  displayName: 'Student Two',
  accountId: 'STU-0002',
  familyId: 'fam-1',
  gradeId: 'grade-1',
  classId: 'class-1',
);

const staffUser = AppUser(
  id: '33333333-3333-4333-8333-333333333333',
  role: UserRole.secretary,
  fullName: 'Secretary One',
  displayName: 'Secretary',
  phone: '01000000001',
  familyId: 'fam-1',
);

const adminUser = AppUser(
  id: '44444444-4444-4444-8444-444444444444',
  role: UserRole.admin,
  fullName: 'Admin One',
  displayName: 'Admin',
  phone: '01000000000',
);

/// Fixed clock for repositories that accept `DateTime Function() now`.
DateTime fixedNow([String iso = '2026-12-19T10:00:00Z']) => DateTime.parse(iso).toUtc();
