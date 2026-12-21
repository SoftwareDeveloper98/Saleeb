/// Words and links that go with a season (greeting, banner, announcements,
/// readings, prayers, activities, featured posts and events). Independent of
/// the visual theme: the admin edits them separately. Pure Dart.
library;

String _s(Object? v) => v is String ? v : '';

String? _opt(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Picks the Arabic or English text of a bilingual pair, falling back to the
/// other language when one is empty.
String pick(String ar, String en, {required bool arabic}) {
  final a = ar.trim();
  final e = en.trim();
  if (arabic) return a.isNotEmpty ? a : e;
  return e.isNotEmpty ? e : a;
}

class SeasonAnnouncement {
  const SeasonAnnouncement({required this.id, required this.titleAr, required this.titleEn, this.bodyAr = '', this.bodyEn = '', this.route});

  final String id;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String? route;

  factory SeasonAnnouncement.fromJson(Map<String, dynamic> j) => SeasonAnnouncement(
    id: _s(j['id']),
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    bodyAr: _s(j['bodyAr']),
    bodyEn: _s(j['bodyEn']),
    route: _opt(j['route']),
  );

  Map<String, dynamic> toJson() => {'id': id, 'titleAr': titleAr, 'titleEn': titleEn, 'bodyAr': bodyAr, 'bodyEn': bodyEn, 'route': route};
}

class SeasonReading {
  const SeasonReading({required this.refAr, required this.refEn, this.noteAr = '', this.noteEn = '', this.route});

  final String refAr;
  final String refEn;
  final String noteAr;
  final String noteEn;
  final String? route;

  factory SeasonReading.fromJson(Map<String, dynamic> j) => SeasonReading(
    refAr: _s(j['refAr']),
    refEn: _s(j['refEn']),
    noteAr: _s(j['noteAr']),
    noteEn: _s(j['noteEn']),
    route: _opt(j['route']),
  );

  Map<String, dynamic> toJson() => {'refAr': refAr, 'refEn': refEn, 'noteAr': noteAr, 'noteEn': noteEn, 'route': route};
}

/// A titled link (prayer, activity, featured post, event).
class SeasonLink {
  const SeasonLink({required this.titleAr, required this.titleEn, this.route});

  final String titleAr;
  final String titleEn;
  final String? route;

  factory SeasonLink.fromJson(Map<String, dynamic> j) =>
      SeasonLink(titleAr: _s(j['titleAr']), titleEn: _s(j['titleEn']), route: _opt(j['route']));

  Map<String, dynamic> toJson() => {'titleAr': titleAr, 'titleEn': titleEn, 'route': route};
}

/// A featured post or event (`kind` = post | event, `id` = record id).
class SeasonRecordLink {
  const SeasonRecordLink({required this.titleAr, required this.titleEn, required this.kind, required this.id});

  final String titleAr;
  final String titleEn;
  final String kind;
  final String id;

  String get route => kind == 'event' ? '/shared/events/$id' : '/shared/community/post/$id';

  factory SeasonRecordLink.fromJson(Map<String, dynamic> j) => SeasonRecordLink(
    titleAr: _s(j['titleAr']),
    titleEn: _s(j['titleEn']),
    kind: _s(j['kind']) == 'event' ? 'event' : 'post',
    id: _s(j['id']),
  );

  Map<String, dynamic> toJson() => {'titleAr': titleAr, 'titleEn': titleEn, 'kind': kind, 'id': id};
}

class SeasonContent {
  const SeasonContent({
    required this.seasonId,
    this.greetingAr = '',
    this.greetingEn = '',
    this.bannerTitleAr = '',
    this.bannerTitleEn = '',
    this.bannerBodyAr = '',
    this.bannerBodyEn = '',
    this.bannerImage,
    this.announcements = const [],
    this.readings = const [],
    this.prayers = const [],
    this.activities = const [],
    this.featured = const [],
    this.events = const [],
  });

  final String seasonId;
  final String greetingAr;
  final String greetingEn;
  final String bannerTitleAr;
  final String bannerTitleEn;
  final String bannerBodyAr;
  final String bannerBodyEn;
  final String? bannerImage;
  final List<SeasonAnnouncement> announcements;
  final List<SeasonReading> readings;
  final List<SeasonLink> prayers;
  final List<SeasonLink> activities;
  final List<SeasonRecordLink> featured;
  final List<SeasonRecordLink> events;

  bool get isEmpty =>
      greetingAr.isEmpty && greetingEn.isEmpty && bannerTitleAr.isEmpty && bannerTitleEn.isEmpty && announcements.isEmpty &&
      readings.isEmpty && prayers.isEmpty && activities.isEmpty && featured.isEmpty && events.isEmpty;

  static List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
      [for (final e in (v as List? ?? const [])) if (e is Map) f(Map<String, dynamic>.from(e))];

  factory SeasonContent.fromJson(Map<String, dynamic> j) => SeasonContent(
    seasonId: _s(j['seasonId']),
    greetingAr: _s(j['greetingAr']),
    greetingEn: _s(j['greetingEn']),
    bannerTitleAr: _s(j['bannerTitleAr']),
    bannerTitleEn: _s(j['bannerTitleEn']),
    bannerBodyAr: _s(j['bannerBodyAr']),
    bannerBodyEn: _s(j['bannerBodyEn']),
    bannerImage: _opt(j['bannerImage']),
    announcements: _list(j['announcements'], SeasonAnnouncement.fromJson),
    readings: _list(j['readings'], SeasonReading.fromJson),
    prayers: _list(j['prayers'], SeasonLink.fromJson),
    activities: _list(j['activities'], SeasonLink.fromJson),
    featured: _list(j['featured'], SeasonRecordLink.fromJson),
    events: _list(j['events'], SeasonRecordLink.fromJson),
  );

  Map<String, dynamic> toJson() => {
    'seasonId': seasonId,
    'greetingAr': greetingAr,
    'greetingEn': greetingEn,
    'bannerTitleAr': bannerTitleAr,
    'bannerTitleEn': bannerTitleEn,
    'bannerBodyAr': bannerBodyAr,
    'bannerBodyEn': bannerBodyEn,
    'bannerImage': bannerImage,
    'announcements': [for (final a in announcements) a.toJson()],
    'readings': [for (final r in readings) r.toJson()],
    'prayers': [for (final p in prayers) p.toJson()],
    'activities': [for (final a in activities) a.toJson()],
    'featured': [for (final f in featured) f.toJson()],
    'events': [for (final e in events) e.toJson()],
  };

  SeasonContent copyWith({
    String? greetingAr,
    String? greetingEn,
    String? bannerTitleAr,
    String? bannerTitleEn,
    String? bannerBodyAr,
    String? bannerBodyEn,
    String? bannerImage,
    bool clearBannerImage = false,
    List<SeasonAnnouncement>? announcements,
    List<SeasonReading>? readings,
    List<SeasonLink>? prayers,
    List<SeasonLink>? activities,
    List<SeasonRecordLink>? featured,
    List<SeasonRecordLink>? events,
  }) => SeasonContent(
    seasonId: seasonId,
    greetingAr: greetingAr ?? this.greetingAr,
    greetingEn: greetingEn ?? this.greetingEn,
    bannerTitleAr: bannerTitleAr ?? this.bannerTitleAr,
    bannerTitleEn: bannerTitleEn ?? this.bannerTitleEn,
    bannerBodyAr: bannerBodyAr ?? this.bannerBodyAr,
    bannerBodyEn: bannerBodyEn ?? this.bannerBodyEn,
    bannerImage: clearBannerImage ? null : (bannerImage ?? this.bannerImage),
    announcements: announcements ?? this.announcements,
    readings: readings ?? this.readings,
    prayers: prayers ?? this.prayers,
    activities: activities ?? this.activities,
    featured: featured ?? this.featured,
    events: events ?? this.events,
  );
}
