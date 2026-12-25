import 'package:saleeb_app/features/seasons/domain/coptic_calendar.dart';

/// How a season finds its dates every year.
enum SeasonRuleType {
  /// Offsets in days from Orthodox Easter Sunday (movable feasts and fasts).
  easter,

  /// Starts at an Easter offset and ends on a fixed Coptic date (the
  /// Apostles' Fast: day after Pentecost until 4 Abib).
  easterToCoptic,

  /// A Coptic month/day range (fixed feasts and fasts).
  coptic,

  /// A civil (Gregorian) month/day range repeated every year.
  gregorian,

  /// One explicit date range (custom, one-off occasions).
  range,

  /// Never matches by date (the default season).
  none,
}

DateTime? _parseDate(Object? v) {
  if (v is! String || v.isEmpty) return null;
  final d = DateTime.tryParse(v);
  return d == null ? null : DateTime.utc(d.year, d.month, d.day);
}

String _fmt(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String fmtDate(DateTime d) => _fmt(d);

DateTime? parseDate(Object? v) => _parseDate(v);

class DateSpan {
  const DateSpan(this.start, this.end);

  final DateTime start;
  final DateTime end; // inclusive

  bool contains(DateTime d) {
    final x = dateOnly(d);
    return !x.isBefore(start) && !x.isAfter(end);
  }

  int get lengthDays => end.difference(start).inDays + 1;
}

class SeasonRule {
  const SeasonRule({
    this.type = SeasonRuleType.none,
    this.startOffset = 0,
    this.endOffset = 0,
    this.startMonth = 1,
    this.startDay = 1,
    this.endMonth = 1,
    this.endDay = 1,
    this.julianAnchored = true,
    this.start,
    this.end,
  });

  final SeasonRuleType type;
  final int startOffset;
  final int endOffset;
  final int startMonth;
  final int startDay;
  final int endMonth;
  final int endDay;

  /// Coptic rules only: keep the Julian-fixed Gregorian date (see
  /// [CopticCalendar.observedFixed]).
  final bool julianAnchored;
  final DateTime? start;
  final DateTime? end;

  factory SeasonRule.fromJson(Map<String, dynamic> j) => SeasonRule(
    type: SeasonRuleType.values.firstWhere((t) => t.name == j['type'], orElse: () => SeasonRuleType.none),
    startOffset: (j['startOffset'] as num?)?.toInt() ?? 0,
    endOffset: (j['endOffset'] as num?)?.toInt() ?? 0,
    startMonth: (j['startMonth'] as num?)?.toInt() ?? 1,
    startDay: (j['startDay'] as num?)?.toInt() ?? 1,
    endMonth: (j['endMonth'] as num?)?.toInt() ?? 1,
    endDay: (j['endDay'] as num?)?.toInt() ?? 1,
    julianAnchored: j['julianAnchored'] as bool? ?? true,
    start: _parseDate(j['start']),
    end: _parseDate(j['end']),
  );

  Map<String, dynamic> toJson() => {
    'type': type.name,
    if (type == SeasonRuleType.easter || type == SeasonRuleType.easterToCoptic) 'startOffset': startOffset,
    if (type == SeasonRuleType.easter) 'endOffset': endOffset,
    if (type == SeasonRuleType.coptic || type == SeasonRuleType.gregorian) ...{'startMonth': startMonth, 'startDay': startDay},
    if (type == SeasonRuleType.coptic || type == SeasonRuleType.gregorian || type == SeasonRuleType.easterToCoptic) ...{
      'endMonth': endMonth,
      'endDay': endDay,
    },
    if (type == SeasonRuleType.coptic || type == SeasonRuleType.easterToCoptic) 'julianAnchored': julianAnchored,
    if (type == SeasonRuleType.range) ...{'start': _fmt(start!), 'end': _fmt(end!)},
  };

  SeasonRule copyWith({
    SeasonRuleType? type,
    int? startOffset,
    int? endOffset,
    int? startMonth,
    int? startDay,
    int? endMonth,
    int? endDay,
    bool? julianAnchored,
    DateTime? start,
    DateTime? end,
  }) => SeasonRule(
    type: type ?? this.type,
    startOffset: startOffset ?? this.startOffset,
    endOffset: endOffset ?? this.endOffset,
    startMonth: startMonth ?? this.startMonth,
    startDay: startDay ?? this.startDay,
    endMonth: endMonth ?? this.endMonth,
    endDay: endDay ?? this.endDay,
    julianAnchored: julianAnchored ?? this.julianAnchored,
    start: start ?? this.start,
    end: end ?? this.end,
  );
}

enum SeasonKind { fast, feast, season, custom, occasion, regular }

/// An occasion of the liturgical year: *when* it is, how important it is, and
/// which theme and content it uses. Looks (themes) and words (content) are
/// separate records so each can be edited on its own.
class SeasonDefinition {
  const SeasonDefinition({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.kind = SeasonKind.season,
    this.priority = 10,
    this.enabled = true,
    this.rule = const SeasonRule(),
    this.themeId = 'default',
    this.yearOverrides = const {},
    this.builtIn = true,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final SeasonKind kind;

  /// Higher wins when occasions overlap.
  final int priority;
  final bool enabled;
  final SeasonRule rule;
  final String themeId;

  /// Admin corrections for one year: `year -> span` (replaces the computed
  /// dates of that year), for the rare case the Church announces otherwise.
  final Map<int, DateSpan> yearOverrides;

  /// Shipped with the app (can be edited/disabled, not deleted).
  final bool builtIn;

  factory SeasonDefinition.fromJson(Map<String, dynamic> j) {
    final ov = <int, DateSpan>{};
    (j['yearOverrides'] as Map?)?.forEach((k, v) {
      final s = _parseDate((v as Map)['start']);
      final e = _parseDate(v['end']);
      final y = int.tryParse('$k');
      if (s != null && e != null && y != null && !e.isBefore(s)) ov[y] = DateSpan(s, e);
    });
    return SeasonDefinition(
      id: j['id'] as String,
      nameAr: j['nameAr'] as String? ?? j['id'] as String,
      nameEn: j['nameEn'] as String? ?? j['id'] as String,
      descriptionAr: j['descriptionAr'] as String? ?? '',
      descriptionEn: j['descriptionEn'] as String? ?? '',
      kind: SeasonKind.values.firstWhere((k) => k.name == j['kind'], orElse: () => SeasonKind.season),
      priority: (j['priority'] as num?)?.toInt() ?? 10,
      enabled: j['enabled'] as bool? ?? true,
      rule: SeasonRule.fromJson(Map<String, dynamic>.from(j['rule'] as Map? ?? const {})),
      themeId: j['themeId'] as String? ?? 'default',
      yearOverrides: ov,
      builtIn: j['builtIn'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'kind': kind.name,
    'priority': priority,
    'enabled': enabled,
    'rule': rule.toJson(),
    'themeId': themeId,
    if (yearOverrides.isNotEmpty)
      'yearOverrides': {
        for (final e in yearOverrides.entries) '${e.key}': {'start': _fmt(e.value.start), 'end': _fmt(e.value.end)},
      },
    'builtIn': builtIn,
  };

  SeasonDefinition copyWith({
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    SeasonKind? kind,
    int? priority,
    bool? enabled,
    SeasonRule? rule,
    String? themeId,
    Map<int, DateSpan>? yearOverrides,
  }) => SeasonDefinition(
    id: id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descriptionAr: descriptionAr ?? this.descriptionAr,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    kind: kind ?? this.kind,
    priority: priority ?? this.priority,
    enabled: enabled ?? this.enabled,
    rule: rule ?? this.rule,
    themeId: themeId ?? this.themeId,
    yearOverrides: yearOverrides ?? this.yearOverrides,
    builtIn: builtIn,
  );
}

/// A one-off admin schedule: use [seasonId] between [start] and [end].
class SeasonSchedule {
  const SeasonSchedule({required this.id, required this.seasonId, required this.start, required this.end});

  final String id;
  final String seasonId;
  final DateTime start;
  final DateTime end;

  DateSpan get span => DateSpan(start, end);

  factory SeasonSchedule.fromJson(Map<String, dynamic> j) => SeasonSchedule(
    id: j['id'] as String,
    seasonId: j['seasonId'] as String,
    start: _parseDate(j['start'])!,
    end: _parseDate(j['end'])!,
  );

  Map<String, dynamic> toJson() => {'id': id, 'seasonId': seasonId, 'start': _fmt(start), 'end': _fmt(end)};
}

/// Manual override: wins over everything until removed or [until] passes.
class SeasonOverride {
  const SeasonOverride({required this.seasonId, this.until});

  final String seasonId;

  /// Last day (inclusive) the override applies; null = until removed.
  final DateTime? until;

  bool activeOn(DateTime d) => until == null || !dateOnly(d).isAfter(until!);

  factory SeasonOverride.fromJson(Map<String, dynamic> j) =>
      SeasonOverride(seasonId: j['seasonId'] as String, until: _parseDate(j['until']));

  Map<String, dynamic> toJson() => {'seasonId': seasonId, if (until != null) 'until': _fmt(until!)};
}

/// Everything the admin controls that is not a theme or a season definition.
class SeasonSettings {
  const SeasonSettings({
    this.autoEnabled = true,
    this.override,
    this.schedules = const [],
    this.easterOverrides = const {},
    this.effectsEnabled = true,
  });

  /// Automatic seasonal theming on/off (off = regular look unless overridden).
  final bool autoEnabled;
  final SeasonOverride? override;
  final List<SeasonSchedule> schedules;

  /// Admin correction of Easter for a year (everything movable follows).
  final Map<int, DateTime> easterOverrides;
  final bool effectsEnabled;

  factory SeasonSettings.fromJson(Map<String, dynamic> j) => SeasonSettings(
    autoEnabled: j['autoEnabled'] as bool? ?? true,
    override: j['override'] is Map ? SeasonOverride.fromJson(Map<String, dynamic>.from(j['override'] as Map)) : null,
    schedules: [
      for (final s in (j['schedules'] as List? ?? const [])) SeasonSchedule.fromJson(Map<String, dynamic>.from(s as Map)),
    ],
    easterOverrides: {
      for (final e in (j['easterOverrides'] as Map? ?? const {}).entries)
        if (int.tryParse('${e.key}') != null && _parseDate(e.value) != null) int.parse('${e.key}'): _parseDate(e.value)!,
    },
    effectsEnabled: j['effectsEnabled'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'autoEnabled': autoEnabled,
    if (override != null) 'override': override!.toJson(),
    'schedules': [for (final s in schedules) s.toJson()],
    'easterOverrides': {for (final e in easterOverrides.entries) '${e.key}': _fmt(e.value)},
    'effectsEnabled': effectsEnabled,
  };

  SeasonSettings copyWith({
    bool? autoEnabled,
    SeasonOverride? override,
    bool clearOverride = false,
    List<SeasonSchedule>? schedules,
    Map<int, DateTime>? easterOverrides,
    bool? effectsEnabled,
  }) => SeasonSettings(
    autoEnabled: autoEnabled ?? this.autoEnabled,
    override: clearOverride ? null : (override ?? this.override),
    schedules: schedules ?? this.schedules,
    easterOverrides: easterOverrides ?? this.easterOverrides,
    effectsEnabled: effectsEnabled ?? this.effectsEnabled,
  );
}
