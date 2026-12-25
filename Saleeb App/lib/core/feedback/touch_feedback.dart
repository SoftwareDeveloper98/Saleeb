import 'dart:async';

import 'package:flutter/services.dart';

/// Lightweight platform-native sound and haptic feedback for touch controls.
///
/// Sounds default on, are persisted separately from push notification audio,
/// and can be disabled in Settings. Unsupported platforms safely ignore system
/// sound and haptic requests.
abstract final class TouchFeedback {
  static bool _soundsEnabled = true;
  static bool _chimeEnabled = true;
  static DateTime? _lastTapSound;

  static bool get soundsEnabled => _soundsEnabled;
  static bool get chimeEnabled => _chimeEnabled;

  static void configure({required bool soundsEnabled, bool chimeEnabled = true}) {
    _soundsEnabled = soundsEnabled;
    _chimeEnabled = chimeEnabled;
  }

  static void setSoundsEnabled(bool enabled) {
    _soundsEnabled = enabled;
  }

  static void setChimeEnabled(bool enabled) {
    _chimeEnabled = enabled;
  }

  /// Soft chime for a season change, with its own on/off switch.
  static void chime() {
    if (!_soundsEnabled || !_chimeEnabled) return;
    unawaited(SystemSound.play(SystemSoundType.alert).catchError((Object _) {}));
  }

  /// Short native click for an accepted tap. Rapid repeated events are lightly
  /// throttled so repeated taps don't turn into a noisy buzz.
  static void tap() {
    if (!_soundsEnabled) return;
    final now = DateTime.now();
    final last = _lastTapSound;
    if (last != null && now.difference(last) < const Duration(milliseconds: 45)) {
      return;
    }
    _lastTapSound = now;
    _play(SystemSoundType.click);
  }

  /// A slightly more noticeable confirmation sound for success moments.
  static void alert() {
    _play(SystemSoundType.alert);
  }

  /// Soft selection haptic plus the optional native tap sound.
  static void selection() {
    tap();
    unawaited(HapticFeedback.selectionClick().catchError((Object _) {}));
  }

  static void _play(SystemSoundType type) {
    if (!_soundsEnabled) return;
    unawaited(SystemSound.play(type).catchError((Object _) {}));
  }
}
