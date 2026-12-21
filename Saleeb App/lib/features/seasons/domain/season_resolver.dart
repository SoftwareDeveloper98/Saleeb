import 'package:saleeb_app/features/seasons/domain/coptic_calendar.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';

/// Why a season is active.
enum SeasonSource { override, schedule, calendar, regular }

class ActiveSeason {
  const ActiveSeason({
    required this.season,
    required this.source,
    required this.span,
    this.alsoToday = const [],
  });

  final SeasonDefinition season;
  final SeasonSource source;

  /// Dates of this occurrence (null for the regular season / open override).
  final DateSpan? span;

  /// Lower-priority occasions that also apply today.
  final List<SeasonDefinition> alsoToday;
}

/// Calendar rules → dates, and the priority system that picks one season.
/// Pure Dart; no UI, no storage.
class SeasonResolver {
  const SeasonResolver({required this.seasons, this.settings = const SeasonSettings()});

  final List<SeasonDefinition> seasons;
  final SeasonSettings settings;

  /// Orthodox Easter of [year], honouring an admin correction.
  DateTime easterOf(int year) => settings.easterOverrides[year] ?? CopticCalendar.orthodoxEaster(year);

  /// The span(s) of [def] that can touch [year] (checks neighbours so ranges
  /// crossing New Year work).
  List<DateSpan> spansAround(SeasonDefinition def, int year) {
    final out = <DateSpan>[];
    for (var y = year - 1; y <= year + 1; y++) {
      final s = _spanForYear(def, y);
      if (s != null) out.add(s);
    }
    return out;
  }

  DateSpan? _spanForYear(SeasonDefinition def, int y) {
    final fixed = def.yearOverrides[y];
    if (fixed != null) return fixed;
    final r = def.rule;
    switch (r.type) {
      case SeasonRuleType.none:
        return null;
      case SeasonRuleType.easter:
        final e = easterOf(y);
        return DateSpan(addDays(e, r.startOffset), addDays(e, r.endOffset));
      case SeasonRuleType.easterToCoptic:
        final start = addDays(easterOf(y), r.startOffset);
        final cy = CopticCalendar.copticYearOf(start);
        var end = CopticCalendar.observedFixed(cy, r.endMonth, r.endDay, julianAnchored: r.julianAnchored);
        if (end.isBefore(start)) end = start;
        return DateSpan(start, end);
      case SeasonRuleType.gregorian:
        final s = DateTime.utc(y, r.startMonth, r.startDay);
        var e = DateTime.utc(y, r.endMonth, r.endDay);
        if (e.isBefore(s)) e = DateTime.utc(y + 1, r.endMonth, r.endDay);
        return DateSpan(s, e);
      case SeasonRuleType.range:
        if (r.start == null || r.end == null) return null;
        // A one-off range is only offered once (for the year it starts in).
        return y == r.start!.year ? DateSpan(r.start!, r.end!) : null;
      case SeasonRuleType.coptic:
        // [y] is a Coptic year number here: the callers pass the Gregorian
        // year, so map it to the Coptic years that start in it.
        return null;
    }
  }

  /// Spans of a Coptic-rule season that can touch the Gregorian [year].
  List<DateSpan> _copticSpans(SeasonDefinition def, int year) {
    final r = def.rule;
    final out = <DateSpan>[];
    final baseY = CopticCalendar.copticYearOf(DateTime.utc(year, 6, 1));
    for (var cy = baseY - 1; cy <= baseY + 1; cy++) {
      final s = CopticCalendar.observedFixed(cy, r.startMonth, r.startDay, julianAnchored: r.julianAnchored);
      var e = CopticCalendar.observedFixed(cy, r.endMonth, r.endDay, julianAnchored: r.julianAnchored);
      if (e.isBefore(s)) {
        e = CopticCalendar.observedFixed(cy + 1, r.endMonth, r.endDay, julianAnchored: r.julianAnchored);
      }
      out.add(DateSpan(s, e));
    }
    return out;
  }

  /// Occurrences that can contain [date]. An admin override for a Gregorian
  /// year replaces the computed occurrence that starts in that year.
  List<DateSpan> occurrences(SeasonDefinition def, DateTime date) {
    final y = date.year;
    if (def.rule.type != SeasonRuleType.coptic) return spansAround(def, y);
    final out = <DateSpan>[];
    for (final s in _copticSpans(def, y)) {
      final replacement = def.yearOverrides[s.start.year];
      out.add(replacement ?? s);
    }
    return out;
  }

  DateSpan? _spanContaining(SeasonDefinition def, DateTime date) {
    for (final s in occurrences(def, date)) {
      if (s.contains(date)) return s;
    }
    return null;
  }

  SeasonDefinition? byId(String id) {
    for (final s in seasons) {
      if (s.id == id) return s;
    }
    return null;
  }

  SeasonDefinition get regular =>
      byId('regular') ??
      const SeasonDefinition(id: 'regular', nameAr: 'الأيام العادية', nameEn: 'Regular days', kind: SeasonKind.regular, priority: 0);

  /// All enabled occasions that apply on [date] by the Church calendar,
  /// best first (priority, then the shorter occasion, then id).
  List<(SeasonDefinition, DateSpan)> calendarMatches(DateTime date) {
    final d = dateOnly(date);
    final out = <(SeasonDefinition, DateSpan)>[];
    for (final s in seasons) {
      if (!s.enabled || s.rule.type == SeasonRuleType.none) continue;
      final span = _spanContaining(s, d);
      if (span != null) out.add((s, span));
    }
    out.sort((a, b) {
      final p = b.$1.priority.compareTo(a.$1.priority);
      if (p != 0) return p;
      final l = a.$2.lengthDays.compareTo(b.$2.lengthDays);
      return l != 0 ? l : a.$1.id.compareTo(b.$1.id);
    });
    return out;
  }

  /// Decides the active season. Order: manual override → admin schedule →
  /// Church calendar (if automatic theming is on) → regular days.
  ActiveSeason resolve(DateTime date) {
    final d = dateOnly(date);
    final ov = settings.override;
    if (ov != null && ov.activeOn(d)) {
      final s = byId(ov.seasonId);
      if (s != null) return ActiveSeason(season: s, source: SeasonSource.override, span: null);
    }
    final scheduled = settings.schedules.where((s) => s.span.contains(d)).toList()
      ..sort((a, b) => a.span.lengthDays.compareTo(b.span.lengthDays));
    for (final sc in scheduled) {
      final s = byId(sc.seasonId);
      if (s != null) return ActiveSeason(season: s, source: SeasonSource.schedule, span: sc.span);
    }
    if (settings.autoEnabled) {
      final m = calendarMatches(d);
      if (m.isNotEmpty) {
        return ActiveSeason(
          season: m.first.$1,
          source: SeasonSource.calendar,
          span: m.first.$2,
          alsoToday: [for (final x in m.skip(1)) x.$1],
        );
      }
    }
    return ActiveSeason(season: regular, source: SeasonSource.regular, span: null);
  }
}
