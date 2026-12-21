import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/retry_interceptor.dart';
import 'package:saleeb_app/core/network/retry_policy.dart';
import 'package:saleeb_app/core/network/token_store.dart';

class _FixedRandom implements Random {
  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}

class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options, int index)
  handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final index = requests.length;
    requests.add(options);
    return handler(options, index);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(
  int status, {
  String body = '{"ok":true}',
  Map<String, List<String>> headers = const {},
}) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
    ...headers,
  },
);

DioException _connectionError(RequestOptions options) => DioException(
  requestOptions: options,
  type: DioExceptionType.connectionError,
  message: 'offline',
);

const _noDelay = RetryPolicy(
  maxAttempts: 3,
  baseDelay: Duration.zero,
  maxDelay: Duration.zero,
  jitter: 0,
);

Dio _bareDio(RetryPolicy policy, HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
  dio.httpClientAdapter = adapter;
  dio.interceptors.add(
    RetryInterceptor(dio, policy: policy, random: _FixedRandom()),
  );
  return dio;
}

class _FakeRefresh implements RefreshTokenHandler {
  int calls = 0;

  @override
  Future<String?> refresh() async {
    calls++;
    return 'new';
  }
}

void main() {
  group('RetryInterceptor', () {
    test('retries transient status and connection errors, then succeeds', () async {
      final adapter = _ScriptedAdapter((options, index) {
        if (index == 0) return Future.value(_json(503));
        if (index == 1) {
          return Future<ResponseBody>.error(_connectionError(options));
        }
        return Future.value(_json(200));
      });
      final dio = _bareDio(_noDelay, adapter);

      final res = await dio.get<Map<String, dynamic>>('items');

      expect(res.statusCode, 200);
      expect(res.data, {'ok': true});
      expect(adapter.requests.length, 3);
      expect(adapter.requests.map((r) => r.method).toSet(), {'GET'});
      expect(adapter.requests[0].extra[RetryInterceptor.attemptKey], isNull);
      expect(adapter.requests[1].extra[RetryInterceptor.attemptKey], 1);
      expect(adapter.requests[2].extra[RetryInterceptor.attemptKey], 2);
    });

    test('retries every transient status in the default policy', () async {
      for (final status in const [408, 429, 502, 503, 504]) {
        final adapter = _ScriptedAdapter(
          (options, index) => Future.value(
            index == 0 ? _json(status, body: '{"err":1}') : _json(200),
          ),
        );
        final dio = _bareDio(_noDelay, adapter);

        final res = await dio.get<dynamic>('items');

        expect(res.statusCode, 200, reason: 'status $status');
        expect(adapter.requests.length, 2, reason: 'status $status');
      }
    });

    test('does not retry permanent client or server errors', () async {
      for (final status in const [400, 401, 403, 404, 409, 500]) {
        final adapter = _ScriptedAdapter(
          (options, index) => Future.value(_json(status)),
        );
        final dio = _bareDio(_noDelay, adapter);

        await expectLater(
          dio.get<dynamic>('items'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              'statusCode',
              status,
            ),
          ),
          reason: 'status $status',
        );
        expect(adapter.requests.length, 1, reason: 'status $status');
      }
    });

    test('never retries write methods (POST/PUT/PATCH/DELETE)', () async {
      for (final method in const ['POST', 'PUT', 'PATCH', 'DELETE']) {
        final adapter = _ScriptedAdapter(
          (options, index) => Future.value(_json(503)),
        );
        final dio = _bareDio(_noDelay, adapter);

        await expectLater(
          dio.request<dynamic>('write', options: Options(method: method)),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              'statusCode',
              503,
            ),
          ),
          reason: method,
        );
        expect(adapter.requests.length, 1, reason: method);
      }
    });

    test('stops at maxAttempts and surfaces the last error', () async {
      final adapter = _ScriptedAdapter(
        (options, index) => Future.value(_json(503)),
      );
      final dio = _bareDio(_noDelay, adapter);

      await expectLater(
        dio.get<dynamic>('items'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
      expect(adapter.requests.length, 3);
    });

    test('RetryPolicy.none disables retries', () async {
      final adapter = _ScriptedAdapter(
        (options, index) => Future.value(_json(503)),
      );
      final dio = _bareDio(RetryPolicy.none, adapter);

      await expectLater(dio.get<dynamic>('items'), throwsA(isA<DioException>()));
      expect(adapter.requests.length, 1);
    });

    test('per-request skipKey opts out of retries', () async {
      final adapter = _ScriptedAdapter(
        (options, index) => Future.value(_json(503)),
      );
      final dio = _bareDio(_noDelay, adapter);

      await expectLater(
        dio.get<dynamic>(
          'items',
          options: Options(extra: {RetryInterceptor.skipKey: true}),
        ),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests.length, 1);
    });

    test('honors Retry-After (capped at maxDelay)', () async {
      const policy = RetryPolicy(
        maxAttempts: 2,
        baseDelay: Duration(milliseconds: 5),
        maxDelay: Duration(milliseconds: 60),
        jitter: 0,
      );
      final adapter = _ScriptedAdapter(
        (options, index) => Future.value(
          index == 0
              ? _json(429, headers: const {'retry-after': ['5']})
              : _json(200),
        ),
      );
      final dio = _bareDio(policy, adapter);
      final stopwatch = Stopwatch()..start();

      final res = await dio.get<dynamic>('items');

      stopwatch.stop();
      expect(res.statusCode, 200);
      expect(adapter.requests.length, 2);
      // Without the header the exponential delay would be ~5ms.
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(45));
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));
    });

    test('cancelling during backoff aborts without sending a retry', () async {
      const policy = RetryPolicy(
        maxAttempts: 3,
        baseDelay: Duration(seconds: 5),
        maxDelay: Duration(seconds: 5),
        jitter: 0,
      );
      final adapter = _ScriptedAdapter(
        (options, index) => Future<ResponseBody>.error(
          _connectionError(options),
        ),
      );
      final dio = _bareDio(policy, adapter);
      final token = CancelToken();
      final stopwatch = Stopwatch()..start();

      final future = dio.get<dynamic>('slow', cancelToken: token);
      Future<void>.delayed(
        const Duration(milliseconds: 40),
        () => token.cancel('user left'),
      );

      await expectLater(
        future,
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      stopwatch.stop();
      expect(adapter.requests.length, 1);
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));
    });

    test('DioClient.create retries safe reads with the bearer token', () async {
      final tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'tok', refreshToken: 'ref');
      final adapter = _ScriptedAdapter(
        (options, index) =>
            Future.value(index < 2 ? _json(503) : _json(200)),
      );
      final dio = DioClient.create(tokenStore: tokens, retryPolicy: _noDelay)
        ..httpClientAdapter = adapter;

      final res = await dio.get<Map<String, dynamic>>('items');

      expect(res.data, {'ok': true});
      expect(adapter.requests.length, 3);
      for (final request in adapter.requests) {
        expect(request.headers['Authorization'], 'Bearer tok');
      }
    });

    test('DioClient.create honors RetryPolicy.none', () async {
      final adapter = _ScriptedAdapter(
        (options, index) => Future.value(_json(503)),
      );
      final dio = DioClient.create(
        tokenStore: InMemoryTokenStore(),
        retryPolicy: RetryPolicy.none,
      )..httpClientAdapter = adapter;

      await expectLater(dio.get<dynamic>('items'), throwsA(isA<DioException>()));
      expect(adapter.requests.length, 1);
    });

    test('a 401 still reaches the auth refresh flow instead of being retried', () async {
      final tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'old', refreshToken: 'ref');
      final refresh = _FakeRefresh();
      final adapter = _ScriptedAdapter((options, index) {
        if (options.headers['Authorization'] == 'Bearer old') {
          return Future.value(_json(401, body: '{"code":"unauthorized"}'));
        }
        return Future.value(_json(200));
      });
      final dio = DioClient.create(
        tokenStore: tokens,
        refreshHandler: refresh,
        retryPolicy: _noDelay,
      )..httpClientAdapter = adapter;

      final res = await dio.get<Map<String, dynamic>>('me');

      expect(res.statusCode, 200);
      expect(refresh.calls, 1);
      expect(adapter.requests.length, 2);
      expect(adapter.requests[1].headers['Authorization'], 'Bearer new');
    });
  });
}
