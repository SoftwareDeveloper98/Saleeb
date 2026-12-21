import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';

/// Logs BLoC/Cubit lifecycle, events, transitions and errors globally.
///
/// Same coverage as the Flutter template's `AppBlocObserver`: events are
/// logged at info level, lifecycle/transitions at debug and failures at error
/// (with stack trace). Only runtime types are logged, never state payloads, so
/// user data and tokens cannot leak. Output is silent outside debug builds
/// because [LoggerService]'s console provider gates on `kDebugMode`.
class AppBlocObserver extends BlocObserver {
  AppBlocObserver(this._logger);

  final LoggerService _logger;

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    _logger.debug('BLoC Created: ${bloc.runtimeType}');
  }

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    _logger.info(
      'BLoC Event: ${bloc.runtimeType}, Event: ${event.runtimeType}',
    );
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    final from = change.currentState.runtimeType;
    final to = change.nextState.runtimeType;
    _logger.debug('BLoC Change: ${bloc.runtimeType}, $from -> $to');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _logger.error(
      'BLoC Error: ${bloc.runtimeType}',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    _logger.debug('BLoC Closed: ${bloc.runtimeType}');
  }
}
