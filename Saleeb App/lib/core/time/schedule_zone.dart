/// Time zones used for scheduling.
///
/// "Local wall time" is represented as a `DateTime.utc(...)` whose fields are
/// the wall-clock fields (year, month, day, hour, minute) in that zone; the
/// real instant is always a UTC `DateTime`. Durations are added to the UTC
/// instant, so a 1-minute window is exactly 60 seconds even across a DST
/// change.
///
/// Only the zones the app needs are implemented (`Africa/Cairo`, `UTC`). To
/// support more regions add a [ScheduleZone] (or replace this with the
/// `timezone` package) and register it in [ScheduleZones].
abstract class ScheduleZone {
  const ScheduleZone();

  String get id;

  /// Offset from UTC at the instant [utc].
  Duration offsetAt(DateTime utc);

  /// Wall-clock fields of [utc] in this zone (as a UTC-flagged DateTime).
  DateTime toWall(DateTime utc) => utc.toUtc().add(offsetAt(utc));

  /// The instant of the wall time [y]-[m]-[d] [h]:[min] in this zone.
  ///
  /// A wall time that happens twice (clocks going back) resolves to its first
  /// occurrence; one that does not exist (clocks going forward) resolves to
  /// the same wall time read with the standard offset, i.e. just after the
  /// jump.
  DateTime toUtc(int y, int m, int d, int h, int min);
}

class FixedZone extends ScheduleZone {
  const FixedZone(this.id, this.offset);

  @override
  final String id;
  final Duration offset;

  @override
  Duration offsetAt(DateTime utc) => offset;

  @override
  DateTime toUtc(int y, int m, int d, int h, int min) => DateTime.utc(y, m, d, h, min).subtract(offset);
}

/// Egypt: UTC+2, with daylight saving (UTC+3) since 2023 from the last Friday
/// of April (00:00) to the last Thursday of October (24:00). Years before 2023
/// are treated as UTC+2 (the short DST periods of 2010 and 2014 are not
/// modelled; schedules in the past do not matter for a live campaign).
class CairoZone extends ScheduleZone {
  const CairoZone();

  static const _std = Duration(hours: 2);
  static const _dst = Duration(hours: 3);

  @override
  String get id => 'Africa/Cairo';

  static int _lastWeekday(int year, int month, int weekday) {
    var d = DateTime.utc(year, month + 1, 0); // last day of month
    while (d.weekday != weekday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d.day;
  }

  /// UTC instant DST starts / ends in [year] (null before 2023).
  static ({DateTime start, DateTime end})? dstRange(int year) {
    if (year < 2023) return null;
    final start = DateTime.utc(year, 4, _lastWeekday(year, 4, DateTime.friday)).subtract(_std);
    final end = DateTime.utc(year, 10, _lastWeekday(year, 10, DateTime.thursday) + 1).subtract(_dst);
    return (start: start, end: end);
  }

  @override
  Duration offsetAt(DateTime utc) {
    final u = utc.toUtc();
    final r = dstRange(u.year);
    if (r == null) return _std;
    return !u.isBefore(r.start) && u.isBefore(r.end) ? _dst : _std;
  }

  @override
  DateTime toUtc(int y, int m, int d, int h, int min) {
    final wall = DateTime.utc(y, m, d, h, min);
    final viaDst = wall.subtract(_dst);
    if (offsetAt(viaDst) == _dst) return viaDst; // first occurrence wins
    final viaStd = wall.subtract(_std);
    return viaStd; // also the "gap" case
  }
}

abstract final class ScheduleZones {
  static const cairo = CairoZone();
  static const utc = FixedZone('UTC', Duration.zero);
  static const defaultId = 'Africa/Cairo';

  static const all = <ScheduleZone>[cairo, utc];

  static ScheduleZone byId(String? id) {
    for (final z in all) {
      if (z.id == id) return z;
    }
    return cairo;
  }
}
