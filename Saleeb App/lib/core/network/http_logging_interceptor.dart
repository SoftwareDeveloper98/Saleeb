import 'package:dio/dio.dart';
import 'package:saleeb_app/core/logging/log_redactor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';

/// Logs request, response and error details through [LoggerService], with a
/// template-style outline:
///
/// ```
/// +-- REQUEST ------------------------------------------
/// | GET http://10.0.2.2:5299/api/v1/health/ready
/// | Headers: {Accept: application/json}
/// +-----------------------------------------------------
/// ```
///
/// Headers and bodies are masked by [LogRedactor] (Authorization, cookies,
/// passwords, access/refresh tokens) and truncated to 1000 characters. Request
/// and response headers plus response/error details are logged; logging is
/// wrapped in try/catch so a formatting failure can never break a request;
/// [handler.next] is always called.
class HttpLoggingInterceptor extends Interceptor {
  HttpLoggingInterceptor({
    required this.logger,
    this.logHeaders = true,
    this.logRequestBody = true,
    this.logResponseBody = true,
  });

  final LoggerService logger;
  final bool logHeaders;
  final bool logRequestBody;
  final bool logResponseBody;

  static const String _startedAtKey = 'saleeb_logging_started_at_us';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    try {
      options.extra[_startedAtKey] = DateTime.now().microsecondsSinceEpoch;
      final lines = <String>[
        '+-- REQUEST ------------------------------------------',
        '| ${options.method} ${LogRedactor.url(options.uri)}',
      ];
      if (logHeaders && options.headers.isNotEmpty) {
        lines.add('| Headers: ${LogRedactor.headers(options.headers)}');
      }
      if (logRequestBody && options.data != null) {
        lines.add('| Body: ${_body(options.data)}');
      }
      lines.add('+-----------------------------------------------------');
      logger.debug(lines.join('\n'));
    } on Object catch (_) {
      // Logging must never break a request.
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    try {
      final options = response.requestOptions;
      final lines = <String>[
        '+-- RESPONSE -----------------------------------------',
        '| ${options.method} ${LogRedactor.url(options.uri)}',
        '| Status: ${response.statusCode} (${_elapsedMs(options)} ms)',
      ];
      final responseHeaders = _responseHeaders(response);
      if (responseHeaders != null) {
        lines.add('| Headers: $responseHeaders');
      }
      if (logResponseBody && response.data != null) {
        lines.add('| Body: ${_body(response.data)}');
      }
      lines.add('+-----------------------------------------------------');
      logger.debug(lines.join('\n'));
    } on Object catch (_) {
      // Logging must never break a response.
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    try {
      final options = err.requestOptions;
      final status = err.response?.statusCode;
      final lines = <String>[
        '+-- ERROR --------------------------------------------',
        '| ${options.method} ${LogRedactor.url(options.uri)}',
        '| ${err.type.name}${status == null ? '' : ' | Status: $status'} '
            '(${_elapsedMs(options)} ms)',
        '| Message: ${LogRedactor.truncate(LogRedactor.text(err.message ?? ''))}',
      ];
      final responseHeaders = _responseHeaders(err.response);
      if (responseHeaders != null) {
        lines.add('| Headers: $responseHeaders');
      }
      if (err.response?.data != null) {
        lines.add('| Body: ${_body(err.response!.data)}');
      }
      lines.add('+-----------------------------------------------------');
      logger.error(
        lines.join('\n'),
        error: err.error,
        stackTrace: err.stackTrace,
      );
    } on Object catch (_) {
      // Logging must never break error handling.
    }
    handler.next(err);
  }

  String? _responseHeaders(Response<dynamic>? response) {
    final raw = response?.headers.map;
    if (!logHeaders || raw == null || raw.isEmpty) return null;
    final headers = <String, Object?>{};
    raw.forEach((key, values) {
      headers[key] = values.length == 1 ? values.first : values.join(', ');
    });
    return LogRedactor.headers(headers).toString();
  }

  String _body(Object? data) {
    if (data is FormData) {
      return '<multipart form: ${data.fields.length} fields, '
          '${data.files.length} files>';
    }
    return LogRedactor.body(data);
  }

  int _elapsedMs(RequestOptions options) {
    final started = options.extra[_startedAtKey];
    if (started is! int) return 0;
    final elapsed = DateTime.now().microsecondsSinceEpoch - started;
    return elapsed < 0 ? 0 : elapsed ~/ 1000;
  }
}
