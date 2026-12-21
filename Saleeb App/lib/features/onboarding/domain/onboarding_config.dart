/// Dynamic onboarding configuration. Pure Dart: serializable, testable and
/// ready to come from a backend later.
const onboardingAnimations = ['slide', 'fade', 'scale', 'none'];
const onboardingLayouts = ['imageTop', 'imageBottom', 'fullImage', 'textOnly'];
const onboardingAligns = ['start', 'center', 'end'];

class OnboardingPageConfig {
  const OnboardingPageConfig({
    required this.id,
    this.enabled = true,
    this.titleAr = '',
    this.titleEn = '',
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.image,
    this.background,
    this.icon,
    this.animation = 'slide',
    this.layout = 'imageTop',
    this.align = 'center',
  });

  final String id;
  final bool enabled;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;

  /// Asset path, file path or URL.
  final String? image;

  /// ARGB colour behind the page; `null` uses the app background.
  final int? background;

  /// Name from the home icon whitelist, shown on `textOnly` pages.
  final String? icon;
  final String animation;
  final String layout;
  final String align;

  String title(bool ar) => _pick(ar, titleAr, titleEn);

  String subtitle(bool ar) => _pick(ar, subtitleAr, subtitleEn);

  OnboardingPageConfig copyWith({
    bool? enabled,
    String? titleAr,
    String? titleEn,
    String? subtitleAr,
    String? subtitleEn,
    String? image,
    int? background,
    String? icon,
    String? animation,
    String? layout,
    String? align,
    bool clearImage = false,
    bool clearBackground = false,
    bool clearIcon = false,
  }) => OnboardingPageConfig(
    id: id,
    enabled: enabled ?? this.enabled,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    subtitleAr: subtitleAr ?? this.subtitleAr,
    subtitleEn: subtitleEn ?? this.subtitleEn,
    image: clearImage ? null : (image ?? this.image),
    background: clearBackground ? null : (background ?? this.background),
    icon: clearIcon ? null : (icon ?? this.icon),
    animation: animation ?? this.animation,
    layout: layout ?? this.layout,
    align: align ?? this.align,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'enabled': enabled,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'subtitleAr': subtitleAr,
    'subtitleEn': subtitleEn,
    if (image != null) 'image': image,
    if (background != null) 'background': background,
    if (icon != null) 'icon': icon,
    'animation': animation,
    'layout': layout,
    'align': align,
  };

  static OnboardingPageConfig? tryFromJson(Object? j) {
    if (j is! Map) return null;
    final id = _s(j['id']);
    if (id == null) return null;
    return OnboardingPageConfig(
      id: id,
      enabled: j['enabled'] != false,
      titleAr: _s(j['titleAr']) ?? '',
      titleEn: _s(j['titleEn']) ?? '',
      subtitleAr: _s(j['subtitleAr']) ?? '',
      subtitleEn: _s(j['subtitleEn']) ?? '',
      image: _s(j['image']),
      background: j['background'] is num ? (j['background'] as num).toInt() : null,
      icon: _s(j['icon']),
      animation: onboardingAnimations.contains(j['animation']) ? j['animation'] as String : 'slide',
      layout: onboardingLayouts.contains(j['layout']) ? j['layout'] as String : 'imageTop',
      align: onboardingAligns.contains(j['align']) ? j['align'] as String : 'center',
    );
  }
}

/// A season's partial override of one base page. Every `null` / empty field
/// falls back to the default page.
class PagePatch {
  const PagePatch({this.enabled, this.titleAr = '', this.titleEn = '', this.subtitleAr = '', this.subtitleEn = '', this.image, this.background, this.icon});

  /// `null` keeps the default page's state.
  final bool? enabled;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String? image;
  final int? background;
  final String? icon;

  bool get isEmpty => enabled == null && titleAr.isEmpty && titleEn.isEmpty && subtitleAr.isEmpty && subtitleEn.isEmpty && image == null && background == null && icon == null;

  PagePatch copyWith({bool? enabled, String? titleAr, String? titleEn, String? subtitleAr, String? subtitleEn, String? image, int? background, String? icon, bool clearEnabled = false, bool clearImage = false, bool clearBackground = false, bool clearIcon = false}) => PagePatch(
    enabled: clearEnabled ? null : (enabled ?? this.enabled),
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    subtitleAr: subtitleAr ?? this.subtitleAr,
    subtitleEn: subtitleEn ?? this.subtitleEn,
    image: clearImage ? null : (image ?? this.image),
    background: clearBackground ? null : (background ?? this.background),
    icon: clearIcon ? null : (icon ?? this.icon),
  );

  OnboardingPageConfig applyTo(OnboardingPageConfig base) => base.copyWith(
    enabled: enabled,
    titleAr: titleAr.isEmpty ? null : titleAr,
    titleEn: titleEn.isEmpty ? null : titleEn,
    subtitleAr: subtitleAr.isEmpty ? null : subtitleAr,
    subtitleEn: subtitleEn.isEmpty ? null : subtitleEn,
    image: image,
    background: background,
    icon: icon,
  );

  Map<String, Object?> toJson() => {
    if (enabled != null) 'enabled': enabled,
    if (titleAr.isNotEmpty) 'titleAr': titleAr,
    if (titleEn.isNotEmpty) 'titleEn': titleEn,
    if (subtitleAr.isNotEmpty) 'subtitleAr': subtitleAr,
    if (subtitleEn.isNotEmpty) 'subtitleEn': subtitleEn,
    if (image != null) 'image': image,
    if (background != null) 'background': background,
    if (icon != null) 'icon': icon,
  };

  factory PagePatch.fromJson(Map<dynamic, dynamic> j) => PagePatch(
    enabled: j['enabled'] is bool ? j['enabled'] as bool : null,
    titleAr: _s(j['titleAr']) ?? '',
    titleEn: _s(j['titleEn']) ?? '',
    subtitleAr: _s(j['subtitleAr']) ?? '',
    subtitleEn: _s(j['subtitleEn']) ?? '',
    image: _s(j['image']),
    background: j['background'] is num ? (j['background'] as num).toInt() : null,
    icon: _s(j['icon']),
  );
}

/// Buttons and chrome shared by all pages. Empty labels use the translated
/// defaults.
class OnboardingSettings {
  const OnboardingSettings({this.skipVisible = true, this.showPrevious = false, this.nextAr = '', this.nextEn = '', this.prevAr = '', this.prevEn = '', this.startAr = '', this.startEn = '', this.skipAr = '', this.skipEn = ''});

  final bool skipVisible;
  final bool showPrevious;
  final String nextAr;
  final String nextEn;
  final String prevAr;
  final String prevEn;
  final String startAr;
  final String startEn;
  final String skipAr;
  final String skipEn;

  String next(bool ar) => ar ? nextAr : nextEn;

  String prev(bool ar) => ar ? prevAr : prevEn;

  String start(bool ar) => ar ? startAr : startEn;

  String skip(bool ar) => ar ? skipAr : skipEn;

  OnboardingSettings copyWith({bool? skipVisible, bool? showPrevious, String? nextAr, String? nextEn, String? prevAr, String? prevEn, String? startAr, String? startEn, String? skipAr, String? skipEn}) => OnboardingSettings(
    skipVisible: skipVisible ?? this.skipVisible,
    showPrevious: showPrevious ?? this.showPrevious,
    nextAr: nextAr ?? this.nextAr,
    nextEn: nextEn ?? this.nextEn,
    prevAr: prevAr ?? this.prevAr,
    prevEn: prevEn ?? this.prevEn,
    startAr: startAr ?? this.startAr,
    startEn: startEn ?? this.startEn,
    skipAr: skipAr ?? this.skipAr,
    skipEn: skipEn ?? this.skipEn,
  );

  Map<String, Object?> toJson() => {'skipVisible': skipVisible, 'showPrevious': showPrevious, 'nextAr': nextAr, 'nextEn': nextEn, 'prevAr': prevAr, 'prevEn': prevEn, 'startAr': startAr, 'startEn': startEn, 'skipAr': skipAr, 'skipEn': skipEn};

  factory OnboardingSettings.fromJson(Object? j) {
    if (j is! Map) return const OnboardingSettings();
    return OnboardingSettings(
      skipVisible: j['skipVisible'] != false,
      showPrevious: j['showPrevious'] == true,
      nextAr: _s(j['nextAr']) ?? '',
      nextEn: _s(j['nextEn']) ?? '',
      prevAr: _s(j['prevAr']) ?? '',
      prevEn: _s(j['prevEn']) ?? '',
      startAr: _s(j['startAr']) ?? '',
      startEn: _s(j['startEn']) ?? '',
      skipAr: _s(j['skipAr']) ?? '',
      skipEn: _s(j['skipEn']) ?? '',
    );
  }
}

/// One season's onboarding override: which base pages it changes and how.
class SeasonOnboarding {
  const SeasonOnboarding({this.enabled = true, this.patches = const {}});

  final bool enabled;

  /// base page id -> patch.
  final Map<String, PagePatch> patches;

  SeasonOnboarding withPatch(String pageId, PagePatch? p) {
    final m = {...patches};
    if (p == null || p.isEmpty) {
      m.remove(pageId);
    } else {
      m[pageId] = p;
    }
    return SeasonOnboarding(enabled: enabled, patches: m);
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'patches': {for (final e in patches.entries) e.key: e.value.toJson()},
  };

  factory SeasonOnboarding.fromJson(Map<dynamic, dynamic> j) {
    final out = <String, PagePatch>{};
    final p = j['patches'];
    if (p is Map) {
      p.forEach((k, v) {
        if (v is Map) {
          final patch = PagePatch.fromJson(v);
          if (!patch.isEmpty) out['$k'] = patch;
        }
      });
    }
    return SeasonOnboarding(enabled: j['enabled'] != false, patches: out);
  }
}

class OnboardingConfig {
  const OnboardingConfig({this.pages = const [], this.settings = const OnboardingSettings(), this.seasonalEnabled = true, this.seasonal = const {}, this.revision = 1});

  final List<OnboardingPageConfig> pages;
  final OnboardingSettings settings;

  /// Master switch for all seasonal overrides.
  final bool seasonalEnabled;
  final Map<String, SeasonOnboarding> seasonal;

  /// Bump it to show onboarding again to people who already saw it.
  final int revision;

  static const empty = OnboardingConfig();

  /// The pages a user sees: the enabled pages in order, with the active
  /// season's patches applied when seasonal onboarding is on. A season that
  /// disables every page, or no pages at all, falls back to the default.
  List<OnboardingPageConfig> resolve({String? seasonId}) {
    final plain = [for (final p in pages) if (p.enabled) p];
    final s = seasonalEnabled && seasonId != null ? seasonal[seasonId] : null;
    if (s == null || !s.enabled) return plain;
    final patched = <OnboardingPageConfig>[];
    for (final base in pages) {
      final patch = s.patches[base.id];
      final page = patch == null ? base : patch.applyTo(base);
      if (page.enabled) patched.add(page);
    }
    return patched.isEmpty ? plain : patched;
  }

  OnboardingConfig copyWith({List<OnboardingPageConfig>? pages, OnboardingSettings? settings, bool? seasonalEnabled, Map<String, SeasonOnboarding>? seasonal, int? revision}) => OnboardingConfig(
    pages: pages ?? this.pages,
    settings: settings ?? this.settings,
    seasonalEnabled: seasonalEnabled ?? this.seasonalEnabled,
    seasonal: seasonal ?? this.seasonal,
    revision: revision ?? this.revision,
  );

  OnboardingConfig movePage(int from, int to) {
    if (from < 0 || from >= pages.length) return this;
    final l = [...pages];
    final p = l.removeAt(from);
    l.insert(to.clamp(0, l.length), p);
    return copyWith(pages: l);
  }

  OnboardingConfig withPage(OnboardingPageConfig p) => copyWith(pages: [for (final x in pages) x.id == p.id ? p : x]);

  OnboardingConfig removePage(String id) => copyWith(
    pages: [for (final p in pages) if (p.id != id) p],
    seasonal: {for (final e in seasonal.entries) e.key: SeasonOnboarding(enabled: e.value.enabled, patches: {for (final x in e.value.patches.entries) if (x.key != id) x.key: x.value})},
  );

  String newPageId() {
    var n = pages.length + 1;
    while (pages.any((p) => p.id == 'page-$n')) {
      n++;
    }
    return 'page-$n';
  }

  Map<String, Object?> toJson() => {
    'revision': revision,
    'seasonalEnabled': seasonalEnabled,
    'kind': 'first_installation',
    'settings': settings.toJson(),
    'pages': [for (final p in pages) p.toJson()],
    'seasonal': {for (final e in seasonal.entries) e.key: e.value.toJson()},
  };

  factory OnboardingConfig.fromJson(Object? raw) {
    if (raw is! Map) return empty;
    final pages = <OnboardingPageConfig>[];
    final seen = <String>{};
    if (raw['pages'] is List) {
      for (final e in raw['pages'] as List) {
        final p = OnboardingPageConfig.tryFromJson(e);
        if (p != null && seen.add(p.id)) pages.add(p);
      }
    }
    final seasonal = <String, SeasonOnboarding>{};
    if (raw['seasonal'] is Map) {
      (raw['seasonal'] as Map).forEach((k, v) {
        if (v is Map) seasonal['$k'] = SeasonOnboarding.fromJson(v);
      });
    }
    return OnboardingConfig(
      pages: pages,
      settings: OnboardingSettings.fromJson(raw['settings']),
      seasonalEnabled: raw['seasonalEnabled'] != false,
      seasonal: seasonal,
      revision: raw['revision'] is num ? (raw['revision'] as num).toInt() : 1,
    );
  }

  @override
  bool operator ==(Object other) => other is OnboardingConfig && other.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

String? _s(Object? v) => v is String && v.isNotEmpty ? v : null;

String _pick(bool ar, String a, String e) => ar ? (a.isNotEmpty ? a : e) : (e.isNotEmpty ? e : a);
