import 'package:saleeb_app/core/logging/log_level.dart';
import 'package:saleeb_app/core/logging/providers/console_logger_provider.dart';
import 'package:saleeb_app/core/logging/providers/talker_logger_provider.dart';

/// Structured application logger (same shape as the Flutter template's
/// `LoggerService`).
///
/// Debug builds print through [ConsoleLoggerProvider]; release builds are
/// silent. Callers must never pass tokens, passwords or other secrets in
/// [message] or [data].
abstract class LoggerService {
  Future<void> init();

  void debug(String message, {Object? data});

  void info(String message, {Object? data});

  void warning(String message, {Object? data});

  void error(String message, {Object? error, StackTrace? stackTrace});

  void fatal(String message, {Object? error, StackTrace? stackTrace});

  void breadcrumb(String message, {Object? data});
}

/// A logging backend (console today, crash reporting later).
abstract class LoggerProvider {
  Future<void> init();

  void log(
    LogLevel level,
    String message, {
    Object? data,
    Object? error,
    StackTrace? stackTrace,
  });

  void breadcrumb(String message, {Object? data});
}

/// Fans every log call out to the registered [LoggerProvider]s.
///
/// A failing provider is swallowed so diagnostics can never break a request,
/// a BLoC transition or app start-up.
class LoggerServiceImpl implements LoggerService {
  LoggerServiceImpl({List<LoggerProvider>? providers})
    : _providers = providers ?? <LoggerProvider>[
        ConsoleLoggerProvider(),
        TalkerLoggerProvider(),
      ];

  final List<LoggerProvider> _providers;

  @override
  Future<void> init() async {
    for (final provider in _providers) {
      try {
        await provider.init();
      } on Object catch (_) {
        // Logging must never break start-up.
      }
    }
  }

  @override
  void debug(String message, {Object? data}) =>
      _log(LogLevel.debug, message, data: data);

  @override
  void info(String message, {Object? data}) =>
      _log(LogLevel.info, message, data: data);

  @override
  void warning(String message, {Object? data}) =>
      _log(LogLevel.warning, message, data: data);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) => _log(
    LogLevel.error,
    message,
    error: error,
    stackTrace: stackTrace,
  );

  @override
  void fatal(String message, {Object? error, StackTrace? stackTrace}) => _log(
    LogLevel.fatal,
    message,
    error: error,
    stackTrace: stackTrace,
  );

  @override
  void breadcrumb(String message, {Object? data}) {
    for (final provider in _providers) {
      try {
        provider.breadcrumb(message, data: data);
      } on Object catch (_) {
        // Logging must never break the caller.
      }
    }
  }

  void _log(
    LogLevel level,
    String message, {
    Object? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    for (final provider in _providers) {
      try {
        provider.log(
          level,
          message,
          data: data,
          error: error,
          stackTrace: stackTrace,
        );
      } on Object catch (_) {
        // Logging must never break the caller.
      }
    }
  }
}
