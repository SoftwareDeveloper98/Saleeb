/// Dynamic home page configuration. Pure Dart: serializable, testable and
/// ready to come from a backend later.
enum HomeSectionType {
  verse,
  nextMeeting,
  announcements,
  shortcuts,

  /// Promotional / seasonal banners: a horizontal carousel of [HomeItem]s.
  banner,
  promoCards,
  featured,
  custom,

  /// The family's limited-time Shop offers (data comes from the Shop).
  offers,

  /// Entry cards to an existing module (title, description, icon, route).
  events,
  competitions,
  wheel,
  bibleReading,
  agpeya,
  community,
  products,

  /// The seasonal (themes) banner: greeting, title, text, image and links of
  /// the running season. Its parts are switched in [HomeSettings].
  seasonBanner,
}

/// Types whose content is a list of [HomeItem]s edited in the item dialog.
const homeItemTypes = {HomeSectionType.shortcuts, HomeSectionType.announcements, HomeSectionType.banner, HomeSectionType.promoCards, HomeSectionType.featured, HomeSectionType.custom};

/// Types that are a single "open this module" card.
const homeModuleTypes = {HomeSectionType.events, HomeSectionType.competitions, HomeSectionType.wheel, HomeSectionType.bibleReading, HomeSectionType.agpeya, HomeSectionType.community, HomeSectionType.products};

/// Where a module card opens by default (a route preset key).
const homeModuleRoute = <HomeSectionType, String>{
  HomeSectionType.events: 'events',
  HomeSectionType.competitions: 'competition',
  HomeSectionType.wheel: 'spin',
  HomeSectionType.bibleReading: 'bible',
  HomeSectionType.agpeya: 'agpeya',
  HomeSectionType.community: 'community',
  HomeSectionType.products: 'shop',
};

/// Keys of [HomeSection.settings]. Settings are free-form per type so a new
/// type never needs a model change.
abstract final class HomeSettings {
  static const autoSlide = 'autoSlide';
  static const intervalSec = 'intervalSec';
  static const arrows = 'arrows';
  static const dots = 'dots';
  static const aspect = 'aspect';
  static const maxItems = 'maxItems';
  static const layout = 'layout';
  static const countdown = 'countdown';
  static const viewAll = 'viewAll';
  static const featuredIds = 'featuredIds';
  static const route = 'route';

  // seasonBanner: which parts show.
  static const showName = 'showName';
  static const showGreeting = 'showGreeting';
  static const showTitle = 'showTitle';
  static const showBody = 'showBody';
  static const showImage = 'showImage';
  static const showLinks = 'showLinks';
  static const linkKinds = 'linkKinds';

  /// The link groups of a season's content a banner may list.
  static const allLinkKinds = ['announcements', 'readings', 'prayers', 'activities', 'featured', 'events'];
}

/// What a "featured" section points at.
enum FeaturedSource { posts, events, users, families }

class HomeItem {
  const HomeItem({
    required this.id,
    this.titleAr = '',
    this.titleEn = '',
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.descAr = '',
    this.descEn = '',
    this.ctaAr = '',
    this.ctaEn = '',
    this.image,
    this.icon,
    this.route,
    this.refId,
    this.enabled = true,
    this.startsAt,
    this.endsAt,
    this.audience = const [],
    this.priority = 0,
    this.occasion,
    this.themeId,
    this.familyId,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String descAr;
  final String descEn;

  /// Call-to-action label (banner button). Empty = no button.
  final String ctaAr;
  final String ctaEn;

  /// Asset path, file path or URL.
  final String? image;

  /// Name from the icon whitelist.
  final String? icon;

  /// A route preset key (see `homeRoutePresets`) or an internal path.
  final String? route;

  /// The post / event / user / family a featured item points at.
  final String? refId;
  final bool enabled;

  /// Schedule window of a banner / campaign (inclusive start, exclusive end),
  /// stored as instants and judged on the trusted Cairo clock.
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// Role ids that see the item. Empty = everyone.
  final List<String> audience;

  /// Higher shows first inside a carousel.
  final int priority;

  /// Campaign occasion key (`christmasFast`, `epiphany`, ...), optional.
  final String? occasion;

  /// Optional seasonal theme id used only to tint this banner, never the app.
  final String? themeId;

  /// Owning family. Stamped by the repository on every save.
  final String? familyId;

  String title(bool ar) => _pick(ar, titleAr, titleEn);

  String subtitle(bool ar) => _pick(ar, subtitleAr, subtitleEn);

  String description(bool ar) => _pick(ar, descAr, descEn);

  String cta(bool ar) => _pick(ar, ctaAr, ctaEn);

  /// Whether a person with [roleId] sees this item at [now].
  bool activeAt(String roleId, DateTime now) {
    if (!enabled) return false;
    if (audience.isNotEmpty && !audience.contains(roleId)) return false;
    if (startsAt != null && now.isBefore(startsAt!)) return false;
    if (endsAt != null && !now.isBefore(endsAt!)) return false;
    return true;
  }

  HomeItem copyWith({
    String? titleAr,
    String? titleEn,
    String? subtitleAr,
    String? subtitleEn,
    String? descAr,
    String? descEn,
    String? ctaAr,
    String? ctaEn,
    String? image,
    String? icon,
    String? route,
    String? refId,
    bool? enabled,
    DateTime? startsAt,
    DateTime? endsAt,
    List<String>? audience,
    int? priority,
    String? occasion,
    String? themeId,
    String? familyId,
    bool clearImage = false,
    bool clearIcon = false,
    bool clearRoute = false,
    bool clearRef = false,
    bool clearStart = false,
    bool clearEnd = false,
    bool clearOccasion = false,
    bool clearTheme = false,
  }) => HomeItem(
    id: id,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    subtitleAr: subtitleAr ?? this.subtitleAr,
    subtitleEn: subtitleEn ?? this.subtitleEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    ctaAr: ctaAr ?? this.ctaAr,
    ctaEn: ctaEn ?? this.ctaEn,
    image: clearImage ? null : (image ?? this.image),
    icon: clearIcon ? null : (icon ?? this.icon),
    route: clearRoute ? null : (route ?? this.route),
    refId: clearRef ? null : (refId ?? this.refId),
    enabled: enabled ?? this.enabled,
    startsAt: clearStart ? null : (startsAt ?? this.startsAt),
    endsAt: clearEnd ? null : (endsAt ?? this.endsAt),
    audience: audience ?? this.audience,
    priority: priority ?? this.priority,
    occasion: clearOccasion ? null : (occasion ?? this.occasion),
    themeId: clearTheme ? null : (themeId ?? this.themeId),
    familyId: familyId ?? this.familyId,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'subtitleAr': subtitleAr,
    'subtitleEn': subtitleEn,
    if (descAr.isNotEmpty) 'descAr': descAr,
    if (descEn.isNotEmpty) 'descEn': descEn,
    if (ctaAr.isNotEmpty) 'ctaAr': ctaAr,
    if (ctaEn.isNotEmpty) 'ctaEn': ctaEn,
    if (image != null) 'image': image,
    if (icon != null) 'icon': icon,
    if (route != null) 'route': route,
    if (refId != null) 'refId': refId,
    'enabled': enabled,
    if (startsAt != null) 'startsAt': startsAt!.toIso8601String(),
    if (endsAt != null) 'endsAt': endsAt!.toIso8601String(),
    if (audience.isNotEmpty) 'audience': audience,
    if (priority != 0) 'priority': priority,
    if (occasion != null) 'occasion': occasion,
    if (themeId != null) 'themeId': themeId,
    if (familyId != null) 'familyId': familyId,
  };

  factory HomeItem.fromJson(Map<dynamic, dynamic> j) => HomeItem(
    id: _s(j['id']) ?? 'item',
    titleAr: _s(j['titleAr']) ?? '',
    titleEn: _s(j['titleEn']) ?? '',
    subtitleAr: _s(j['subtitleAr']) ?? '',
    subtitleEn: _s(j['subtitleEn']) ?? '',
    descAr: _s(j['descAr']) ?? '',
    descEn: _s(j['descEn']) ?? '',
    ctaAr: _s(j['ctaAr']) ?? '',
    ctaEn: _s(j['ctaEn']) ?? '',
    image: _s(j['image']),
    icon: _s(j['icon']),
    route: _s(j['route']),
    refId: _s(j['refId']),
    enabled: j['enabled'] != false,
    startsAt: DateTime.tryParse('${j['startsAt'] ?? ''}'),
    endsAt: DateTime.tryParse('${j['endsAt'] ?? ''}'),
    audience: j['audience'] is List ? [for (final a in j['audience'] as List) '$a'] : const [],
    priority: j['priority'] is num ? (j['priority'] as num).toInt() : 0,
    occasion: _s(j['occasion']),
    themeId: _s(j['themeId']),
    familyId: _s(j['familyId']),
  );
}

class HomeSection {
  const HomeSection({
    required this.id,
    required this.type,
    this.enabled = true,
    this.titleAr = '',
    this.titleEn = '',
    this.descAr = '',
    this.descEn = '',
    this.icon,
    this.image,
    this.audience = const [],
    this.startsAt,
    this.endsAt,
    this.source = FeaturedSource.posts,
    this.items = const [],
    this.settings = const {},
    this.familyId,
  });

  final String id;
  final HomeSectionType type;
  final bool enabled;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final String? icon;
  final String? image;

  /// Role ids that see the section (`student`, `servant`, ...). Empty = all.
  final List<String> audience;

  /// Optional schedule window (inclusive start, exclusive end).
  final DateTime? startsAt;
  final DateTime? endsAt;
  final FeaturedSource source;
  final List<HomeItem> items;

  /// Type-specific settings (see [HomeSettings]); values are JSON scalars/lists.
  final Map<String, Object?> settings;

  /// Owning family. Stamped by the repository on every save.
  final String? familyId;

  bool flag(String k, bool d) => settings[k] is bool ? settings[k]! as bool : d;

  int num_(String k, int d) => settings[k] is num ? (settings[k]! as num).toInt() : d;

  String str(String k, String d) => settings[k] is String && (settings[k]! as String).isNotEmpty ? settings[k]! as String : d;

  List<String> list(String k) => settings[k] is List ? [for (final e in settings[k]! as List) '$e'] : const [];

  HomeSection withSetting(String k, Object? v) {
    final m = {...settings};
    if (v == null) {
      m.remove(k);
    } else {
      m[k] = v;
    }
    return copyWith(settings: m);
  }

  /// Items a [roleId] sees right now, highest priority first (stable).
  List<HomeItem> activeItems(String roleId, DateTime now) {
    final l = [for (final i in items) if (i.activeAt(roleId, now)) i];
    final idx = {for (var k = 0; k < l.length; k++) l[k].id: k};
    l.sort((a, b) {
      final c = b.priority.compareTo(a.priority);
      return c != 0 ? c : idx[a.id]!.compareTo(idx[b.id]!);
    });
    return l;
  }

  String title(bool ar) => _pick(ar, titleAr, titleEn);

  String description(bool ar) => _pick(ar, descAr, descEn);

  /// Whether a person with [roleId] sees this section at [now].
  bool visibleTo(String roleId, DateTime now) {
    if (!enabled) return false;
    if (audience.isNotEmpty && !audience.contains(roleId)) return false;
    if (startsAt != null && now.isBefore(startsAt!)) return false;
    if (endsAt != null && !now.isBefore(endsAt!)) return false;
    return true;
  }

  /// The same section under a new id (for explicit copies between families).
  HomeSection withId(String newId) => HomeSection(id: newId, type: type, enabled: enabled, titleAr: titleAr, titleEn: titleEn, descAr: descAr, descEn: descEn, icon: icon, image: image, audience: audience, startsAt: startsAt, endsAt: endsAt, source: source, items: items, settings: settings, familyId: familyId);

  HomeSection copyWith({
    bool? enabled,
    String? titleAr,
    String? titleEn,
    String? descAr,
    String? descEn,
    String? icon,
    String? image,
    List<String>? audience,
    DateTime? startsAt,
    DateTime? endsAt,
    FeaturedSource? source,
    List<HomeItem>? items,
    Map<String, Object?>? settings,
    String? familyId,
    bool clearIcon = false,
    bool clearImage = false,
    bool clearStart = false,
    bool clearEnd = false,
  }) => HomeSection(
    id: id,
    type: type,
    enabled: enabled ?? this.enabled,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    icon: clearIcon ? null : (icon ?? this.icon),
    image: clearImage ? null : (image ?? this.image),
    audience: audience ?? this.audience,
    startsAt: clearStart ? null : (startsAt ?? this.startsAt),
    endsAt: clearEnd ? null : (endsAt ?? this.endsAt),
    source: source ?? this.source,
    items: items ?? this.items,
    settings: settings ?? this.settings,
    familyId: familyId ?? this.familyId,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'enabled': enabled,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'descAr': descAr,
    'descEn': descEn,
    if (icon != null) 'icon': icon,
    if (image != null) 'image': image,
    'audience': audience,
    if (startsAt != null) 'startsAt': startsAt!.toIso8601String(),
    if (endsAt != null) 'endsAt': endsAt!.toIso8601String(),
    'source': source.name,
    'items': [for (final i in items) i.toJson()],
    if (settings.isNotEmpty) 'settings': settings,
    if (familyId != null) 'familyId': familyId,
  };

  static HomeSection? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final type = HomeSectionType.values.where((t) => t.name == raw['type']).firstOrNull;
    final id = _s(raw['id']);
    if (type == null || id == null) return null;
    final items = <HomeItem>[];
    if (raw['items'] is List) {
      for (final i in raw['items'] as List) {
        if (i is Map) items.add(HomeItem.fromJson(i));
      }
    }
    return HomeSection(
      id: id,
      type: type,
      enabled: raw['enabled'] != false,
      titleAr: _s(raw['titleAr']) ?? '',
      titleEn: _s(raw['titleEn']) ?? '',
      descAr: _s(raw['descAr']) ?? '',
      descEn: _s(raw['descEn']) ?? '',
      icon: _s(raw['icon']),
      image: _s(raw['image']),
      audience: raw['audience'] is List ? [for (final a in raw['audience'] as List) '$a'] : const [],
      startsAt: DateTime.tryParse('${raw['startsAt'] ?? ''}'),
      endsAt: DateTime.tryParse('${raw['endsAt'] ?? ''}'),
      source: FeaturedSource.values.where((s) => s.name == raw['source']).firstOrNull ?? FeaturedSource.posts,
      items: items,
      settings: raw['settings'] is Map ? {for (final e in (raw['settings'] as Map).entries) '${e.key}': e.value as Object?} : const {},
      familyId: _s(raw['familyId']),
    );
  }
}

/// The ordered list of sections of the home page.
class HomeConfig {
  const HomeConfig(this.sections);

  final List<HomeSection> sections;

  static const empty = HomeConfig([]);

  /// The sections [roleId] actually sees right now, in order.
  List<HomeSection> visibleFor(String roleId, DateTime now) => [for (final s in sections) if (s.visibleTo(roleId, now)) s];

  HomeConfig withSection(HomeSection s) => HomeConfig([for (final x in sections) x.id == s.id ? s : x]);

  /// Every section and item owned by [familyId] (the repository's call: the
  /// family a client claims is never trusted).
  HomeConfig stamped(String familyId) => HomeConfig([
    for (final s in sections) s.copyWith(familyId: familyId, items: [for (final i in s.items) i.copyWith(familyId: familyId)]),
  ]);

  HomeConfig add(HomeSection s) => HomeConfig([...sections, s]);

  HomeConfig remove(String id) => HomeConfig([for (final s in sections) if (s.id != id) s]);

  /// Moves the section at [from] to [to] (indices into [sections]).
  HomeConfig move(int from, int to) {
    if (from < 0 || from >= sections.length) return this;
    final l = [...sections];
    final s = l.removeAt(from);
    l.insert(to.clamp(0, l.length), s);
    return HomeConfig(l);
  }

  String newId(String prefix) {
    var n = sections.length + 1;
    while (sections.any((s) => s.id == '$prefix-$n')) {
      n++;
    }
    return '$prefix-$n';
  }

  Map<String, Object?> toJson() => {'sections': [for (final s in sections) s.toJson()]};

  /// Tolerant: unknown / broken sections are skipped, duplicates dropped.
  factory HomeConfig.fromJson(Object? raw) {
    final out = <HomeSection>[];
    final seen = <String>{};
    final list = raw is Map ? raw['sections'] : null;
    if (list is List) {
      for (final e in list) {
        final s = HomeSection.tryFromJson(e);
        if (s != null && seen.add(s.id)) out.add(s);
      }
    }
    return HomeConfig(out);
  }

  @override
  bool operator ==(Object other) => other is HomeConfig && _same(other);

  bool _same(HomeConfig o) => o.sections.length == sections.length && o.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

String? _s(Object? v) => v is String && v.isNotEmpty ? v : null;

String _pick(bool ar, String a, String e) => ar ? (a.isNotEmpty ? a : e) : (e.isNotEmpty ? e : a);
