import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';
import 'package:saleeb_app/core/logging/talker_service.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/logging/log_redactor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';
import 'package:saleeb_app/core/network/http_logging_interceptor.dart';
import 'package:saleeb_app/core/network/retry_interceptor.dart';
import 'package:saleeb_app/core/network/retry_policy.dart';
import 'package:saleeb_app/core/network/token_store.dart';

/// Builds the app-wide [Dio] instance.
///
/// Repositories (never widgets) use it once real remote data sources exist.
/// It adds a bearer header when a token is available and retries once after
/// a successful token refresh. Safe requests (GET/HEAD/OPTIONS) are retried
/// with exponential backoff on transient timeouts, connection errors and
/// 408/429/502/503/504 responses (see [RetryPolicy]); writes are never
/// replayed automatically.
abstract final class DioClient {
  static Dio create({
    required TokenStore tokenStore,
    RefreshTokenHandler refreshHandler = const NoopRefreshTokenHandler(),
    RetryPolicy retryPolicy = const RetryPolicy(),
    LoggerService? logger,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: const {'Accept': 'application/json'},
      ),
    );
    if (retryPolicy.enabled) {
      // Added before auth so the FIFO error chain retries first and 401s go
      // directly to the auth interceptor.
      dio.interceptors.add(RetryInterceptor(dio, policy: retryPolicy));
    }
    dio.interceptors.add(
      _AuthInterceptor(dio, tokenStore: tokenStore, refresh: refreshHandler),
    );
    if (logger != null && kDebugMode && AppConfig.enableLogging) {
      // The existing interceptor emits detailed, redacted payloads into
      // LoggerService (and thus Talker's history). Talker's interceptor adds
      // searchable HTTP event types; it omits request/error payloads and
      // headers, while sanitizing response data before it is retained.
      dio.interceptors.add(HttpLoggingInterceptor(logger: logger));
      dio.interceptors.add(
        TalkerDioLogger(
          talker: TalkerService.instance,
          settings: TalkerDioLoggerSettings(
            printRequestData: false,
            printRequestHeaders: false,
            printRequestExtra: false,
            printResponseHeaders: false,
            printResponseData: true,
            responseDataConverter: (response) =>
                LogRedactor.body(response.data),
            printErrorData: false,
            printErrorHeaders: false,
            requestFilter: (options) =>
                !LogRedactor.hasSensitiveUrl(options.uri),
            responseFilter: (response) =>
                !LogRedactor.hasSensitiveUrl(response.requestOptions.uri),
            errorFilter: (error) =>
                !LogRedactor.hasSensitiveUrl(error.requestOptions.uri),
          ),
        ),
      );
    }
    return dio;
  }

  /// Maps a Dio error to a domain [Failure].
  static Failure mapError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return NetworkFailure(error.message);
      default:
        final status = error.response?.statusCode;
        if (status == 401 || status == 403) return const UnauthorizedFailure();
        if (status == 404) return const NotFoundFailure();
        return UnexpectedFailure(error);
    }
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(
    this._dio, {
    required this.tokenStore,
    required this.refresh,
  });

  final Dio _dio;
  final TokenStore tokenStore;
  final RefreshTokenHandler refresh;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = tokenStore.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final retried = err.requestOptions.extra['retried'] == true;
    if (err.response?.statusCode == 401 && !retried) {
      final newToken = await refresh.refresh();
      if (newToken != null) {
        await tokenStore.save(
          accessToken: newToken,
          refreshToken: tokenStore.refreshToken,
        );
        final options = err.requestOptions
          ..extra['retried'] = true
          ..headers['Authorization'] = 'Bearer $newToken';
        try {
          return handler.resolve(await _dio.fetch<dynamic>(options));
        } on DioException catch (e) {
          return handler.next(e);
        }
      }
    }
    handler.next(err);
  }
}
