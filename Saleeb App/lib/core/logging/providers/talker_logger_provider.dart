import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/logging/log_level.dart';
import 'package:saleeb_app/core/logging/log_redactor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';
import 'package:saleeb_app/core/logging/talker_service.dart';

/// Bridges the existing application logger into Talker's searchable history.
/// Messages are redacted again at this boundary so new callers cannot
/// accidentally persist credentials in the diagnostics screen.
class TalkerLoggerProvider implements LoggerProvider {
  static bool get _enabled => kDebugMode && AppConfig.enableLogging;

  @override
  Future<void> init() async {}

  @override
  void log(
    LogLevel level,
    String message, {
    Object? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!_enabled) return;
    final safeMessage = LogRedactor.text(message);
    final safeData = data == null ? null : LogRedactor.body(data);
    final rendered = safeData == null ? safeMessage : '$safeMessage\n$safeData';
    final talker = TalkerService.instance;
    switch (level) {
      case LogLevel.debug:
        talker.debug(rendered);
        break;
      case LogLevel.info:
        talker.info(rendered);
        break;
      case LogLevel.warning:
        talker.warning(rendered);
        break;
      case LogLevel.error:
        talker.error(rendered, _safeError(error), stackTrace);
        break;
      case LogLevel.fatal:
        talker.handle(_safeError(error) ?? rendered, stackTrace, rendered);
        break;
    }
  }

  @override
  void breadcrumb(String message, {Object? data}) {
    if (!_enabled) return;
    final safeMessage = LogRedactor.text(message);
    final safeData = data == null ? null : LogRedactor.body(data);
    TalkerService.instance.info(
      '[BREADCRUMB] $safeMessage${safeData == null ? '' : '\n$safeData'}',
    );
  }

  Object? _safeError(Object? error) =>
      error == null ? null : LogRedactor.text(error.toString());
}
