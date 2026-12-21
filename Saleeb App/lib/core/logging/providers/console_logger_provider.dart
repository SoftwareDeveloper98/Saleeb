import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/logging/log_level.dart';
import 'package:saleeb_app/core/logging/log_redactor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';

/// Color-coded, timestamped console logging through the `logger` package.
///
/// Mirrors the Flutter template's `ConsoleLoggerProvider`: output is produced
/// only in debug builds (and only while [AppConfig.enableLogging] is true), so
/// release and profile builds stay silent. Formatting follows the template:
/// `PrettyPrinter` with `DateTimeFormat.onlyTimeAndSinceStart`. Message, data
/// and error objects are passed through [LogRedactor.text] as a final safety
/// net so no caller can leak credentials or tokens into the console.
class ConsoleLoggerProvider implements LoggerProvider {
  Logger? _logger;

  static bool get _enabled => kDebugMode && AppConfig.enableLogging;

  @override
  Future<void> init() async {
    if (!_enabled) return;
    _logger ??= Logger(
      printer: PrettyPrinter(
        dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
        // Ordinary log lines skip logger-internal stack frames; errors keep
        // the default errorMethodCount stack trace.
        methodCount: 0,
      ),
      output: _DebugPrintLogOutput(),
    );
  }

  @override
  void log(
    LogLevel level,
    String message, {
    Object? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final logger = _logger;
    if (!_enabled || logger == null) return;
    final safeMessage = LogRedactor.text(message);
    final safeData = data == null ? null : LogRedactor.text('$data');
    final safeError = error == null ? null : LogRedactor.text('$error');
    final text = safeData == null ? safeMessage : '$safeMessage\n$safeData';
    switch (level) {
      case LogLevel.debug:
        logger.d(text);
      case LogLevel.info:
        logger.i(text);
      case LogLevel.warning:
        logger.w(text);
      case LogLevel.error:
        logger.e(text, error: safeError, stackTrace: stackTrace);
      case LogLevel.fatal:
        logger.f(text, error: safeError, stackTrace: stackTrace);
    }
  }

  @override
  void breadcrumb(String message, {Object? data}) {
    final logger = _logger;
    if (!_enabled || logger == null) return;
    final text = data == null ? message : '$message\n$data';
    logger.i('[BREADCRUMB] ${LogRedactor.text(text)}');
  }
}

/// Sends each formatted line through [debugPrint], which is what Flutter's
/// tooling and device/emulator consoles capture best.
class _DebugPrintLogOutput extends LogOutput {
  @override
  void output(OutputEvent event) {
    for (final line in event.lines) {
      debugPrint(line);
    }
  }
}
