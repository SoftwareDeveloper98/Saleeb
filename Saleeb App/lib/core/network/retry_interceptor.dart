import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/retry_policy.dart';

/// Retries transient failures of safe requests with exponential backoff.
///
/// Register before auth interceptors: Dio runs error interceptors in FIFO
/// order, so retryable 5xx/network failures are retried before token refresh
/// runs, while a 401 still goes straight to the auth interceptor. Retried
/// requests re-enter the full interceptor chain, so they also pick up a fresh
/// bearer token. Set `Options(extra: {RetryInterceptor.skipKey: true})` on a
/// single request to opt out.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.policy = const RetryPolicy(),
    this.random,
  });

  /// Number of retries already performed for a request.
  static const attemptKey = 'retryAttempt';

  /// Per-request opt-out flag (`extra[skipKey] = true`).
  static const skipKey = 'skipRetry';

  final Dio _dio;
  final RetryPolicy policy;

  /// Injectable randomness for deterministic tests.
  final Random? random;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[attemptKey] as int?) ?? 0;
    if (!policy.enabled ||
        attempt + 1 >= policy.maxAttempts ||
        !_isRetryable(err)) {
      handler.next(err);
      return;
    }

    final retryNumber = attempt + 1;
    final delay = policy.delayFor(
      retryNumber,
      retryAfterSeconds: _retryAfterSeconds(err.response),
      random: random,
    );
    final cancelled = await _waitOrCancel(delay, options.cancelToken);
    if (cancelled) {
      handler.next(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: err,
        ),
      );
      return;
    }

    final retryOptions = options.copyWith(
      extra: {...options.extra, attemptKey: retryNumber},
    );
    try {
      // A retried failure re-enters this interceptor with attempt+1 and keeps
      // going until maxAttempts; the final error propagates back up.
      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _isRetryable(DioException err) {
    final options = err.requestOptions;
    if (options.extra[skipKey] == true) return false;
    if (err.type == DioExceptionType.cancel) return false;
    if (options.cancelToken?.isCancelled ?? false) return false;
    if (!policy.retryableMethods.contains(options.method.toUpperCase())) {
      return false;
    }
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        return policy.retryableStatusCodes.contains(err.response?.statusCode);
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
      case DioExceptionType.transformTimeout:
        return false;
    }
  }

  int? _retryAfterSeconds(Response<dynamic>? response) {
    final raw = response?.headers.value('retry-after');
    if (raw == null) return null;
    final seconds = int.tryParse(raw.trim());
    return seconds != null && seconds >= 0 ? seconds : null;
  }

  /// Waits for [delay] or until [token] is cancelled; returns `true` when
  /// cancelled so no retry is sent.
  Future<bool> _waitOrCancel(Duration delay, CancelToken? token) async {
    if (token == null) {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return false;
    }
    if (token.isCancelled) return true;
    if (delay <= Duration.zero) return false;
    final done = Completer<bool>();
    late final Timer timer;
    timer = Timer(delay, () {
      if (!done.isCompleted) done.complete(false);
    });
    token.whenCancel.then((_) {
      timer.cancel();
      if (!done.isCompleted) done.complete(true);
    });
    return done.future;
  }
}
