import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

/// Result of validating a wheel's probability configuration.
///
/// UNITS: prize `weight`s are RELATIVE weights, not percentages. The chance of
/// a prize is `weight / total` where `total` is the sum over the prizes that
/// are enabled with a positive weight. [percent] holds those derived chances
/// (0..100) so the UI can show both without mixing them up.
class WeightReport {
  const WeightReport({required this.total, required this.percent, required this.errors, required this.warnings});

  final double total;
  final Map<String, double> percent;

  /// Translation keys. Errors block publishing; warnings do not.
  final List<String> errors;
  final List<String> warnings;

  bool get valid => errors.isEmpty;
}

/// Outcome of the prize-selection service (the single source of truth for what
/// a student wins; the animation only follows it).
class Draw {
  const Draw({required this.prize, required this.segmentIndex, required this.fallback});

  final WheelPrize prize;

  /// Index into `wheel.segments`.
  final int segmentIndex;

  /// True when no weighted prize could be won and the "try again" fallback was
  /// used instead.
  final bool fallback;
}

class WheelUser {
  const WheelUser({required this.id, this.gradeId, this.familyId, this.points = 0});

  final String id;
  final String? gradeId;
  final String? familyId;
  final int points;
}

/// Eligibility decision with an explanation the UI can show.
class Eligibility {
  const Eligibility.ok({this.remaining}) : ok = true, reasonKey = null, args = const {}, nextAt = null;

  const Eligibility.no(String this.reasonKey, {this.args = const {}, this.nextAt}) : ok = false, remaining = 0;

  final bool ok;
  final String? reasonKey;
  final Map<String, Object?> args;

  /// Spins left under the tightest limit (`null` = unlimited).
  final int? remaining;

  /// When the student may spin again (cooldown / daily / weekly limits).
  final DateTime? nextAt;
}

abstract final class WheelEngine {
  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _weekStart(DateTime d) => _day(d).subtract(Duration(days: d.weekday - DateTime.monday));

  /// Validates the probability configuration of [wheel].
  static WeightReport validate(LuckyWheel wheel) {
    final errors = <String>[];
    final warnings = <String>[];
    var total = 0.0;
    var anyBad = false;
    final enabled = [for (final p in wheel.prizes) if (p.enabled) p];
    for (final p in enabled) {
      if (!p.weight.isFinite) {
        errors.add('wheel.v.nonFinite');
        anyBad = true;
      } else if (p.weight < 0) {
        errors.add('wheel.v.negative');
        anyBad = true;
      } else {
        total += p.weight;
      }
    }
    if (enabled.isEmpty) {
      errors.add('wheel.v.noneEnabled');
    } else if (!anyBad && total <= 0) {
      errors.add('wheel.v.totalZero');
    }
    if (enabled.length == 1) warnings.add('wheel.v.onePrize');
    if (enabled.isNotEmpty && !enabled.any((p) => p.isTryAgain)) warnings.add('wheel.v.noFallback');
    if (enabled.any((p) => p.weight == 0)) warnings.add('wheel.v.zeroWeight');
    if (enabled.any((p) => !p.isTryAgain && p.quantity == 0)) warnings.add('wheel.v.soldOut');
    final percent = <String, double>{};
    final live = [for (final p in enabled) if (p.weight > 0 && p.weight.isFinite) p];
    final liveTotal = live.fold<double>(0, (a, p) => a + p.weight);
    for (final p in enabled) {
      percent[p.id] = liveTotal > 0 && p.weight > 0 && p.weight.isFinite ? p.weight / liveTotal * 100 : 0;
    }
    return WeightReport(total: total, percent: percent, errors: errors.toSet().toList(), warnings: warnings);
  }

  /// Weighted random selection.
  ///
  /// [next] returns a uniform number in [0,1) (inject a seeded generator in
  /// tests). Disabled, zero-weight, sold-out and expired prizes can never be
  /// drawn. When nothing can be won, the first enabled "try again" prize is
  /// returned as the fallback; `null` when even that does not exist.
  static Draw? draw(LuckyWheel wheel, DateTime now, double Function() next) {
    final segments = wheel.segments;
    final candidates = <int>[
      for (var i = 0; i < segments.length; i++) if (segments[i].winnable(now)) i,
    ];
    if (candidates.isEmpty) {
      final i = segments.indexWhere((p) => p.isTryAgain);
      if (i < 0) return null;
      return Draw(prize: segments[i], segmentIndex: i, fallback: true);
    }
    final total = candidates.fold<double>(0, (a, i) => a + segments[i].weight);
    var r = next() * total;
    for (final i in candidates) {
      r -= segments[i].weight;
      if (r < 0) return Draw(prize: segments[i], segmentIndex: i, fallback: false);
    }
    final last = candidates.last; // floating-point edge: r == total
    return Draw(prize: segments[last], segmentIndex: last, fallback: false);
  }

  /// May [user] spin [wheel] now? [history] = that user's spins on this wheel.
  static Eligibility eligibility({
    required LuckyWheel wheel,
    required WheelUser user,
    required List<WheelSpin> history,
    required DateTime now,
    bool featureEnabled = true,
  }) {
    if (!featureEnabled || !wheel.isLive) return const Eligibility.no('wheel.err.disabled');
    final today = _day(now);
    if (wheel.start != null && today.isBefore(_day(wheel.start!))) return Eligibility.no('wheel.err.notStarted', args: {'date': _ymd(wheel.start!)});
    if (wheel.end != null && today.isAfter(_day(wheel.end!))) return const Eligibility.no('wheel.err.ended');
    final r = wheel.rules;
    if (r.userIds.isNotEmpty && !r.userIds.contains(user.id)) return const Eligibility.no('wheel.err.user');
    if (r.gradeIds.isNotEmpty && !r.gradeIds.contains(user.gradeId)) return const Eligibility.no('wheel.err.grade');
    if (r.familyIds.isNotEmpty && !r.familyIds.contains(user.familyId)) return const Eligibility.no('wheel.err.family');
    if (user.points < r.minPoints) return Eligibility.no('wheel.err.minPoints', args: {'n': r.minPoints});
    if (!wheel.prizes.any((p) => p.enabled && (p.winnable(now) || p.isTryAgain))) return const Eligibility.no('wheel.err.noPrizes');

    final mine = [for (final s in history) if (s.userId == user.id && s.wheelId == wheel.id) s];
    int? remaining;
    void limit(int left) => remaining = remaining == null ? left : (left < remaining! ? left : remaining);

    if (r.spinsPerStudent != null) {
      final left = r.spinsPerStudent! - mine.length;
      if (left <= 0) return const Eligibility.no('wheel.err.limitTotal');
      limit(left);
    }
    if (r.spinsPerDay != null) {
      final n = mine.where((s) => !_day(s.at).isBefore(today)).length;
      if (n >= r.spinsPerDay!) return Eligibility.no('wheel.err.limitDay', nextAt: today.add(const Duration(days: 1)));
      limit(r.spinsPerDay! - n);
    }
    if (r.spinsPerWeek != null) {
      final ws = _weekStart(now);
      final n = mine.where((s) => !s.at.isBefore(ws)).length;
      if (n >= r.spinsPerWeek!) return Eligibility.no('wheel.err.limitWeek', nextAt: ws.add(const Duration(days: 7)));
      limit(r.spinsPerWeek! - n);
    }
    if (r.cooldownHours > 0 && mine.isNotEmpty) {
      final last = mine.map((s) => s.at).reduce((a, b) => a.isAfter(b) ? a : b);
      final until = last.add(Duration(hours: r.cooldownHours));
      if (now.isBefore(until)) return Eligibility.no('wheel.err.cooldown', nextAt: until);
    }
    return Eligibility.ok(remaining: remaining);
  }

  static String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Animation target: the rotation (radians, clockwise) that brings the
  /// middle of segment [index] under the pointer (at the top), after
  /// [rotations] extra full turns. Pure so the "animation lands on the drawn
  /// prize" guarantee is unit-testable.
  static double targetAngle({required int index, required int count, required int rotations, double jitter = 0}) {
    const full = 6.283185307179586;
    final seg = full / count;
    final centre = (index + 0.5) * seg + jitter.clamp(-0.4, 0.4) * seg;
    return rotations * full + (full - centre);
  }

  /// Which segment is under the pointer for a wheel rotated by [angle].
  static int segmentAt({required double angle, required int count}) {
    const full = 6.283185307179586;
    final seg = full / count;
    var a = (full - (angle % full)) % full;
    if (a < 0) a += full;
    return (a / seg).floor().clamp(0, count - 1);
  }
}
