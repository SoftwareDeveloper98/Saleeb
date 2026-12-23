import 'dart:async';

import 'package:flutter/widgets.dart';

/// A periodic timer that only runs while the app is in the foreground.
///
/// When no Flutter binding exists (pure unit tests) or no lifecycle state has
/// been reported yet, the timer is treated as active. Moving the app to the
/// background cancels the single periodic timer; returning to the foreground
/// restarts it, optionally fires one immediate tick so stale data catches up,
/// and invokes [onResume]. [dispose] cancels the timer and removes the
/// lifecycle observer.
class LifecyclePeriodicTimer {
  LifecyclePeriodicTimer({
    required this.interval,
    required this.onTick,
    this.onResume,
    this.tickOnResume = true,
    this.skipWhileBusy = false,
    bool autostart = true,
  }) {
    _attachLifecycle();
    if (autostart) start();
  }

  final Duration interval;
  final FutureOr<void> Function() onTick;
  final VoidCallback? onResume;
  final bool tickOnResume;
  final bool skipWhileBusy;

  Timer? _timer;
  _LifecycleObserver? _observer;
  WidgetsBinding? _binding;
  bool _foreground = true;
  bool _disposed = false;
  bool _busy = false;

  void start() {
    if (_disposed) return;
    _startTimer();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    stop();
    final observer = _observer;
    if (observer != null) _binding?.removeObserver(observer);
    _observer = null;
    _binding = null;
  }

  void _attachLifecycle() {
    try {
      final binding = WidgetsBinding.instance;
      _binding = binding;
      _foreground = _isForeground(binding.lifecycleState);
      _observer = _LifecycleObserver(_handleLifecycle);
      binding.addObserver(_observer!);
    } catch (_) {
      // No binding (pure Dart tests): timers behave like plain periodic timers.
      _binding = null;
      _observer = null;
      _foreground = true;
    }
  }

  static bool _isForeground(AppLifecycleState? state) =>
      state == null || state == AppLifecycleState.resumed;

  void _handleLifecycle(AppLifecycleState state) {
    if (_disposed) return;
    final foreground = _isForeground(state);
    if (foreground == _foreground) return;
    _foreground = foreground;
    if (foreground) {
      _startTimer();
      if (state == AppLifecycleState.resumed) {
        if (tickOnResume) _fire();
        onResume?.call();
      }
    } else {
      stop();
    }
  }

  void _startTimer() {
    if (_disposed || _timer != null || !_foreground) return;
    _timer = Timer.periodic(interval, (_) => _fire());
  }

  void _fire() {
    if (_disposed || !_foreground) return;
    if (skipWhileBusy && _busy) return;
    final result = onTick();
    if (result is Future) {
      if (skipWhileBusy) {
        _busy = true;
        unawaited(
          result.then<void>(
            (_) => _busy = false,
            onError: (Object _, StackTrace _) => _busy = false,
          ),
        );
      } else {
        unawaited(result.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
      }
    }
  }
}

class _LifecycleObserver with WidgetsBindingObserver {
  _LifecycleObserver(this._onState);

  final void Function(AppLifecycleState state) _onState;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _onState(state);
}
