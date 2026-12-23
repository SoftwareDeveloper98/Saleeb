import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';

/// Builds the fallback shown when a descendant reports a Flutter error.
///
/// [reset] clears the error and remounts the child subtree.
typedef ErrorFallbackBuilder =
    Widget Function(
      BuildContext context,
      Object error,
      StackTrace? stackTrace,
      VoidCallback reset,
    );

/// Catches uncaught Flutter framework errors (build/layout/paint) below it
/// and shows a localized retry screen instead of a blank or grey window.
///
/// It chains the previous [FlutterError.onError] (console/test reporting is
/// preserved) and restores it on dispose. Errors raised while the fallback is
/// already visible are only reported, so a broken fallback cannot loop.
class AppErrorBoundary extends StatefulWidget {
  const AppErrorBoundary({
    required this.child,
    this.fallbackBuilder,
    super.key,
  });

  final Widget child;
  final ErrorFallbackBuilder? fallbackBuilder;

  @override
  State<AppErrorBoundary> createState() => _AppErrorBoundaryState();
}

class _AppErrorBoundaryState extends State<AppErrorBoundary> {
  FlutterExceptionHandler? _previousOnError;
  late final FlutterExceptionHandler _handler = _handleFlutterError;
  Object? _error;
  StackTrace? _stackTrace;
  Object? _pendingError;
  StackTrace? _pendingStack;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _previousOnError = FlutterError.onError;
    FlutterError.onError = _handler;
  }

  @override
  void dispose() {
    if (FlutterError.onError == _handler) {
      FlutterError.onError = _previousOnError;
    }
    super.dispose();
  }

  void _handleFlutterError(FlutterErrorDetails details) {
    final previous = _previousOnError;
    if (previous != null) {
      previous(details);
    } else {
      FlutterError.presentError(details);
    }
    if (!mounted || _error != null) return;
    _pendingError ??= details.exception;
    _pendingStack ??= details.stack;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      // Never call setState while the tree is building/laying out.
      SchedulerBinding.instance.addPostFrameCallback((_) => _showPending());
    } else {
      _showPending();
    }
  }

  void _showPending() {
    final error = _pendingError;
    if (!mounted || error == null || _error != null) return;
    final stack = _pendingStack;
    _pendingError = null;
    _pendingStack = null;
    setState(() {
      _error = error;
      _stackTrace = stack;
    });
  }

  void _reset() {
    setState(() {
      _error = null;
      _stackTrace = null;
      _pendingError = null;
      _pendingStack = null;
      _generation++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      final stackTrace = _stackTrace;
      final custom = widget.fallbackBuilder;
      if (custom != null) return custom(context, error, stackTrace, _reset);
      return _DefaultErrorFallback(
        error: error,
        stackTrace: stackTrace,
        onRetry: _reset,
      );
    }
    return KeyedSubtree(key: ValueKey(_generation), child: widget.child);
  }
}

class _DefaultErrorFallback extends StatelessWidget {
  const _DefaultErrorFallback({
    required this.error,
    required this.stackTrace,
    required this.onRetry,
  });

  final Object error;
  final StackTrace? stackTrace;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cream,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.goldGradient,
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: 40,
                      color: AppColors.onGoldGradient,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.t('state.error'),
                    style: AppText.h2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.t('state.errorMsg'),
                    style: AppText.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: 10),
                    Text(
                      '$error',
                      style: AppText.caption.copyWith(color: AppColors.danger),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: context.t('common.retry'),
                    icon: Icons.refresh_rounded,
                    onPressed: onRetry,
                    dense: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
