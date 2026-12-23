/// Pure domain of Competitions, Challenges, Achievements and Leaderboards.
/// No Flutter imports: all of it is unit-testable and moves to a backend
/// unchanged. Every family-owned record carries its `familyId`.
library;

import 'package:saleeb_app/features/family_content/domain/content_core.dart';

// ───────────────────────────── helpers

String _s(Map<String, dynamic> j, String k, [String d = '']) => j[k] == null ? d : '${j[k]}';
int _i(Map<String, dynamic> j, String k, [int d = 0]) => j[k] is num ? (j[k] as num).toInt() : (int.tryParse('${j[k]}') ?? d);
bool _b(Map<String, dynamic> j, String k, [bool d = false]) => j[k] is bool ? j[k] as bool : d;
List<String> _l(Map<String, dynamic> j, String k) => [for (final e in (j[k] as List? ?? const [])) '$e'];
DateTime? _t(Map<String, dynamic> j, String k) => CairoTime.parse(j[k]);
String? _iso(DateTime? d) => d == null ? null : CairoTime.iso(d);

/// The family id used by records of an authorized cross-family competition.
/// It is NOT a family: those records are never part of any family's data.
const crossFamilyId = '';

// ───────────────────────────── enums

/// Who a competition is for.
enum CompScope {
  group,
  groups,
  family,
  crossFamily;

  static CompScope parse(Object? v) => CompScope.values.firstWhere((e) => e.name == '$v', orElse: () => CompScope.family);
  String get labelKey => 'gami.scope.$name';
}

/// Life of a competition or a challenge.
enum GStatus {
  draft,
  scheduled,
  active,
  paused,
  completed,
  expired,
  cancelled,
  archived;

  static GStatus parse(Object? v) => GStatus.values.firstWhere((e) => e.name == '$v', orElse: () => GStatus.draft);
  String get labelKey => 'gami.st.$name';

  /// Students may see it.
  bool get visibleToStudents => this == scheduled || this == active || this == paused || this == completed || this == expired;
  bool get isOpen => this == active;
  bool get isFinal => this == completed || this == expired || this == cancelled || this == archived;
}

enum PartStatus {
  joined,
  inProgress,
  submitted,
  underReview,
  rejected,
  completed,
  expired,
  cancelled;

  static PartStatus parse(Object? v) => PartStatus.values.firstWhere((e) => e.name == '$v', orElse: () => PartStatus.joined);
  String get labelKey => 'gami.ps.$name';
  bool get isActive => this == joined || this == inProgress || this == rejected;
}

enum SubStatus {
  submitted,
  underReview,
  approved,
  rejected,
  cancelled;

  static SubStatus parse(Object? v) => SubStatus.values.firstWhere((e) => e.name == '$v', orElse: () => SubStatus.submitted);
  String get labelKey => 'gami.ss.$name';
  bool get isPending => this == submitted || this == underReview;
}

enum AchievementKind {
  trophy,
  medal,
  badge,
  image,
  icon,
  label;

  static AchievementKind parse(Object? v) => AchievementKind.values.firstWhere((e) => e.name == '$v', orElse: () => AchievementKind.badge);
  String get labelKey => 'gami.ak.$name';
}

enum EvidenceKind {
  none,
  text,
  image,
  both;

  static EvidenceKind parse(Object? v) => EvidenceKind.values.firstWhere((e) => e.name == '$v', orElse: () => EvidenceKind.text);
  String get labelKey => 'gami.ev.$name';
  bool get needsText => this == text || this == both;
  bool get needsImage => this == image || this == both;
}

enum Period {
  week,
  month,
  all;

  String get labelKey => 'gami.period.$name';
}

enum PointsKind {
  challenge,
  competition,
  achievement,
  manual,
  reversal,
  conversion;

  static PointsKind parse(Object? v) => PointsKind.values.firstWhere((e) => e.name == '$v', orElse: () => PointsKind.manual);
  String get labelKey => 'gami.pk.$name';
}

/// How a competition counts points.
enum Scoring {
  /// Only points earned from the challenges linked to this competition.
  linked,

  /// Every point the student earns while the competition runs.
  all;

  static Scoring parse(Object? v) => Scoring.values.firstWhere((e) => e.name == '$v', orElse: () => Scoring.linked);
  String get labelKey => 'gami.scoring.$name';
}

// ───────────────────────────── configuration

class GamiCategory {
  const GamiCategory({required this.id, required this.nameAr, required this.nameEn, this.icon = 'star'});

  final String id;
  final String nameAr;
  final String nameEn;
  final String icon;

  String name(bool ar) => ar ? (nameAr.isEmpty ? nameEn : nameAr) : (nameEn.isEmpty ? nameAr : nameEn);

  Map<String, dynamic> toJson() => {'id': id, 'nameAr': nameAr, 'nameEn': nameEn, 'icon': icon};
  factory GamiCategory.fromJson(Map<String, dynamic> j) => GamiCategory(id: _s(j, 'id'), nameAr: _s(j, 'nameAr'), nameEn: _s(j, 'nameEn'), icon: _s(j, 'icon', 'star'));
}

/// Per-family settings of the whole gamification environment.
class FamilyGamiConfig {
  const FamilyGamiConfig({
    required this.familyId,
    this.enabled = true,
    this.weekStartDay = DateTime.saturday,
    this.categories = const [],
    this.allowResubmit = true,
    this.servantMaxPoints = 300,
    this.shopMapping = false,
    this.shopRatio = 1,
    this.reminderHours = 24,
  });

  final String familyId;
  final bool enabled;

  /// `DateTime.monday..sunday` — the first day of a ranking week (Cairo).
  final int weekStartDay;
  final List<GamiCategory> categories;
  final bool allowResubmit;

  /// Most points a servant may set on one challenge.
  final int servantMaxPoints;

  /// When on, approved points are ALSO credited to the Shop wallet at
  /// [shopRatio] shop points per competition point. Off by default.
  final bool shopMapping;
  final int shopRatio;
  final int reminderHours;

  FamilyGamiConfig copyWith({bool? enabled, int? weekStartDay, List<GamiCategory>? categories, bool? allowResubmit, int? servantMaxPoints, bool? shopMapping, int? shopRatio, int? reminderHours}) => FamilyGamiConfig(
    familyId: familyId,
    enabled: enabled ?? this.enabled,
    weekStartDay: weekStartDay ?? this.weekStartDay,
    categories: categories ?? this.categories,
    allowResubmit: allowResubmit ?? this.allowResubmit,
    servantMaxPoints: servantMaxPoints ?? this.servantMaxPoints,
    shopMapping: shopMapping ?? this.shopMapping,
    shopRatio: shopRatio ?? this.shopRatio,
    reminderHours: reminderHours ?? this.reminderHours,
  );

  GamiCategory? category(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'familyId': familyId,
    'enabled': enabled,
    'weekStartDay': weekStartDay,
    'categories': [for (final c in categories) c.toJson()],
    'allowResubmit': allowResubmit,
    'servantMaxPoints': servantMaxPoints,
    'shopMapping': shopMapping,
    'shopRatio': shopRatio,
    'reminderHours': reminderHours,
  };

  factory FamilyGamiConfig.fromJson(Map<String, dynamic> j) => FamilyGamiConfig(
    familyId: _s(j, 'familyId'),
    enabled: _b(j, 'enabled', true),
    weekStartDay: _i(j, 'weekStartDay', DateTime.saturday).clamp(1, 7),
    categories: [for (final c in (j['categories'] as List? ?? const [])) GamiCategory.fromJson(Map<String, dynamic>.from(c as Map))],
    allowResubmit: _b(j, 'allowResubmit', true),
    servantMaxPoints: _i(j, 'servantMaxPoints', 300),
    shopMapping: _b(j, 'shopMapping'),
    shopRatio: _i(j, 'shopRatio', 1).clamp(1, 1000),
    reminderHours: _i(j, 'reminderHours', 24).clamp(1, 168),
  );
}

// ───────────────────────────── achievements

class Achievement {
  const Achievement({
    required this.id,
    required this.familyId,
    required this.nameAr,
    this.nameEn = '',
    this.descAr = '',
    this.descEn = '',
    this.kind = AchievementKind.badge,
    this.icon = 'emoji_events',
    this.image,
    this.color = 0xFFC9A24B,
    this.enabled = true,
  });

  final String id;
  final String familyId;
  final String nameAr;
  final String nameEn;
  final String descAr;
  final String descEn;
  final AchievementKind kind;

  /// Key of an icon in the UI's icon table (see `achievementIconOf`).
  final String icon;

  /// Custom artwork (asset path or URL), used by [AchievementKind.image].
  final String? image;
  final int color;
  final bool enabled;

  String name(bool ar) => ar ? (nameAr.isEmpty ? nameEn : nameAr) : (nameEn.isEmpty ? nameAr : nameEn);
  String desc(bool ar) => ar ? (descAr.isEmpty ? descEn : descAr) : (descEn.isEmpty ? descAr : descEn);

  Achievement copyWith({String? nameAr, String? nameEn, String? descAr, String? descEn, AchievementKind? kind, String? icon, String? image, int? color, bool? enabled}) => Achievement(
    id: id,
    familyId: familyId,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    kind: kind ?? this.kind,
    icon: icon ?? this.icon,
    image: image ?? this.image,
    color: color ?? this.color,
    enabled: enabled ?? this.enabled,
  );

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'nameAr': nameAr, 'nameEn': nameEn, 'descAr': descAr, 'descEn': descEn, 'kind': kind.name, 'icon': icon, 'image': image, 'color': color, 'enabled': enabled};
  factory Achievement.fromJson(Map<String, dynamic> j) => Achievement(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    nameAr: _s(j, 'nameAr'),
    nameEn: _s(j, 'nameEn'),
    descAr: _s(j, 'descAr'),
    descEn: _s(j, 'descEn'),
    kind: AchievementKind.parse(j['kind']),
    icon: _s(j, 'icon', 'emoji_events'),
    image: j['image'] as String?,
    color: _i(j, 'color', 0xFFC9A24B),
    enabled: _b(j, 'enabled', true),
  );
}

/// An achievement a student earned. `grantKey` makes granting idempotent.
class StudentAchievement {
  const StudentAchievement({required this.id, required this.familyId, required this.studentId, required this.achievementId, required this.at, this.sourceType = '', this.sourceId = '', this.grantKey = ''});

  final String id;
  final String familyId;
  final String studentId;
  final String achievementId;
  final DateTime at;

  /// `challenge`, `competition` or `manual`.
  final String sourceType;
  final String sourceId;
  final String grantKey;

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'studentId': studentId, 'achievementId': achievementId, 'at': _iso(at), 'sourceType': sourceType, 'sourceId': sourceId, 'grantKey': grantKey};
  factory StudentAchievement.fromJson(Map<String, dynamic> j) => StudentAchievement(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    studentId: _s(j, 'studentId'),
    achievementId: _s(j, 'achievementId'),
    at: _t(j, 'at') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    sourceType: _s(j, 'sourceType'),
    sourceId: _s(j, 'sourceId'),
    grantKey: _s(j, 'grantKey'),
  );
}

// ───────────────────────────── competition

class Competition {
  const Competition({
    required this.id,
    required this.familyId,
    required this.titleAr,
    this.titleEn = '',
    this.descAr = '',
    this.descEn = '',
    this.cover,
    this.scope = CompScope.family,
    this.groupIds = const [],
    this.stageIds = const [],
    this.familyIds = const [],
    this.managerIds = const [],
    required this.start,
    required this.end,
    this.status = GStatus.draft,
    this.scoring = Scoring.linked,
    this.autoEnroll = true,
    this.showLeaderboard = true,
    this.prizePoints = const [],
    this.achievementId,
    this.milestones = const [50, 100, 200, 300],
    this.createdBy = '',
    required this.createdAt,
    this.resultsPublishedAt,
  });

  final String id;

  /// Owner family, or [crossFamilyId] for an authorized cross-family competition.
  final String familyId;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final String? cover;
  final CompScope scope;

  /// Target groups ([CompScope.group] / [CompScope.groups]).
  final List<String> groupIds;

  /// Optional stage filter of a family-level competition (empty = every stage).
  final List<String> stageIds;

  /// Participating families of a cross-family competition.
  final List<String> familyIds;

  /// People (besides the admin) allowed to manage a cross-family competition.
  final List<String> managerIds;
  final DateTime start;
  final DateTime end;
  final GStatus status;
  final Scoring scoring;

  /// Every eligible student takes part; otherwise they join explicitly.
  final bool autoEnroll;
  final bool showLeaderboard;

  /// Bonus points for places 1, 2, 3… when the results are published.
  final List<int> prizePoints;

  /// Achievement for the winner (first place).
  final String? achievementId;

  /// Point thresholds shown as milestones on the competition map.
  final List<int> milestones;
  final String createdBy;
  final DateTime createdAt;
  final DateTime? resultsPublishedAt;

  bool get isCross => scope == CompScope.crossFamily;
  String title(bool ar) => ar ? (titleAr.isEmpty ? titleEn : titleAr) : (titleEn.isEmpty ? titleAr : titleEn);
  String desc(bool ar) => ar ? (descAr.isEmpty ? descEn : descAr) : (descEn.isEmpty ? descAr : descEn);

  ContentWindow get window => ContentWindow(startsAt: start, endsAt: end);

  /// The status the clock implies: a scheduled competition starts and an
  /// active one ends on time. Draft, paused, cancelled and archived never move.
  GStatus effectiveStatus(DateTime now) {
    if (status == GStatus.scheduled && !now.isBefore(start)) return now.isBefore(end) ? GStatus.active : GStatus.completed;
    if (status == GStatus.active && !now.isBefore(end)) return GStatus.completed;
    return status;
  }

  Competition copyWith({
    String? titleAr,
    String? titleEn,
    String? descAr,
    String? descEn,
    String? cover,
    CompScope? scope,
    List<String>? groupIds,
    List<String>? stageIds,
    List<String>? familyIds,
    List<String>? managerIds,
    DateTime? start,
    DateTime? end,
    GStatus? status,
    Scoring? scoring,
    bool? autoEnroll,
    bool? showLeaderboard,
    List<int>? prizePoints,
    String? achievementId,
    bool clearAchievement = false,
    List<int>? milestones,
    DateTime? resultsPublishedAt,
  }) => Competition(
    id: id,
    familyId: familyId,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    cover: cover ?? this.cover,
    scope: scope ?? this.scope,
    groupIds: groupIds ?? this.groupIds,
    stageIds: stageIds ?? this.stageIds,
    familyIds: familyIds ?? this.familyIds,
    managerIds: managerIds ?? this.managerIds,
    start: start ?? this.start,
    end: end ?? this.end,
    status: status ?? this.status,
    scoring: scoring ?? this.scoring,
    autoEnroll: autoEnroll ?? this.autoEnroll,
    showLeaderboard: showLeaderboard ?? this.showLeaderboard,
    prizePoints: prizePoints ?? this.prizePoints,
    achievementId: clearAchievement ? null : (achievementId ?? this.achievementId),
    milestones: milestones ?? this.milestones,
    createdBy: createdBy,
    createdAt: createdAt,
    resultsPublishedAt: resultsPublishedAt ?? this.resultsPublishedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'descAr': descAr,
    'descEn': descEn,
    'cover': cover,
    'scope': scope.name,
    'groupIds': groupIds,
    'stageIds': stageIds,
    'familyIds': familyIds,
    'managerIds': managerIds,
    'start': _iso(start),
    'end': _iso(end),
    'status': status.name,
    'scoring': scoring.name,
    'autoEnroll': autoEnroll,
    'showLeaderboard': showLeaderboard,
    'prizePoints': prizePoints,
    'achievementId': achievementId,
    'milestones': milestones,
    'createdBy': createdBy,
    'createdAt': _iso(createdAt),
    'resultsPublishedAt': _iso(resultsPublishedAt),
  };

  factory Competition.fromJson(Map<String, dynamic> j) => Competition(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    titleAr: _s(j, 'titleAr'),
    titleEn: _s(j, 'titleEn'),
    descAr: _s(j, 'descAr'),
    descEn: _s(j, 'descEn'),
    cover: j['cover'] as String?,
    scope: CompScope.parse(j['scope']),
    groupIds: _l(j, 'groupIds'),
    stageIds: _l(j, 'stageIds'),
    familyIds: _l(j, 'familyIds'),
    managerIds: _l(j, 'managerIds'),
    start: _t(j, 'start') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    end: _t(j, 'end') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    status: GStatus.parse(j['status']),
    scoring: Scoring.parse(j['scoring']),
    autoEnroll: _b(j, 'autoEnroll', true),
    showLeaderboard: _b(j, 'showLeaderboard', true),
    prizePoints: [for (final e in (j['prizePoints'] as List? ?? const [])) (e as num).toInt()],
    achievementId: j['achievementId'] as String?,
    milestones: [for (final e in (j['milestones'] as List? ?? const [50, 100, 200, 300])) (e as num).toInt()],
    createdBy: _s(j, 'createdBy'),
    createdAt: _t(j, 'createdAt') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    resultsPublishedAt: _t(j, 'resultsPublishedAt'),
  );
}

// ───────────────────────────── challenge

class Challenge {
  const Challenge({
    required this.id,
    required this.familyId,
    required this.titleAr,
    this.titleEn = '',
    this.descAr = '',
    this.descEn = '',
    this.cover,
    this.categoryId = '',
    this.groupIds = const [],
    this.studentIds = const [],
    this.competitionId,
    required this.start,
    required this.end,
    this.requirementsAr = '',
    this.requirementsEn = '',
    this.evidence = EvidenceKind.text,
    this.points = 0,
    this.shopPoints = 0,
    this.achievementId,
    this.maxParticipants = 0,
    this.approvalRequired = true,
    this.allowResubmit = true,
    this.status = GStatus.draft,
    this.createdBy = '',
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final String? cover;
  final String categoryId;

  /// Empty = the whole family; otherwise only students of these groups.
  final List<String> groupIds;

  /// Empty = every student of the groups; otherwise only these students
  /// (a servant's challenge is limited to the students assigned to them).
  final List<String> studentIds;
  final String? competitionId;
  final DateTime start;
  final DateTime end;
  final String requirementsAr;
  final String requirementsEn;
  final EvidenceKind evidence;
  final int points;

  /// Extra Shop currency, only when the manager sets it explicitly (and the
  /// family has the Shop wallet). 0 = none.
  final int shopPoints;
  final String? achievementId;

  /// 0 = unlimited.
  final int maxParticipants;
  final bool approvalRequired;
  final bool allowResubmit;
  final GStatus status;
  final String createdBy;
  final DateTime createdAt;

  bool get wholeFamily => groupIds.isEmpty;
  String title(bool ar) => ar ? (titleAr.isEmpty ? titleEn : titleAr) : (titleEn.isEmpty ? titleAr : titleEn);
  String desc(bool ar) => ar ? (descAr.isEmpty ? descEn : descAr) : (descEn.isEmpty ? descAr : descEn);
  String requirements(bool ar) => ar ? (requirementsAr.isEmpty ? requirementsEn : requirementsAr) : (requirementsEn.isEmpty ? requirementsAr : requirementsEn);

  GStatus effectiveStatus(DateTime now) {
    if (status == GStatus.scheduled && !now.isBefore(start)) return now.isBefore(end) ? GStatus.active : GStatus.expired;
    if (status == GStatus.active && !now.isBefore(end)) return GStatus.expired;
    return status;
  }

  Challenge copyWith({
    String? titleAr,
    String? titleEn,
    String? descAr,
    String? descEn,
    String? cover,
    String? categoryId,
    List<String>? groupIds,
    List<String>? studentIds,
    String? competitionId,
    bool clearCompetition = false,
    DateTime? start,
    DateTime? end,
    String? requirementsAr,
    String? requirementsEn,
    EvidenceKind? evidence,
    int? points,
    int? shopPoints,
    String? achievementId,
    bool clearAchievement = false,
    int? maxParticipants,
    bool? approvalRequired,
    bool? allowResubmit,
    GStatus? status,
  }) => Challenge(
    id: id,
    familyId: familyId,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    descAr: descAr ?? this.descAr,
    descEn: descEn ?? this.descEn,
    cover: cover ?? this.cover,
    categoryId: categoryId ?? this.categoryId,
    groupIds: groupIds ?? this.groupIds,
    studentIds: studentIds ?? this.studentIds,
    competitionId: clearCompetition ? null : (competitionId ?? this.competitionId),
    start: start ?? this.start,
    end: end ?? this.end,
    requirementsAr: requirementsAr ?? this.requirementsAr,
    requirementsEn: requirementsEn ?? this.requirementsEn,
    evidence: evidence ?? this.evidence,
    points: points ?? this.points,
    shopPoints: shopPoints ?? this.shopPoints,
    achievementId: clearAchievement ? null : (achievementId ?? this.achievementId),
    maxParticipants: maxParticipants ?? this.maxParticipants,
    approvalRequired: approvalRequired ?? this.approvalRequired,
    allowResubmit: allowResubmit ?? this.allowResubmit,
    status: status ?? this.status,
    createdBy: createdBy,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'descAr': descAr,
    'descEn': descEn,
    'cover': cover,
    'categoryId': categoryId,
    'groupIds': groupIds,
    if (studentIds.isNotEmpty) 'studentIds': studentIds,
    'competitionId': competitionId,
    'start': _iso(start),
    'end': _iso(end),
    'requirementsAr': requirementsAr,
    'requirementsEn': requirementsEn,
    'evidence': evidence.name,
    'points': points,
    'shopPoints': shopPoints,
    'achievementId': achievementId,
    'maxParticipants': maxParticipants,
    'approvalRequired': approvalRequired,
    'allowResubmit': allowResubmit,
    'status': status.name,
    'createdBy': createdBy,
    'createdAt': _iso(createdAt),
  };

  factory Challenge.fromJson(Map<String, dynamic> j) => Challenge(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    titleAr: _s(j, 'titleAr'),
    titleEn: _s(j, 'titleEn'),
    descAr: _s(j, 'descAr'),
    descEn: _s(j, 'descEn'),
    cover: j['cover'] as String?,
    categoryId: _s(j, 'categoryId'),
    groupIds: _l(j, 'groupIds'),
    studentIds: _l(j, 'studentIds'),
    competitionId: j['competitionId'] as String?,
    start: _t(j, 'start') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    end: _t(j, 'end') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    requirementsAr: _s(j, 'requirementsAr'),
    requirementsEn: _s(j, 'requirementsEn'),
    evidence: EvidenceKind.parse(j['evidence']),
    points: _i(j, 'points'),
    shopPoints: _i(j, 'shopPoints'),
    achievementId: j['achievementId'] as String?,
    maxParticipants: _i(j, 'maxParticipants'),
    approvalRequired: _b(j, 'approvalRequired', true),
    allowResubmit: _b(j, 'allowResubmit', true),
    status: GStatus.parse(j['status']),
    createdBy: _s(j, 'createdBy'),
    createdAt: _t(j, 'createdAt') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );
}

// ───────────────────────────── participation & submissions

class ChallengeParticipation {
  const ChallengeParticipation({required this.id, required this.familyId, required this.challengeId, required this.studentId, this.groupId = '', this.reviewerId = '', this.status = PartStatus.joined, required this.joinedAt, required this.updatedAt, this.attempts = 0});

  final String id;
  final String familyId;
  final String challengeId;
  final String studentId;
  final String groupId;

  /// The servant (or authorized reviewer) the submission goes to.
  final String reviewerId;
  final PartStatus status;
  final DateTime joinedAt;
  final DateTime updatedAt;
  final int attempts;

  ChallengeParticipation copyWith({PartStatus? status, DateTime? updatedAt, int? attempts, String? reviewerId}) => ChallengeParticipation(
    id: id,
    familyId: familyId,
    challengeId: challengeId,
    studentId: studentId,
    groupId: groupId,
    reviewerId: reviewerId ?? this.reviewerId,
    status: status ?? this.status,
    joinedAt: joinedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    attempts: attempts ?? this.attempts,
  );

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'challengeId': challengeId, 'studentId': studentId, 'groupId': groupId, 'reviewerId': reviewerId, 'status': status.name, 'joinedAt': _iso(joinedAt), 'updatedAt': _iso(updatedAt), 'attempts': attempts};
  factory ChallengeParticipation.fromJson(Map<String, dynamic> j) => ChallengeParticipation(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    challengeId: _s(j, 'challengeId'),
    studentId: _s(j, 'studentId'),
    groupId: _s(j, 'groupId'),
    reviewerId: _s(j, 'reviewerId'),
    status: PartStatus.parse(j['status']),
    joinedAt: _t(j, 'joinedAt') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    updatedAt: _t(j, 'updatedAt') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    attempts: _i(j, 'attempts'),
  );
}

/// One review decision. The list on a submission is append-only.
class ChallengeReview {
  const ChallengeReview({required this.id, required this.reviewerId, required this.approved, this.reason = '', required this.at, this.override = false});

  final String id;
  final String reviewerId;
  final bool approved;
  final String reason;
  final DateTime at;

  /// Decided by someone above the assigned reviewer.
  final bool override;

  Map<String, dynamic> toJson() => {'id': id, 'reviewerId': reviewerId, 'approved': approved, 'reason': reason, 'at': _iso(at), 'override': override};
  factory ChallengeReview.fromJson(Map<String, dynamic> j) => ChallengeReview(id: _s(j, 'id'), reviewerId: _s(j, 'reviewerId'), approved: _b(j, 'approved'), reason: _s(j, 'reason'), at: _t(j, 'at') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true), override: _b(j, 'override'));
}

class ChallengeSubmission {
  const ChallengeSubmission({
    required this.id,
    required this.familyId,
    required this.challengeId,
    required this.studentId,
    this.participationId = '',
    this.groupId = '',
    this.assignedReviewerId = '',
    this.note = '',
    this.noteEn = '',
    this.evidence = const [],
    this.status = SubStatus.submitted,
    required this.submittedAt,
    this.reviews = const [],
    this.awardTxId = '',
  });

  final String id;
  final String familyId;
  final String challengeId;
  final String studentId;
  final String participationId;
  final String groupId;
  final String assignedReviewerId;
  final String note;
  final String noteEn;

  /// Asset paths / URLs of the proof images.
  final List<String> evidence;
  final SubStatus status;
  final DateTime submittedAt;
  final List<ChallengeReview> reviews;

  /// The points transaction created by the approval (exactly one, ever).
  final String awardTxId;

  ChallengeReview? get lastReview => reviews.isEmpty ? null : reviews.last;

  ChallengeSubmission copyWith({SubStatus? status, List<ChallengeReview>? reviews, String? awardTxId}) => ChallengeSubmission(
    id: id,
    familyId: familyId,
    challengeId: challengeId,
    studentId: studentId,
    participationId: participationId,
    groupId: groupId,
    assignedReviewerId: assignedReviewerId,
    note: note,
    noteEn: noteEn,
    evidence: evidence,
    status: status ?? this.status,
    submittedAt: submittedAt,
    reviews: reviews ?? this.reviews,
    awardTxId: awardTxId ?? this.awardTxId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'challengeId': challengeId,
    'studentId': studentId,
    'participationId': participationId,
    'groupId': groupId,
    'assignedReviewerId': assignedReviewerId,
    'note': note,
    'noteEn': noteEn,
    'evidence': evidence,
    'status': status.name,
    'submittedAt': _iso(submittedAt),
    'reviews': [for (final r in reviews) r.toJson()],
    'awardTxId': awardTxId,
  };

  factory ChallengeSubmission.fromJson(Map<String, dynamic> j) => ChallengeSubmission(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    challengeId: _s(j, 'challengeId'),
    studentId: _s(j, 'studentId'),
    participationId: _s(j, 'participationId'),
    groupId: _s(j, 'groupId'),
    assignedReviewerId: _s(j, 'assignedReviewerId'),
    note: _s(j, 'note'),
    noteEn: _s(j, 'noteEn'),
    evidence: _l(j, 'evidence'),
    status: SubStatus.parse(j['status']),
    submittedAt: _t(j, 'submittedAt') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    reviews: [for (final r in (j['reviews'] as List? ?? const [])) ChallengeReview.fromJson(Map<String, dynamic>.from(r as Map))],
    awardTxId: _s(j, 'awardTxId'),
  );
}

// ───────────────────────────── points ledger

/// One line of the family's competition-points ledger. Append only: a
/// correction is a NEW line (`reversalOf` points to the corrected one).
class PointsTx {
  const PointsTx({
    required this.id,
    required this.familyId,
    required this.studentId,
    required this.amount,
    required this.reason,
    this.reasonEn = '',
    this.kind = PointsKind.manual,
    this.challengeId = '',
    this.competitionId = '',
    this.submissionId = '',
    this.issuerId = 'system',
    required this.at,
    this.before = 0,
    this.after = 0,
    this.key = '',
    this.reversalOf = '',
    this.shopCredited = 0,
  });

  final String id;
  final String familyId;
  final String studentId;
  final int amount;
  final String reason;
  final String reasonEn;
  final PointsKind kind;

  /// Locale-aware reason with fallback to the other language.
  String displayReason(bool ar) =>
      (ar ? reason : reasonEn).isNotEmpty ? (ar ? reason : reasonEn) : (ar ? reasonEn : reason);
  final String challengeId;
  final String competitionId;
  final String submissionId;

  /// The manager's user id, or `system`.
  final String issuerId;
  final DateTime at;

  /// Competition-score balance of the student before / after this line.
  final int before;
  final int after;

  /// Idempotency key: a second line with the same key is never written.
  final String key;
  final String reversalOf;

  /// Shop wallet points credited with this line (0 unless mapping is on).
  final int shopCredited;

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'studentId': studentId,
    'amount': amount,
    'reason': reason,
    'reasonEn': reasonEn,
    'kind': kind.name,
    'challengeId': challengeId,
    'competitionId': competitionId,
    'submissionId': submissionId,
    'issuerId': issuerId,
    'at': _iso(at),
    'before': before,
    'after': after,
    'key': key,
    'reversalOf': reversalOf,
    'shopCredited': shopCredited,
  };

  factory PointsTx.fromJson(Map<String, dynamic> j) => PointsTx(
    id: _s(j, 'id'),
    familyId: _s(j, 'familyId'),
    studentId: _s(j, 'studentId'),
    amount: _i(j, 'amount'),
    reason: _s(j, 'reason'),
    reasonEn: _s(j, 'reasonEn'),
    kind: PointsKind.parse(j['kind']),
    challengeId: _s(j, 'challengeId'),
    competitionId: _s(j, 'competitionId'),
    submissionId: _s(j, 'submissionId'),
    issuerId: _s(j, 'issuerId', 'system'),
    at: _t(j, 'at') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    before: _i(j, 'before'),
    after: _i(j, 'after'),
    key: _s(j, 'key'),
    reversalOf: _s(j, 'reversalOf'),
    shopCredited: _i(j, 'shopCredited'),
  );
}

class GamiAudit {
  const GamiAudit({required this.id, required this.at, required this.actorId, required this.familyId, required this.action, this.target = '', this.detail = ''});

  final String id;
  final DateTime at;
  final String actorId;
  final String familyId;
  final String action;
  final String target;
  final String detail;

  Map<String, dynamic> toJson() => {'id': id, 'at': _iso(at), 'actorId': actorId, 'familyId': familyId, 'action': action, 'target': target, 'detail': detail};
  factory GamiAudit.fromJson(Map<String, dynamic> j) => GamiAudit(id: _s(j, 'id'), at: _t(j, 'at') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true), actorId: _s(j, 'actorId'), familyId: _s(j, 'familyId'), action: _s(j, 'action'), target: _s(j, 'target'), detail: _s(j, 'detail'));
}

// ───────────────────────────── permissions

/// Granular actions of the `gamification` module (the permission editor
/// lists them from `ManagementCatalog`). Dotted names of the spec map to
/// `competitions.view` → `competitions_view`.
abstract final class GamiPerm {
  static const module = 'gamification';
  static const view = 'view';
  static const compView = 'competitions_view';
  static const compCreate = 'competitions_create';
  static const compEdit = 'competitions_edit';
  static const compDelete = 'competitions_delete';
  static const compPublish = 'competitions_publish';
  static const compScope = 'competitions_manage_scope';
  static const chView = 'challenges_view';
  static const chCreate = 'challenges_create';
  static const chEdit = 'challenges_edit';
  static const chDelete = 'challenges_delete';
  static const chReview = 'challenges_review_submissions';
  static const chApprove = 'challenges_approve';
  static const chReject = 'challenges_reject';
  static const chOverride = 'challenges_override';
  static const achView = 'achievements_view';
  static const achManage = 'achievements_manage';
  static const lbGroup = 'leaderboards_view_group';
  static const lbFamily = 'leaderboards_view_family';
  static const lbGlobal = 'leaderboards_view_global';
  static const ptsView = 'points_view';
  static const ptsDistribute = 'points_distribute';
  static const ptsAdjust = 'points_adjust';
  static const analytics = 'analytics_view';
  static const settings = 'settings_manage';
  static const crossFamily = 'cross_family_manage';

  static const all = [
    view, compView, compCreate, compEdit, compDelete, compPublish, compScope, chView, chCreate, chEdit, chDelete, chReview, chApprove, chReject, chOverride, achView, achManage, lbGroup, lbFamily, lbGlobal,
    ptsView, ptsDistribute, ptsAdjust, analytics, settings, crossFamily,
  ];

  // Secretary: everything in HER family except the global board and cross-family.
  static final _secretary = {...all}..removeAll([lbGlobal, crossFamily]);
  static const _assistant = {view, compView, compCreate, compEdit, compPublish, chView, chCreate, chEdit, chReview, chApprove, chReject, achView, lbGroup, lbFamily, ptsView, analytics};
  static const _servant = {view, compView, compCreate, compEdit, compPublish, chView, chCreate, chEdit, chReview, chApprove, chReject, achView, lbGroup, ptsView};

  static bool defaultAllows(String roleId, String action) => switch (roleId) {
    'admin' => true,
    'secretary' => _secretary.contains(action),
    'assistant_secretary' || 'assistantSecretary' => _assistant.contains(action),
    'servant' => _servant.contains(action),
    _ => false,
  };
}
