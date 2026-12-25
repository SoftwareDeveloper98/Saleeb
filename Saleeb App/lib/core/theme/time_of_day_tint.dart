import 'package:flutter/widgets.dart';

/// The part of the day that drives the subtle ambient background tint.
enum DayPhase { dawn, morning, midday, afternoon, evening, night }

/// A calm, low-strength colour wash that shifts with the local time of day.
///
/// The tint is purely decorative: it is a few percent of colour blended into
/// the screen gradient, never touches text/contrast tokens, and is skipped
/// when effects are off or animations are disabled (see [AmbientTimeScope]).
@immutable
class TimeOfDayTint {
  const TimeOfDayTint({
    required this.phase,
    required this.color,
    required this.strength,
  });

  final DayPhase phase;
  final Color color;
  final double strength;

  /// The tint for a local wall-clock time. Pure and deterministic so it can be
  /// tested at any hour without touching the system clock.
  static TimeOfDayTint forTime(DateTime time) {
    final hour = time.hour;
    if (hour >= 5 && hour < 8) {
      return const TimeOfDayTint(
        phase: DayPhase.dawn,
        color: Color(0xFFFF9E7A),
        strength: 0.08,
      );
    }
    if (hour >= 8 && hour < 12) {
      return const TimeOfDayTint(
        phase: DayPhase.morning,
        color: Color(0xFFFFD58A),
        strength: 0.06,
      );
    }
    if (hour >= 12 && hour < 16) {
      return const TimeOfDayTint(
        phase: DayPhase.midday,
        color: Color(0xFF8EC5FF),
        strength: 0.05,
      );
    }
    if (hour >= 16 && hour < 18) {
      return const TimeOfDayTint(
        phase: DayPhase.afternoon,
        color: Color(0xFFFFB36B),
        strength: 0.07,
      );
    }
    if (hour >= 18 && hour < 21) {
      return const TimeOfDayTint(
        phase: DayPhase.evening,
        color: Color(0xFF8B6CF6),
        strength: 0.07,
      );
    }
    return const TimeOfDayTint(
      phase: DayPhase.night,
      color: Color(0xFF3B4B9A),
      strength: 0.08,
    );
  }

  /// Blends the tint into [base]; dark surfaces take a lighter wash so they
  /// never look washed out.
  Color apply(Color base, {bool dark = false}) =>
      Color.lerp(base, color, strength * (dark ? 0.55 : 1.0)) ?? base;
}

/// Publishes the current local time to [AppBackground] so its gradient can
/// carry the time-of-day tint. Disabled when effects are off, and ignored
/// when the system asks for reduced motion.
class AmbientTimeScope extends InheritedWidget {
  const AmbientTimeScope({
    required this.now,
    required this.enabled,
    required super.child,
    super.key,
  });

  final DateTime now;
  final bool enabled;

  static TimeOfDayTint? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AmbientTimeScope>();
    if (scope == null || !scope.enabled) return null;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return null;
    return TimeOfDayTint.forTime(scope.now);
  }

  @override
  bool updateShouldNotify(AmbientTimeScope oldWidget) =>
      now != oldWidget.now || enabled != oldWidget.enabled;
}
