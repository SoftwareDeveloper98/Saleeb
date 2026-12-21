import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

String _s(Object? v, [String d = '']) => v is String ? v : d;
int? _i(Object? v) => v is num ? v.toInt() : null;
double _d(Object? v, double d) => v is num ? v.toDouble() : d;
bool _b(Object? v, bool d) => v is bool ? v : d;
DateTime? _utc(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;
List<String> _ls(Object? v) => [for (final e in (v as List? ?? const [])) '$e'];
T _enum<T extends Enum>(List<T> values, Object? v, T d) {
  for (final e in values) {
    if (e.name == v) return e;
  }
  return d;
}

/// The id prefix of the effective wheel a campaign plays on. Spins, limits
/// and history of a campaign are therefore separate from the normal wheel.
const hotWheelPrefix = 'hot:';
String hotWheelId(String campaignId) => '$hotWheelPrefix$campaignId';
bool isHotWheelId(String id) => id.startsWith(hotWheelPrefix);
String hotCampaignIdOf(String wheelId) => wheelId.substring(hotWheelPrefix.length);

/// What a manager decided (the stored status). The *effective* state users
/// see is a [HotPhase], computed from this, the schedule and the clock.
enum HotLifecycle { draft, published, paused, archived }

/// Effective state at an instant.
enum HotPhase { draft, scheduled, active, paused, ended, archived, disabled }

enum HotUnit { minutes, hours }

/// Any positive length. Never hard-coded to one hour.
class HotDuration {
  const HotDuration(this.value, this.unit);

  const HotDuration.minutes(int m) : this(m, HotUnit.minutes);
  const HotDuration.hours(int h) : this(h, HotUnit.hours);

  final int value;
  final HotUnit unit;

  static const maxDuration = Duration(days: 30);

  Duration get duration => unit == HotUnit.minutes ? Duration(minutes: value) : Duration(hours: value);

  bool get valid => value > 0 && duration <= maxDuration;

  Map<String, dynamic> toJson() => {'value': value, 'unit': unit.name};

  factory HotDuration.fromJson(Object? j) {
    if (j is! Map) return const HotDuration.hours(1);
    return HotDuration(_i(j['value']) ?? 0, _enum(HotUnit.values, j['unit'], HotUnit.minutes));
  }

  @override
  bool operator ==(Object other) => other is HotDuration && other.duration == duration;

  @override
  int get hashCode => duration.hashCode;
}

enum HotRecurrenceKind { none, daily, weekdays, dates }

/// Repeats the campaign window. Wall-clock times are in the schedule's zone.
class HotRecurrence {
  const HotRecurrence({
    this.kind = HotRecurrenceKind.none,
    this.weekdays = const [],
    this.dates = const [],
    this.times = const [],
    this.from,
    this.to,
    this.skipDates = const [],
    this.paused = false,
  });

  final HotRecurrenceKind kind;

  /// 1 = Monday … 7 = Sunday (`DateTime.weekday`).
  final List<int> weekdays;

  /// `yyyy-MM-dd` (kind == dates).
  final List<String> dates;

  /// `HH:mm` start times within each matching day (repeated time windows).
  final List<String> times;

  /// Inclusive `yyyy-MM-dd` bounds of the whole recurrence.
  final String? from;
  final String? to;
  final List<String> skipDates;

  /// "Pause the recurring schedule" without deleting it.
  final bool paused;

  bool get isRecurring => kind != HotRecurrenceKind.none;

  static ({int h, int m})? parseTime(String t) {
    final p = t.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
    return (h: h, m: m);
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'weekdays': weekdays,
    'dates': dates,
    'times': times,
    'from': from,
    'to': to,
    'skipDates': skipDates,
    'paused': paused,
  };

  factory HotRecurrence.fromJson(Object? j) {
    if (j is! Map) return const HotRecurrence();
    return HotRecurrence(
      kind: _enum(HotRecurrenceKind.values, j['kind'], HotRecurrenceKind.none),
      weekdays: [for (final e in (j['weekdays'] as List? ?? const [])) if (e is num && e >= 1 && e <= 7) e.toInt()],
      dates: _ls(j['dates']),
      times: _ls(j['times']),
      from: j['from'] as String?,
      to: j['to'] as String?,
      skipDates: _ls(j['skipDates']),
      paused: _b(j['paused'], false),
    );
  }

  HotRecurrence copyWith({
    HotRecurrenceKind? kind,
    List<int>? weekdays,
    List<String>? dates,
    List<String>? times,
    String? from,
    bool clearFrom = false,
    String? to,
    bool clearTo = false,
    List<String>? skipDates,
    bool? paused,
  }) => HotRecurrence(
    kind: kind ?? this.kind,
    weekdays: weekdays ?? this.weekdays,
    dates: dates ?? this.dates,
    times: times ?? this.times,
    from: clearFrom ? null : (from ?? this.from),
    to: clearTo ? null : (to ?? this.to),
    skipDates: skipDates ?? this.skipDates,
    paused: paused ?? this.paused,
  );
}

/// One concrete run of a campaign: `[start, end)` in UTC.
class HotWindow {
  const HotWindow(this.start, this.end);

  final DateTime start;
  final DateTime end;

  /// Half-open: a window that lasts one minute is active for exactly 60 s.
  bool contains(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  Duration get length => end.difference(start);

  bool overlaps(HotWindow o) => start.isBefore(o.end) && o.start.isBefore(end);

  @override
  bool operator ==(Object other) => other is HotWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'HotWindow(${start.toIso8601String()} → ${end.toIso8601String()})';
}

/// When the campaign runs.
///
/// * one-off: [startAt] + either [duration] (`useDuration`) or an explicit [endAt];
/// * recurring: [recurrence] times each day, each lasting [duration].
class HotSchedule {
  const HotSchedule({
    this.zoneId = 'Africa/Cairo',
    this.startAt,
    this.endAt,
    this.useDuration = true,
    this.duration = const HotDuration.hours(1),
    this.recurrence = const HotRecurrence(),
  });

  final String zoneId;

  /// UTC instants (stored as ISO-8601 with `Z`).
  final DateTime? startAt;
  final DateTime? endAt;
  final bool useDuration;
  final HotDuration duration;
  final HotRecurrence recurrence;

  /// The length of one run.
  Duration get runLength {
    if (recurrence.isRecurring || useDuration) return duration.duration;
    if (startAt != null && endAt != null) return endAt!.difference(startAt!);
    return duration.duration;
  }

  Map<String, dynamic> toJson() => {
    'zone': zoneId,
    'startAt': startAt?.toUtc().toIso8601String(),
    'endAt': endAt?.toUtc().toIso8601String(),
    'useDuration': useDuration,
    'duration': duration.toJson(),
    'recurrence': recurrence.toJson(),
  };

  factory HotSchedule.fromJson(Object? j) {
    if (j is! Map) return const HotSchedule();
    return HotSchedule(
      zoneId: _s(j['zone'], 'Africa/Cairo'),
      startAt: _utc(j['startAt']),
      endAt: _utc(j['endAt']),
      useDuration: _b(j['useDuration'], true),
      duration: HotDuration.fromJson(j['duration']),
      recurrence: HotRecurrence.fromJson(j['recurrence']),
    );
  }

  HotSchedule copyWith({
    String? zoneId,
    DateTime? startAt,
    bool clearStart = false,
    DateTime? endAt,
    bool clearEnd = false,
    bool? useDuration,
    HotDuration? duration,
    HotRecurrence? recurrence,
  }) => HotSchedule(
    zoneId: zoneId ?? this.zoneId,
    startAt: clearStart ? null : (startAt ?? this.startAt),
    endAt: clearEnd ? null : (endAt ?? this.endAt),
    useDuration: useDuration ?? this.useDuration,
    duration: duration ?? this.duration,
    recurrence: recurrence ?? this.recurrence,
  );
}

/// Who may see and join. Empty lists mean "everyone"; lists combine as a
/// union (a student matching any listed grade, family or user is included);
/// [excludeUserIds] always wins.
class HotAudience {
  const HotAudience({this.gradeIds = const [], this.familyIds = const [], this.userIds = const [], this.excludeUserIds = const []});

  final List<String> gradeIds;
  final List<String> familyIds;
  final List<String> userIds;
  final List<String> excludeUserIds;

  bool get everyone => gradeIds.isEmpty && familyIds.isEmpty && userIds.isEmpty;

  bool includes({required String userId, String? gradeId, String? familyId}) {
    if (excludeUserIds.contains(userId)) return false;
    if (everyone) return true;
    return userIds.contains(userId) || (gradeId != null && gradeIds.contains(gradeId)) || (familyId != null && familyIds.contains(familyId));
  }

  Map<String, dynamic> toJson() => {'gradeIds': gradeIds, 'familyIds': familyIds, 'userIds': userIds, 'excludeUserIds': excludeUserIds};

  factory HotAudience.fromJson(Object? j) {
    if (j is! Map) return const HotAudience();
    return HotAudience(gradeIds: _ls(j['gradeIds']), familyIds: _ls(j['familyIds']), userIds: _ls(j['userIds']), excludeUserIds: _ls(j['excludeUserIds']));
  }

  HotAudience copyWith({List<String>? gradeIds, List<String>? familyIds, List<String>? userIds, List<String>? excludeUserIds}) => HotAudience(
    gradeIds: gradeIds ?? this.gradeIds,
    familyIds: familyIds ?? this.familyIds,
    userIds: userIds ?? this.userIds,
    excludeUserIds: excludeUserIds ?? this.excludeUserIds,
  );
}

/// Participation rules of the campaign (independent from the normal wheel).
class HotEligibility {
  const HotEligibility({this.minPoints = 0, this.spinsPerRun = 1, this.extraSpins = 0, this.maxWinsPerUser, this.cooldownMinutes = 0});

  final int minPoints;

  /// Spins each student gets in every run (occurrence) of the campaign.
  final int spinsPerRun;

  /// Bonus spins added to [spinsPerRun].
  final int extraSpins;

  /// Winning spins allowed per student across the whole campaign.
  final int? maxWinsPerUser;

  /// Minutes between two spins of the same student.
  final int cooldownMinutes;

  int get spinsAllowed => spinsPerRun + extraSpins;

  Map<String, dynamic> toJson() => {
    'minPoints': minPoints,
    'spinsPerRun': spinsPerRun,
    'extraSpins': extraSpins,
    'maxWinsPerUser': maxWinsPerUser,
    'cooldownMinutes': cooldownMinutes,
  };

  factory HotEligibility.fromJson(Object? j) {
    if (j is! Map) return const HotEligibility();
    return HotEligibility(
      minPoints: _i(j['minPoints']) ?? 0,
      spinsPerRun: _i(j['spinsPerRun']) ?? 1,
      extraSpins: _i(j['extraSpins']) ?? 0,
      maxWinsPerUser: _i(j['maxWinsPerUser']),
      cooldownMinutes: _i(j['cooldownMinutes']) ?? 0,
    );
  }

  HotEligibility copyWith({int? minPoints, int? spinsPerRun, int? extraSpins, int? maxWinsPerUser, bool clearMaxWins = false, int? cooldownMinutes}) => HotEligibility(
    minPoints: minPoints ?? this.minPoints,
    spinsPerRun: spinsPerRun ?? this.spinsPerRun,
    extraSpins: extraSpins ?? this.extraSpins,
    maxWinsPerUser: clearMaxWins ? null : (maxWinsPerUser ?? this.maxWinsPerUser),
    cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
  );
}

/// Where the prizes come from. `normal` plays the base wheel's prizes (and
/// shares its stock); `campaign` plays its own list with its own stock.
class HotPrizeConfig {
  const HotPrizeConfig({this.source = 'normal', this.baseWheelId, this.prizes = const [], this.instructionsAr = '', this.instructionsEn = ''});

  final String source;
  final String? baseWheelId;
  final List<WheelPrize> prizes;
  final String instructionsAr;
  final String instructionsEn;

  bool get ownPrizes => source == 'campaign';

  Map<String, dynamic> toJson() => {
    'source': source,
    'baseWheelId': baseWheelId,
    'prizes': [for (final p in prizes) p.toJson()],
    'instructionsAr': instructionsAr,
    'instructionsEn': instructionsEn,
  };

  factory HotPrizeConfig.fromJson(Object? j) {
    if (j is! Map) return const HotPrizeConfig();
    return HotPrizeConfig(
      source: _s(j['source']) == 'campaign' ? 'campaign' : 'normal',
      baseWheelId: j['baseWheelId'] as String?,
      prizes: [for (final p in (j['prizes'] as List? ?? const [])) WheelPrize.fromJson(Map<String, dynamic>.from(p as Map))],
      instructionsAr: _s(j['instructionsAr']),
      instructionsEn: _s(j['instructionsEn']),
    );
  }

  HotPrizeConfig copyWith({String? source, String? baseWheelId, bool clearBase = false, List<WheelPrize>? prizes, String? instructionsAr, String? instructionsEn}) => HotPrizeConfig(
    source: source ?? this.source,
    baseWheelId: clearBase ? null : (baseWheelId ?? this.baseWheelId),
    prizes: prizes ?? this.prizes,
    instructionsAr: instructionsAr ?? this.instructionsAr,
    instructionsEn: instructionsEn ?? this.instructionsEn,
  );
}

enum HotPosition { bottomEnd, bottomStart, centerEnd, centerStart, topEnd, topStart }

enum HotAnimation { none, pulse, glow, bounce, rotate, all }

/// Look of the floating widget. Independent from schedule, audience, prizes.
class HotAppearance {
  const HotAppearance({
    this.size = 84,
    this.position = HotPosition.bottomEnd,
    this.offsetX = 12,
    this.offsetY = 16,
    this.backgroundColor,
    this.borderColor,
    this.glowColor,
    this.iconColor,
    this.image,
    this.badgeText = 'HOT',
    this.animation = HotAnimation.all,
    this.speed = 1.0,
    this.elevation = 8,
    this.showCountdown = true,
    this.seasonMode = 'auto',
    this.seasonId,
    this.endBehavior = 'hide',
    this.showTeaser = false,
  });

  /// Diameter in logical pixels (clamped 56…160).
  final double size;
  final HotPosition position;
  final double offsetX;
  final double offsetY;
  final int? backgroundColor;
  final int? borderColor;
  final int? glowColor;
  final int? iconColor;
  final String? image;
  final String badgeText;
  final HotAnimation animation;

  /// 0.5 (slow) … 3 (fast).
  final double speed;
  final double elevation;
  final bool showCountdown;

  /// `auto` follows the active seasonal theme; `override` uses [seasonId]'s.
  final String seasonMode;
  final String? seasonId;

  /// `hide` removes the widget when the campaign ends; `normal` keeps a plain
  /// (non-HOT) wheel shortcut.
  final String endBehavior;

  /// Show a "coming soon" teaser while the campaign is scheduled.
  final bool showTeaser;

  Map<String, dynamic> toJson() => {
    'size': size,
    'position': position.name,
    'offsetX': offsetX,
    'offsetY': offsetY,
    if (backgroundColor != null) 'backgroundColor': colorHex(backgroundColor!),
    if (borderColor != null) 'borderColor': colorHex(borderColor!),
    if (glowColor != null) 'glowColor': colorHex(glowColor!),
    if (iconColor != null) 'iconColor': colorHex(iconColor!),
    'image': image,
    'badgeText': badgeText,
    'animation': animation.name,
    'speed': speed,
    'elevation': elevation,
    'showCountdown': showCountdown,
    'seasonMode': seasonMode,
    'seasonId': seasonId,
    'endBehavior': endBehavior,
    'showTeaser': showTeaser,
  };

  factory HotAppearance.fromJson(Object? j) {
    if (j is! Map) return const HotAppearance();
    return HotAppearance(
      size: _d(j['size'], 84).clamp(56.0, 160.0),
      position: _enum(HotPosition.values, j['position'], HotPosition.bottomEnd),
      offsetX: _d(j['offsetX'], 12).clamp(0.0, 200.0),
      offsetY: _d(j['offsetY'], 16).clamp(0.0, 400.0),
      backgroundColor: parseColor(j['backgroundColor']),
      borderColor: parseColor(j['borderColor']),
      glowColor: parseColor(j['glowColor']),
      iconColor: parseColor(j['iconColor']),
      image: j['image'] as String?,
      badgeText: _s(j['badgeText'], 'HOT'),
      animation: _enum(HotAnimation.values, j['animation'], HotAnimation.all),
      speed: _d(j['speed'], 1).clamp(0.5, 3.0),
      elevation: _d(j['elevation'], 8).clamp(0.0, 24.0),
      showCountdown: _b(j['showCountdown'], true),
      seasonMode: _s(j['seasonMode']) == 'override' ? 'override' : 'auto',
      seasonId: j['seasonId'] as String?,
      endBehavior: _s(j['endBehavior']) == 'normal' ? 'normal' : 'hide',
      showTeaser: _b(j['showTeaser'], false),
    );
  }

  HotAppearance copyWith({
    double? size,
    HotPosition? position,
    double? offsetX,
    double? offsetY,
    int? backgroundColor,
    bool clearBackground = false,
    int? borderColor,
    bool clearBorder = false,
    int? glowColor,
    bool clearGlow = false,
    int? iconColor,
    bool clearIconColor = false,
    String? image,
    bool clearImage = false,
    String? badgeText,
    HotAnimation? animation,
    double? speed,
    double? elevation,
    bool? showCountdown,
    String? seasonMode,
    String? seasonId,
    bool clearSeason = false,
    String? endBehavior,
    bool? showTeaser,
  }) => HotAppearance(
    size: size ?? this.size,
    position: position ?? this.position,
    offsetX: offsetX ?? this.offsetX,
    offsetY: offsetY ?? this.offsetY,
    backgroundColor: clearBackground ? null : (backgroundColor ?? this.backgroundColor),
    borderColor: clearBorder ? null : (borderColor ?? this.borderColor),
    glowColor: clearGlow ? null : (glowColor ?? this.glowColor),
    iconColor: clearIconColor ? null : (iconColor ?? this.iconColor),
    image: clearImage ? null : (image ?? this.image),
    badgeText: badgeText ?? this.badgeText,
    animation: animation ?? this.animation,
    speed: speed ?? this.speed,
    elevation: elevation ?? this.elevation,
    showCountdown: showCountdown ?? this.showCountdown,
    seasonMode: seasonMode ?? this.seasonMode,
    seasonId: clearSeason ? null : (seasonId ?? this.seasonId),
    endBehavior: endBehavior ?? this.endBehavior,
    showTeaser: showTeaser ?? this.showTeaser,
  );
}

enum HotNotifyEvent { beforeStart, start, beforeEnd, end }

class HotNotification {
  const HotNotification({
    required this.id,
    this.event = HotNotifyEvent.start,
    this.offsetMinutes = 0,
    this.titleAr = '',
    this.titleEn = '',
    this.bodyAr = '',
    this.bodyEn = '',
    this.image,
    this.enabled = true,
  });

  final String id;
  final HotNotifyEvent event;

  /// Minutes before the event (for `beforeStart` / `beforeEnd`).
  final int offsetMinutes;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String? image;
  final bool enabled;

  /// When to send for a run `[start, end)`.
  DateTime dueFor(HotWindow w) => switch (event) {
    HotNotifyEvent.beforeStart => w.start.subtract(Duration(minutes: offsetMinutes)),
    HotNotifyEvent.start => w.start,
    HotNotifyEvent.beforeEnd => w.end.subtract(Duration(minutes: offsetMinutes)),
    HotNotifyEvent.end => w.end,
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'event': event.name,
    'offsetMinutes': offsetMinutes,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'bodyAr': bodyAr,
    'bodyEn': bodyEn,
    'image': image,
    'enabled': enabled,
  };

  factory HotNotification.fromJson(Map<String, dynamic> j) => HotNotification(
    id: _s(j['id']),
    event: _enum(HotNotifyEvent.values, j['event'], HotNotifyEvent.start),
    offsetMinutes: _i(j['offsetMinutes']) ?? 0,
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    bodyAr: _s(j['bodyAr']),
    bodyEn: _s(j['bodyEn']),
    image: j['image'] as String?,
    enabled: _b(j['enabled'], true),
  );

  HotNotification copyWith({HotNotifyEvent? event, int? offsetMinutes, String? titleAr, String? titleEn, String? bodyAr, String? bodyEn, String? image, bool? enabled}) => HotNotification(
    id: id,
    event: event ?? this.event,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    bodyAr: bodyAr ?? this.bodyAr,
    bodyEn: bodyEn ?? this.bodyEn,
    image: image ?? this.image,
    enabled: enabled ?? this.enabled,
  );
}

class HotCampaign {
  const HotCampaign({
    required this.id,
    this.familyId = '',
    this.extraSpinCost,
    this.nameAr = '',
    this.nameEn = '',
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.titleAr = '',
    this.titleEn = '',
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.ctaAr = '',
    this.ctaEn = '',
    this.image,
    this.lifecycle = HotLifecycle.draft,
    this.enabled = true,
    this.priority = 0,
    this.schedule = const HotSchedule(),
    this.audience = const HotAudience(),
    this.eligibility = const HotEligibility(),
    this.prizes = const HotPrizeConfig(),
    this.appearance = const HotAppearance(),
    this.notifications = const [],
    this.demo = false,
  });

  final String id;

  /// The ONE family this campaign belongs to (never shared).
  final String familyId;

  /// Points per extra spin for THIS campaign (`null` = the family's default).
  final int? extraSpinCost;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String ctaAr;
  final String ctaEn;
  final String? image;
  final HotLifecycle lifecycle;
  final bool enabled;

  /// Higher wins when several campaigns are active at once.
  final int priority;
  final HotSchedule schedule;
  final HotAudience audience;
  final HotEligibility eligibility;
  final HotPrizeConfig prizes;
  final HotAppearance appearance;
  final List<HotNotification> notifications;
  final bool demo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'extraSpinCost': extraSpinCost,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'subtitleAr': subtitleAr,
    'subtitleEn': subtitleEn,
    'ctaAr': ctaAr,
    'ctaEn': ctaEn,
    'image': image,
    'lifecycle': lifecycle.name,
    'enabled': enabled,
    'priority': priority,
    'schedule': schedule.toJson(),
    'audience': audience.toJson(),
    'eligibility': eligibility.toJson(),
    'prizes': prizes.toJson(),
    'appearance': appearance.toJson(),
    'notifications': [for (final n in notifications) n.toJson()],
  };

  factory HotCampaign.fromJson(Map<String, dynamic> j) => HotCampaign(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    extraSpinCost: _i(j['extraSpinCost']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    descriptionAr: _s(j['descriptionAr']),
    descriptionEn: _s(j['descriptionEn']),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    subtitleAr: _s(j['subtitleAr']),
    subtitleEn: _s(j['subtitleEn']),
    ctaAr: _s(j['ctaAr']),
    ctaEn: _s(j['ctaEn']),
    image: j['image'] as String?,
    lifecycle: _enum(HotLifecycle.values, j['lifecycle'], HotLifecycle.draft),
    enabled: _b(j['enabled'], true),
    priority: _i(j['priority']) ?? 0,
    schedule: HotSchedule.fromJson(j['schedule']),
    audience: HotAudience.fromJson(j['audience']),
    eligibility: HotEligibility.fromJson(j['eligibility']),
    prizes: HotPrizeConfig.fromJson(j['prizes']),
    appearance: HotAppearance.fromJson(j['appearance']),
    notifications: [for (final n in (j['notifications'] as List? ?? const [])) HotNotification.fromJson(Map<String, dynamic>.from(n as Map))],
    demo: _b(j['demo'], false),
  );

  HotCampaign copyWith({
    String? familyId,
    int? extraSpinCost,
    bool clearExtraCost = false,
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    String? titleAr,
    String? titleEn,
    String? subtitleAr,
    String? subtitleEn,
    String? ctaAr,
    String? ctaEn,
    String? image,
    bool clearImage = false,
    HotLifecycle? lifecycle,
    bool? enabled,
    int? priority,
    HotSchedule? schedule,
    HotAudience? audience,
    HotEligibility? eligibility,
    HotPrizeConfig? prizes,
    HotAppearance? appearance,
    List<HotNotification>? notifications,
  }) => HotCampaign(
    id: id,
    familyId: familyId ?? this.familyId,
    extraSpinCost: clearExtraCost ? null : (extraSpinCost ?? this.extraSpinCost),
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descriptionAr: descriptionAr ?? this.descriptionAr,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    subtitleAr: subtitleAr ?? this.subtitleAr,
    subtitleEn: subtitleEn ?? this.subtitleEn,
    ctaAr: ctaAr ?? this.ctaAr,
    ctaEn: ctaEn ?? this.ctaEn,
    image: clearImage ? null : (image ?? this.image),
    lifecycle: lifecycle ?? this.lifecycle,
    enabled: enabled ?? this.enabled,
    priority: priority ?? this.priority,
    schedule: schedule ?? this.schedule,
    audience: audience ?? this.audience,
    eligibility: eligibility ?? this.eligibility,
    prizes: prizes ?? this.prizes,
    appearance: appearance ?? this.appearance,
    notifications: notifications ?? this.notifications,
    demo: demo,
  );
}

/// What a user-facing screen needs about one campaign right now. This is the
/// shape a backend returns (`serverTime` included): the app derives its
/// countdown from [window] and the trusted clock, never from a local timer.
class HotCampaignView {
  const HotCampaignView({required this.campaign, required this.phase, required this.window, required this.serverTime});

  final HotCampaign campaign;
  final HotPhase phase;

  /// The current run when active; the next run when scheduled; else null.
  final HotWindow? window;
  final DateTime serverTime;

  bool get isActive => phase == HotPhase.active;

  /// Is the run still going at [now]? (UI uses this to hide the widget at the
  /// exact end, without waiting for a refresh.)
  bool activeAt(DateTime now) => isActive && window != null && window!.contains(now);

  Map<String, dynamic> toJson() => {
    'campaign': campaign.toJson(),
    'phase': phase.name,
    'window': window == null ? null : {'start': window!.start.toIso8601String(), 'end': window!.end.toIso8601String()},
    'serverTime': serverTime.toIso8601String(),
  };

  factory HotCampaignView.fromJson(Map<String, dynamic> j) {
    final w = j['window'];
    final start = w is Map ? _utc(w['start']) : null;
    final end = w is Map ? _utc(w['end']) : null;
    return HotCampaignView(
      campaign: HotCampaign.fromJson(Map<String, dynamic>.from(j['campaign'] as Map)),
      phase: _enum(HotPhase.values, j['phase'], HotPhase.ended),
      window: start != null && end != null ? HotWindow(start, end) : null,
      serverTime: _utc(j['serverTime']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

/// Counters for one campaign. In the mock phase the interaction counters are
/// recorded on the device and the spin figures come from the recorded spins;
/// the UI labels them as mock data.
class HotAnalytics {
  const HotAnalytics({this.impressions = 0, this.clicks = 0, this.visits = 0, this.uniqueViewers = 0, this.spins = 0, this.wins = 0, this.uniqueSpinners = 0, this.byPrize = const {}});

  final int impressions;
  final int clicks;
  final int visits;
  final int uniqueViewers;
  final int spins;
  final int wins;
  final int uniqueSpinners;
  final Map<String, int> byPrize;

  double get participationRate => uniqueViewers == 0 ? 0 : (uniqueSpinners / uniqueViewers).clamp(0.0, 1.0);

  double get clickRate => impressions == 0 ? 0 : (clicks / impressions).clamp(0.0, 1.0);

  Map<String, dynamic> toJson() => {
    'impressions': impressions,
    'clicks': clicks,
    'visits': visits,
    'uniqueViewers': uniqueViewers,
    'spins': spins,
    'wins': wins,
    'uniqueSpinners': uniqueSpinners,
    'byPrize': byPrize,
  };

  factory HotAnalytics.fromJson(Map<String, dynamic> j) => HotAnalytics(
    impressions: _i(j['impressions']) ?? 0,
    clicks: _i(j['clicks']) ?? 0,
    visits: _i(j['visits']) ?? 0,
    uniqueViewers: _i(j['uniqueViewers']) ?? 0,
    spins: _i(j['spins']) ?? 0,
    wins: _i(j['wins']) ?? 0,
    uniqueSpinners: _i(j['uniqueSpinners']) ?? 0,
    byPrize: {for (final e in (j['byPrize'] as Map? ?? const {}).entries) '${e.key}': (e.value as num).toInt()},
  );
}

/// Everything the Home Screen widget needs, in one answer.
class HotFloating {
  const HotFloating({this.active, this.teaser, this.lingering, this.nextChange});

  /// The campaign to show as HOT right now.
  final HotCampaignView? active;

  /// A scheduled campaign shown as a "coming soon" teaser.
  final HotCampaignView? teaser;

  /// A campaign that just ended and asked to fall back to the normal wheel
  /// shortcut (appearance `endBehavior: normal`).
  final HotCampaignView? lingering;

  /// The next instant anything above can change (start, end, linger expiry).
  final DateTime? nextChange;

  bool get isEmpty => active == null && teaser == null && lingering == null;
}
