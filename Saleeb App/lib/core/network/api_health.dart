import 'package:dio/dio.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/logging/log_redactor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';

/// Debug-time reachability check of the .NET API (`GET /health/ready`).
///
/// It only logs one line to the console, e.g.
/// `[API] http://10.0.2.2:5299/health/ready -> 200 Healthy`, so a wrong
/// `API_BASE_URL`, a stopped backend or a blocked port is obvious at start-up.
/// It never touches app state and is skipped when `API_BASE_URL` is empty.
/// Output goes through [LoggerService], so release builds stay silent.
abstract final class ApiHealth {
  static Future<bool> probe({LoggerService? logger}) async {
    final base = AppConfig.apiBaseUrl;
    if (base.isEmpty) return false;
    final url = Uri.parse(base).resolve('/health/ready');
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
        validateStatus: (_) => true,
      ),
    );
    try {
      final response = await dio.getUri<dynamic>(url);
      final body = LogRedactor.truncate(
        '${response.data}',
        maxLength: 120,
      );
      logger?.info('[API] ${LogRedactor.url(url)} -> ${response.statusCode} $body');
      return response.statusCode == 200;
    } on DioException catch (e) {
      logger?.warning(
        '[API] ${LogRedactor.url(url)} unreachable (${e.type.name}): '
        '${LogRedactor.truncate(LogRedactor.text(e.message ?? ''))}',
      );
      return false;
    } finally {
      dio.close();
    }
  }
}
