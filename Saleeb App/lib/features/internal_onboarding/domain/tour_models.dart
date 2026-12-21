import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// The `kind` id of this system in configs, analytics and the API. The
/// first-install onboarding uses `first_installation`; the two never share
/// models, storage keys, repositories or completion tracking.
const internalOnboardingKind = 'internal_in_app';

enum TourTrigger {
  /// On the home page after a successful login.
  afterLogin,

  /// The first time the user opens [TourCampaign.featureRoute].
  featureOpen,

  /// Announces a feature that just became available (home page, badge "new").
  newFeature;

  static TourTrigger parse(Object? v) => TourTrigger.values.firstWhere((e) => e.name == '$v', orElse: () => TourTrigger.afterLogin);
}

enum TourFrequency {
  /// Once per user per campaign (until the admin raises the revision).
  once,

  /// Again after [TourCampaign.intervalDays].
  interval,

  /// On every login (only when the admin explicitly chooses it).
  everyLogin;

  static TourFrequency parse(Object? v) => TourFrequency.values.firstWhere((e) => e.name == '$v', orElse: () => TourFrequency.once);
}

class TourSlide {
  const TourSlide({
    required this.id,
    this.titleAr = '',
    this.titleEn = '',
    this.bodyAr = '',
    this.bodyEn = '',
    this.image,
    this.icon,
    this.animation = 'fade',
    this.actionRoute,
    this.actionLabelAr = '',
    this.actionLabelEn = '',
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String? image;
  final String? icon;

  /// `fade`, `slide`, `scale` or `none`.
  final String animation;

  /// Internal route opened by the slide's button (`/shared/events`...).
  final String? actionRoute;
  final String actionLabelAr;
  final String actionLabelEn;

  String title(bool ar) => (ar ? titleAr : titleEn).trim().isNotEmpty ? (ar ? titleAr : titleEn) : (ar ? titleEn : titleAr);
  String body(bool ar) => (ar ? bodyAr : bodyEn).trim().isNotEmpty ? (ar ? bodyAr : bodyEn) : (ar ? bodyEn : bodyAr);
  String actionLabel(bool ar) => (ar ? actionLabelAr : actionLabelEn).trim().isNotEmpty ? (ar ? actionLabelAr : actionLabelEn) : (ar ? actionLabelEn : actionLabelAr);

  TourSlide copyWith({
    String? titleAr,
    String? titleEn,
    String? bodyAr,
    String? bodyEn,
    Object? image = _keep,
    Object? icon = _keep,
    String? animation,
    Object? actionRoute = _keep,
    String? actionLabelAr,
    String? actionLabelEn,
  }) => TourSlide(
    id: id,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    bodyAr: bodyAr ?? this.bodyAr,
    bodyEn: bodyEn ?? this.bodyEn,
    image: identical(image, _keep) ? this.image : image as String?,
    icon: identical(icon, _keep) ? this.icon : icon as String?,
    animation: animation ?? this.animation,
    actionRoute: identical(actionRoute, _keep) ? this.actionRoute : actionRoute as String?,
    actionLabelAr: actionLabelAr ?? this.actionLabelAr,
    actionLabelEn: actionLabelEn ?? this.actionLabelEn,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'bodyAr': bodyAr,
    'bodyEn': bodyEn,
    'image': image,
    'icon': icon,
    'animation': animation,
    'actionRoute': actionRoute,
    'actionLabelAr': actionLabelAr,
    'actionLabelEn': actionLabelEn,
  };

  static TourSlide? fromJson(Object? j) {
    if (j is! Map || '${j['id']}'.isEmpty || j['id'] == null) return null;
    String s(String k) => (j[k] as String?) ?? '';
    String? n(String k) {
      final v = j[k] as String?;
      return v == null || v.isEmpty ? null : v;
    }

    return TourSlide(
      id: '${j['id']}',
      titleAr: s('titleAr'),
      titleEn: s('titleEn'),
      bodyAr: s('bodyAr'),
      bodyEn: s('bodyEn'),
      image: n('image'),
      icon: n('icon'),
      animation: const ['fade', 'slide', 'scale', 'none'].contains(j['animation']) ? j['animation'] as String : 'fade',
      actionRoute: n('actionRoute'),
      actionLabelAr: s('actionLabelAr'),
      actionLabelEn: s('actionLabelEn'),
    );
  }
}

const Object _keep = Object();

/// Season-specific slides of one campaign. When enabled for the active
/// season they *replace* the campaign's default slides.
class SeasonalSlides {
  const SeasonalSlides({this.enabled = true, this.slides = const []});

  final bool enabled;
  final List<TourSlide> slides;

  Map<String, Object?> toJson() => {'enabled': enabled, 'slides': [for (final s in slides) s.toJson()]};

  static SeasonalSlides fromJson(Object? j) {
    if (j is! Map) return const SeasonalSlides();
    return SeasonalSlides(enabled: (j['enabled'] as bool?) ?? true, slides: [for (final s in (j['slides'] as List? ?? const [])) ?TourSlide.fromJson(s)]);
  }
}

class TourCampaign {
  const TourCampaign({
    required this.id,
    this.nameAr = '',
    this.nameEn = '',
    this.enabled = true,
    this.priority = 0,
    this.trigger = TourTrigger.afterLogin,
    this.featureRoute,
    this.frequency = TourFrequency.once,
    this.intervalDays = 7,
    this.startsAt,
    this.endsAt,
    this.roles = const [],
    this.groupIds = const [],
    this.userIds = const [],
    this.canSkip = true,
    this.canReplay = true,
    this.revision = 1,
    this.slides = const [],
    this.seasonal = const {},
  });

  final String id;

  /// Internal name shown to admins (and to users in "replay").
  final String nameAr;
  final String nameEn;
  final bool enabled;

  /// Higher wins when several campaigns are eligible at once.
  final int priority;
  final TourTrigger trigger;
  final String? featureRoute;
  final TourFrequency frequency;
  final int intervalDays;
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// Audience (inside the family that owns the campaign): roles OR groups OR
  /// users. All three empty = every member of the family.
  final List<String> roles;
  final List<String> groupIds;
  final List<String> userIds;
  final bool canSkip;
  final bool canReplay;

  /// Raise it to show the campaign again to people who already saw it.
  final int revision;
  final List<TourSlide> slides;
  final Map<String, SeasonalSlides> seasonal;

  String name(bool ar) => (ar ? nameAr : nameEn).trim().isNotEmpty ? (ar ? nameAr : nameEn) : (ar ? nameEn : nameAr);

  bool get targetsEveryone => roles.isEmpty && groupIds.isEmpty && userIds.isEmpty;

  bool isActiveAt(DateTime now) => enabled && (startsAt == null || !now.isBefore(startsAt!)) && (endsAt == null || !now.isAfter(endsAt!));

  /// Does the audience include [u]?
  /// [groups] are the user's own org groups (class / group ids).
  bool targets(AppUser u, {Set<String> groups = const {}}) => targetsEveryone || roles.contains(u.role.id) || groupIds.any(groups.contains) || userIds.contains(u.id);

  /// The slides to show: the active season's, if configured and enabled,
  /// otherwise the defaults.
  List<TourSlide> slidesFor(String? seasonId, {bool seasonalOn = true}) {
    final s = seasonalOn && seasonId != null ? seasonal[seasonId] : null;
    if (s != null && s.enabled && s.slides.isNotEmpty) return s.slides;
    return slides;
  }

  TourCampaign copyWith({
    String? nameAr,
    String? nameEn,
    bool? enabled,
    int? priority,
    TourTrigger? trigger,
    Object? featureRoute = _keep,
    TourFrequency? frequency,
    int? intervalDays,
    Object? startsAt = _keep,
    Object? endsAt = _keep,
    List<String>? roles,
    List<String>? groupIds,
    List<String>? userIds,
    bool? canSkip,
    bool? canReplay,
    int? revision,
    List<TourSlide>? slides,
    Map<String, SeasonalSlides>? seasonal,
  }) => TourCampaign(
    id: id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    enabled: enabled ?? this.enabled,
    priority: priority ?? this.priority,
    trigger: trigger ?? this.trigger,
    featureRoute: identical(featureRoute, _keep) ? this.featureRoute : featureRoute as String?,
    frequency: frequency ?? this.frequency,
    intervalDays: intervalDays ?? this.intervalDays,
    startsAt: identical(startsAt, _keep) ? this.startsAt : startsAt as DateTime?,
    endsAt: identical(endsAt, _keep) ? this.endsAt : endsAt as DateTime?,
    roles: roles ?? this.roles,
    groupIds: groupIds ?? this.groupIds,
    userIds: userIds ?? this.userIds,
    canSkip: canSkip ?? this.canSkip,
    canReplay: canReplay ?? this.canReplay,
    revision: revision ?? this.revision,
    slides: slides ?? this.slides,
    seasonal: seasonal ?? this.seasonal,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'enabled': enabled,
    'priority': priority,
    'trigger': trigger.name,
    'featureRoute': featureRoute,
    'frequency': frequency.name,
    'intervalDays': intervalDays,
    'startsAt': startsAt?.toUtc().toIso8601String(),
    'endsAt': endsAt?.toUtc().toIso8601String(),
    'roles': roles,
    'groupIds': groupIds,
    'userIds': userIds,
    'canSkip': canSkip,
    'canReplay': canReplay,
    'revision': revision,
    'slides': [for (final s in slides) s.toJson()],
    'seasonal': {for (final e in seasonal.entries) e.key: e.value.toJson()},
  };

  static TourCampaign? fromJson(Object? j) {
    if (j is! Map || j['id'] == null || '${j['id']}'.isEmpty) return null;
    List<String> strs(String k) => [for (final x in (j[k] as List? ?? const [])) '$x'];
    String? route(String k) {
      final v = j[k] as String?;
      return v == null || v.isEmpty ? null : v;
    }

    final seasonal = <String, SeasonalSlides>{};
    final raw = j['seasonal'];
    if (raw is Map) raw.forEach((k, v) => seasonal['$k'] = SeasonalSlides.fromJson(v));
    return TourCampaign(
      id: '${j['id']}',
      nameAr: (j['nameAr'] as String?) ?? '',
      nameEn: (j['nameEn'] as String?) ?? '',
      enabled: (j['enabled'] as bool?) ?? true,
      priority: (j['priority'] as num?)?.toInt() ?? 0,
      trigger: TourTrigger.parse(j['trigger']),
      featureRoute: route('featureRoute'),
      frequency: TourFrequency.parse(j['frequency']),
      intervalDays: ((j['intervalDays'] as num?)?.toInt() ?? 7).clamp(1, 365),
      startsAt: DateTime.tryParse('${j['startsAt']}'),
      endsAt: DateTime.tryParse('${j['endsAt']}'),
      roles: strs('roles'),
      groupIds: strs('groupIds'),
      userIds: strs('userIds'),
      canSkip: (j['canSkip'] as bool?) ?? true,
      canReplay: (j['canReplay'] as bool?) ?? true,
      revision: ((j['revision'] as num?)?.toInt() ?? 1).clamp(1, 1 << 30),
      slides: [for (final s in (j['slides'] as List? ?? const [])) ?TourSlide.fromJson(s)],
      seasonal: seasonal,
    );
  }
}

class TourConfig {
  const TourConfig({this.campaigns = const [], this.seasonalEnabled = true, this.forcedSeasonId});

  final List<TourCampaign> campaigns;

  /// Master switch for seasonal slides of every campaign.
  final bool seasonalEnabled;

  /// Admin override of the automatic season (`null` = follow the calendar).
  final String? forcedSeasonId;

  static const empty = TourConfig();

  TourCampaign? byId(String id) {
    for (final c in campaigns) {
      if (c.id == id) return c;
    }
    return null;
  }

  TourConfig withCampaign(TourCampaign c) {
    final i = campaigns.indexWhere((e) => e.id == c.id);
    final l = [...campaigns];
    i < 0 ? l.add(c) : l[i] = c;
    return TourConfig(campaigns: l, seasonalEnabled: seasonalEnabled, forcedSeasonId: forcedSeasonId);
  }

  TourConfig withoutCampaign(String id) => TourConfig(campaigns: [for (final c in campaigns) if (c.id != id) c], seasonalEnabled: seasonalEnabled, forcedSeasonId: forcedSeasonId);

  TourConfig copyWith({List<TourCampaign>? campaigns, bool? seasonalEnabled, Object? forcedSeasonId = _keep}) => TourConfig(
    campaigns: campaigns ?? this.campaigns,
    seasonalEnabled: seasonalEnabled ?? this.seasonalEnabled,
    forcedSeasonId: identical(forcedSeasonId, _keep) ? this.forcedSeasonId : forcedSeasonId as String?,
  );

  String newCampaignId() {
    var n = campaigns.length + 1;
    while (campaigns.any((c) => c.id == 'tour_$n')) {
      n++;
    }
    return 'tour_$n';
  }

  Map<String, Object?> toJson() => {
    'kind': internalOnboardingKind,
    'seasonalEnabled': seasonalEnabled,
    'forcedSeasonId': forcedSeasonId,
    'campaigns': [for (final c in campaigns) c.toJson()],
  };

  static TourConfig fromJson(Object? j) {
    if (j is! Map) return empty;
    final fs = j['forcedSeasonId'] as String?;
    return TourConfig(
      seasonalEnabled: (j['seasonalEnabled'] as bool?) ?? true,
      forcedSeasonId: fs == null || fs.isEmpty ? null : fs,
      campaigns: [for (final c in (j['campaigns'] as List? ?? const [])) ?TourCampaign.fromJson(c)],
    );
  }

  @override
  bool operator ==(Object other) => other is TourConfig && other.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

/// What one user did with one campaign (kept per user, per campaign).
class TourProgress {
  const TourProgress({this.shownCount = 0, this.lastShownAt, this.completedAt, this.skippedAt, this.revision = 0});

  final int shownCount;
  final DateTime? lastShownAt;
  final DateTime? completedAt;
  final DateTime? skippedAt;

  /// The campaign revision the user last saw.
  final int revision;

  bool get finished => completedAt != null || skippedAt != null;

  Map<String, Object?> toJson() => {
    'shownCount': shownCount,
    'lastShownAt': lastShownAt?.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'skippedAt': skippedAt?.toIso8601String(),
    'revision': revision,
  };

  static TourProgress fromJson(Object? j) {
    if (j is! Map) return const TourProgress();
    return TourProgress(
      shownCount: (j['shownCount'] as num?)?.toInt() ?? 0,
      lastShownAt: DateTime.tryParse('${j['lastShownAt']}'),
      completedAt: DateTime.tryParse('${j['completedAt']}'),
      skippedAt: DateTime.tryParse('${j['skippedAt']}'),
      revision: (j['revision'] as num?)?.toInt() ?? 0,
    );
  }
}

class TourStats {
  const TourStats({this.shown = 0, this.completed = 0, this.skipped = 0});

  final int shown;
  final int completed;
  final int skipped;
}

/// A campaign ready to show: slides already resolved for the season.
class TourPlan {
  const TourPlan({required this.campaign, required this.slides, required this.seasonId});

  final TourCampaign campaign;
  final List<TourSlide> slides;
  final String? seasonId;
}
