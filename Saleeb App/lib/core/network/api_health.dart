import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/logging/log_redactor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';

/// Debug-time reachability check of the .NET API (`GET /health/ready`).
///
/// It only logs to the console, e.g.
/// `[API] http://127.0.0.1:5299/health/ready -> 200 Healthy`, so a wrong
/// `API_BASE_URL`, a stopped backend or a blocked port is obvious at start-up.
/// When the API cannot be reached it adds one line saying what to check for
/// that kind of address ([hintFor]). It never touches app state and is skipped
/// when `API_BASE_URL` is empty. Output goes through [LoggerService], so
/// release builds stay silent.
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
        '${LogRedactor.truncate(LogRedactor.text(e.message ?? ''))}\n'
        '[API] ${hintFor(url, e.type, android: defaultTargetPlatform == TargetPlatform.android && !kIsWeb)}',
      );
      return false;
    } finally {
      dio.close();
    }
  }

  /// What to check when [url] cannot be reached, by the kind of address.
  @visibleForTesting
  static String hintFor(Uri url, DioExceptionType type, {required bool android}) {
    final port = url.hasPort ? url.port : (url.scheme == 'https' ? 443 : 80);
    const start = 'Start the API on the PC (Visual Studio profile "http", or scripts\\run_backend.bat) '
        'and open http://localhost:5299/health/ready there';
    switch (url.host) {
      case '127.0.0.1' || 'localhost' when android:
        // adb reverse accepts the connection on the device and drops it when
        // nothing listens on the PC: "Connection closed before full header".
        return '$start. This address reaches the PC through `adb reverse`: '
            '`adb reverse --list` must show tcp:$port (run `adb reverse tcp:$port tcp:$port` '
            'after connecting or rebooting the device).';
      case '127.0.0.1' || 'localhost':
        return '$start.';
      case '10.0.2.2':
        return '$start. 10.0.2.2 works only inside the Android emulator; use env/production.emulator.json '
            '(127.0.0.1 + adb reverse) for an emulator or a phone on USB.';
      default:
        return type == DioExceptionType.connectionTimeout
            ? '$start with scripts\\run_backend.bat (all interfaces), check that ${url.host} is the PC\'s '
                'current address and that port $port is allowed in Windows Firewall.'
            : '$start and check that ${url.host}:$port is the right address.';
    }
  }
}
