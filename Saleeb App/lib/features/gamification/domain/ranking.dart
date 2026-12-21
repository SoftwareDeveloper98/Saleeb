/// Deterministic leaderboard maths. Pure and clock-free: the caller passes
/// "now". Periods follow Africa/Cairo (weeks start on a configurable day).
library;

import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';

/// Half-open `[start, end)`; `null` ends mean "no limit" (all time).
class PeriodRange {
  const PeriodRange(this.start, this.end);

  final DateTime? start;
  final DateTime? end;

  bool contains(DateTime t) => (start == null || !t.isBefore(start!)) && (end == null || t.isBefore(end!));

  static const allTime = PeriodRange(null, null);
}

abstract final class RankingEngine {
  /// The period containing [now], moved [back] periods into the past.
  /// Weeks begin on [weekStartDay] (`DateTime.monday..sunday`) at 00:00 Cairo.
  static PeriodRange range(Period p, DateTime now, {int weekStartDay = DateTime.saturday, int back = 0}) {
    switch (p) {
      case Period.all:
        return PeriodRange.allTime;
      case Period.week:
        final w = CairoTime.wall(now);
        final today = DateTime.utc(w.year, w.month, w.day);
        final since = (today.weekday - weekStartDay + 7) % 7;
        final first = today.subtract(Duration(days: since + 7 * back));
        final next = first.add(const Duration(days: 7));
        return PeriodRange(CairoTime.fromWall(first.year, first.month, first.day), CairoTime.fromWall(next.year, next.month, next.day));
      case Period.month:
        final w = CairoTime.wall(now);
        final idx = w.year * 12 + (w.month - 1) - back;
        final y = idx ~/ 12;
        final m = idx % 12 + 1;
        final ny = (idx + 1) ~/ 12;
        final nm = (idx + 1) % 12 + 1;
        return PeriodRange(CairoTime.fromWall(y, m, 1), CairoTime.fromWall(ny, nm, 1));
    }
  }

  /// Points per student inside [range] (reversals and adjustments are lines
  /// like any other, so they are already netted out).
  static Map<String, int> totals(Iterable<PointsTx> txs, PeriodRange range, {Set<String>? only}) {
    final out = <String, int>{};
    for (final t in txs) {
      if (only != null && !only.contains(t.studentId)) continue;
      if (!range.contains(t.at)) continue;
      out[t.studentId] = (out[t.studentId] ?? 0) + t.amount;
    }
    return out;
  }

  /// Ranks [studentIds]. Order: points ↓, then who reached their score
  /// EARLIER, then the student id (display order only). Students equal on
  /// both points and time SHARE a position (1, 2, 2, 4…). Students with no
  /// points are listed last and share the last position.
  static List<RankEntry> rank({
    required Iterable<String> studentIds,
    required Iterable<PointsTx> txs,
    required PeriodRange range,
    PeriodRange? previous,
  }) {
    final ids = studentIds.toSet();
    final sum = <String, int>{};
    final last = <String, DateTime>{};
    for (final t in txs) {
      if (!ids.contains(t.studentId) || !range.contains(t.at)) continue;
      sum[t.studentId] = (sum[t.studentId] ?? 0) + t.amount;
      final l = last[t.studentId];
      if (l == null || t.at.isAfter(l)) last[t.studentId] = t.at;
    }
    final rows = [for (final id in ids) (id: id, points: sum[id] ?? 0, at: last[id])];
    rows.sort((a, b) {
      final c = b.points.compareTo(a.points);
      if (c != 0) return c;
      if (a.at != null && b.at != null) {
        final d = a.at!.compareTo(b.at!);
        if (d != 0) return d;
      }
      return a.id.compareTo(b.id);
    });
    final prev = previous == null ? null : _positions(ids, txs, previous);
    final out = <RankEntry>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      var pos = i + 1;
      if (i > 0 && rows[i - 1].points == r.points && _sameMoment(rows[i - 1].at, r.at)) pos = out[i - 1].rank;
      final p = prev?[r.id];
      out.add(RankEntry(studentId: r.id, points: r.points, rank: pos, change: p == null ? null : p - pos));
    }
    return out;
  }

  static bool _sameMoment(DateTime? a, DateTime? b) => (a == null && b == null) || (a != null && b != null && a.isAtSameMomentAs(b));

  /// Positions in a previous period; students without any points then are absent.
  static Map<String, int> _positions(Set<String> ids, Iterable<PointsTx> txs, PeriodRange range) {
    final ranked = rank(studentIds: ids, txs: txs, range: range);
    final withPoints = totals(txs, range, only: ids);
    return {for (final e in ranked) if ((withPoints[e.studentId] ?? 0) != 0) e.studentId: e.rank};
  }

  /// Shared first place(s): everybody at rank 1 with points.
  static List<RankEntry> winners(List<RankEntry> board) => [for (final e in board) if (e.rank == 1 && e.points > 0) e];

  /// Weekly/monthly previous range helper.
  static PeriodRange? previousOf(Period p, DateTime now, int weekStartDay) => p == Period.all ? null : range(p, now, weekStartDay: weekStartDay, back: 1);
}

class RankEntry {
  const RankEntry({required this.studentId, required this.points, required this.rank, this.change});

  final String studentId;
  final int points;
  final int rank;

  /// Positions gained (+) or lost (−) against the previous period; `null` = no earlier rank.
  final int? change;
}
