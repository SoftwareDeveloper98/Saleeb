import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:saleeb_app/app/app.dart';
import 'package:saleeb_app/app/app_bloc_observer.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/config/app_flavor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';
import 'package:saleeb_app/core/network/api_health.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';

/// Shared start-up used by every flavor entry point.
///
/// Mirrors the Flutter template's `main_common.dart`: everything runs inside
/// `runZonedGuarded`, a [LoggerService] is initialized first, Flutter/async
/// errors are logged globally, `Bloc.observer` is installed and start-up
/// config + API reachability are logged (debug builds only; release is silent
/// because the console provider gates on `kDebugMode`).
Future<void> bootstrap(AppFlavor flavor) async {
  final logger = LoggerServiceImpl();
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      AppConfig.validateReleaseConfiguration();
      // Clean web URLs (/shared/events/EV-01) so deep links and PWA routes match the app routes.
      usePathUrlStrategy();
      AppFlavor.current = flavor;
      await logger.init();
      _installErrorHandlers(logger);
      Bloc.observer = AppBlocObserver(logger);

      _logStartupConfig(logger, flavor);
      if (!kReleaseMode) unawaited(ApiHealth.probe(logger: logger));

      await initializeDateFormatting();
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      AppImage.configureCache();
      await configureDependencies(logger: logger);
      TouchFeedback.configure(
        soundsEnabled: sl<LocalStorage>().touchSoundsEnabled,
        chimeEnabled: sl<LocalStorage>().seasonChimeEnabled,
      );
      logger.info('[BOOT] dependencies ready');
      runApp(const SaleebApp());
    },
    (error, stack) {
      logger.fatal('[ZONE] Uncaught zone error', error: error, stackTrace: stack);
    },
  );
}

/// Logs framework build/layout/paint errors and uncaught async errors.
///
/// Previous handlers are chained (so `AppErrorBoundary` and Flutter's own
/// `presentError` keep working).
void _installErrorHandlers(LoggerService logger) {
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    final context = details.context;
    logger.error(
      '[FLUTTER] ${context == null ? '' : '$context: '}'
      '${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
    );
    if (previousOnError != null) {
      previousOnError(details);
    } else {
      FlutterError.presentError(details);
    }
  };

  final previousPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logger.error(
      '[PLATFORM] Uncaught async error',
      error: error,
      stackTrace: stack,
    );
    previousPlatformError?.call(error, stack);
    return true;
  };
}

/// Logs the active flavor and compile-time configuration (never secrets).
void _logStartupConfig(LoggerService logger, AppFlavor flavor) {
  final api = AppConfig.apiBaseUrl.isEmpty ? '(none)' : AppConfig.apiBaseUrl;
  final mode = kReleaseMode
      ? 'release'
      : kDebugMode
      ? 'debug'
      : 'profile';
  final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
  logger.info('[ENV] flavor=${flavor.id} api=$api');
  logger.info(
    '[ENV] mode=$mode platform=$platform '
    'logging=${kDebugMode && AppConfig.enableLogging ? 'on' : 'off'} '
    'connectTimeout=${AppConfig.connectTimeout.inSeconds}s '
    'receiveTimeout=${AppConfig.receiveTimeout.inSeconds}s',
  );
  logger.info(
    '[ENV] dart-define: APP_FLAVOR='
    '${const String.fromEnvironment('APP_FLAVOR').isEmpty ? 'unset' : const String.fromEnvironment('APP_FLAVOR')}, '
    'API_BASE_URL=${AppConfig.apiBaseUrl.isEmpty ? 'unset' : AppConfig.apiBaseUrl}, '
    'ENABLE_LOGGING=${AppConfig.enableLogging}',
  );
}
