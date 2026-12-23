import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Pure rules of "My Account" (student profile). No Flutter, no storage.
///
/// What a Student's My Account page shows, in which order, which fields the
/// student may edit and which are protected is decided per FAMILY by a
/// [ProfileLayout] (draft + published). Nothing here is hardcoded in widgets.

bool _b(Object? v, bool d) => v is bool ? v : d;
String _s(Object? v) => v == null ? '' : '$v';
int _i(Object? v, [int d = 0]) => v is num ? v.toInt() : (int.tryParse(_s(v)) ?? d);
DateTime? _d(Object? v) => v == null ? null : DateTime.tryParse('$v')?.toUtc();

// ───────────────────────────── sections

enum ProfileSection {
  basicInfo('basicInformation'),
  attendance('attendance'),
  wallet('walletBalance'),
  achievements('achievements'),
  confession('confessionInformation'),
  talents('talents'),
  friends('friends'),
  offers('offers');

  const ProfileSection(this.id);

  final String id;

  static ProfileSection? parse(Object? v) {
    for (final s in values) {
      if (s.id == '$v' || s.name == '$v') return s;
    }
    return null;
  }
}

/// Fields of the "Basic information" card (each can be shown or hidden).
const basicFieldIds = ['fullName', 'birthDate', 'stage', 'group', 'family'];

/// Fields a student can edit on their own account.
abstract final class AccountField {
  static const picture = 'picture';
  static const bio = 'bio';
  static const fullName = 'fullName';
  static const birthDate = 'birthDate';
  static const confessionFather = 'confessionFather';
  static const confessionChurch = 'confessionChurch';
  static const talents = 'talents';

  /// Additive English copies of the editable free-text fields.
  static const bioEn = 'bioEn';
  static const confessionFatherEn = 'confessionFatherEn';
  static const confessionChurchEn = 'confessionChurchEn';
  static const english = {bioEn, confessionFatherEn, confessionChurchEn};

  /// Allowed by default for every student.
  static const defaults = {picture, bio, fullName, birthDate, confessionFather, confessionChurch};

  /// Every field that can ever be edited by the student.
  static const all = {...defaults, talents, ...english};

  /// Fields a student can NEVER change, whatever a request says.
  static const protectedKeys = {
    'familyId', 'family', 'gradeId', 'stage', 'classId', 'group', 'groupId', 'servantId', 'servant', 'role', 'permissions',
    'attendance', 'balance', 'wallet', 'points', 'transactions', 'achievements', 'churchId', 'id', 'userId', 'phone',
    'guardian', 'publishing', 'communityCanPublish', 'reelsCanPublish',
  };
}

class SectionCfg {
  const SectionCfg(this.section, {this.visible = true});

  final ProfileSection section;
  final bool visible;

  SectionCfg copyWith({bool? visible}) => SectionCfg(section, visible: visible ?? this.visible);

  Map<String, dynamic> toJson() => {'id': section.id, 'visible': visible};
}

enum LayoutStatus {
  draft,
  published;

  static LayoutStatus parse(Object? v) => v == 'published' ? published : draft;
}

class Talent {
  const Talent({required this.id, this.nameAr = '', this.nameEn = '', this.emoji = '', this.active = true});

  final String id;
  final String nameAr;
  final String nameEn;
  final String emoji;
  final bool active;

  String name(bool ar) => (ar ? nameAr : nameEn).isNotEmpty ? (ar ? nameAr : nameEn) : (ar ? nameEn : nameAr);
  String label(bool ar) => '${name(ar)}${emoji.isEmpty ? '' : ' $emoji'}';

  factory Talent.fromJson(Map<String, dynamic> j) => Talent(id: _s(j['id']), nameAr: _s(j['nameAr']), nameEn: _s(j['nameEn']), emoji: _s(j['emoji']), active: _b(j['active'], true));

  Map<String, dynamic> toJson() => {'id': id, 'nameAr': nameAr, 'nameEn': nameEn, 'emoji': emoji, 'active': active};
}

/// Broad default hobby/talent catalog; family-specific options are merged in.
const defaultTalents = [
  Talent(id: 'singing', nameAr: 'غناء', nameEn: 'Singing', emoji: '🎤'),
  Talent(id: 'drawing', nameAr: 'رسم', nameEn: 'Drawing', emoji: '🎨'),
  Talent(id: 'music', nameAr: 'موسيقى', nameEn: 'Music', emoji: '🎵'),
  Talent(id: 'sports', nameAr: 'رياضة', nameEn: 'Sports', emoji: '🏅'),
  Talent(id: 'acting', nameAr: 'تمثيل', nameEn: 'Acting', emoji: '🎭'),
  Talent(id: 'technology', nameAr: 'تكنولوجيا', nameEn: 'Technology', emoji: '💻'),
  Talent(id: 'reading', nameAr: 'قراءة', nameEn: 'Reading', emoji: '📚'),
  Talent(id: 'writing', nameAr: 'كتابة', nameEn: 'Writing', emoji: '✍️'),
  Talent(id: 'photography', nameAr: 'تصوير', nameEn: 'Photography', emoji: '📸'),
  Talent(id: 'programming', nameAr: 'برمجة', nameEn: 'Programming', emoji: '🧑‍💻'),
  Talent(id: 'recitation', nameAr: 'ترتيل', nameEn: 'Recitation', emoji: '🎶'),
  Talent(id: 'crafts', nameAr: 'أشغال يدوية', nameEn: 'Crafts', emoji: '🧶'),
  Talent(id: 'dancing', nameAr: 'رقص', nameEn: 'Dancing', emoji: '💃'),
  Talent(id: 'cooking', nameAr: 'طبخ', nameEn: 'Cooking', emoji: '🍳'),
  Talent(id: 'chess', nameAr: 'شطرنج', nameEn: 'Chess', emoji: '♟️'),
  Talent(id: 'languages', nameAr: 'تعلم اللغات', nameEn: 'Languages', emoji: '🌍'),
  Talent(id: 'science', nameAr: 'علوم', nameEn: 'Science', emoji: '🔬'),
  Talent(id: 'design', nameAr: 'تصميم', nameEn: 'Design', emoji: '🖌️'),
  Talent(id: 'volunteering', nameAr: 'خدمة وتطوع', nameEn: 'Volunteering', emoji: '🤝'),
  Talent(id: 'public_speaking', nameAr: 'إلقاء', nameEn: 'Public speaking', emoji: '🎙️'),
  Talent(id: 'football', nameAr: 'كرة القدم', nameEn: 'Football', emoji: '⚽'),
  Talent(id: 'basketball', nameAr: 'كرة السلة', nameEn: 'Basketball', emoji: '🏀'),
  Talent(id: 'swimming', nameAr: 'سباحة', nameEn: 'Swimming', emoji: '🏊'),
  Talent(id: 'cycling', nameAr: 'ركوب الدراجات', nameEn: 'Cycling', emoji: '🚴'),
  Talent(id: 'running', nameAr: 'جري', nameEn: 'Running', emoji: '🏃'),
  Talent(id: 'gardening', nameAr: 'زراعة', nameEn: 'Gardening', emoji: '🌱'),
  Talent(id: 'storytelling', nameAr: 'حكي القصص', nameEn: 'Storytelling', emoji: '📖'),
  Talent(id: 'instruments', nameAr: 'عزف الآلات', nameEn: 'Playing instruments', emoji: '🎸'),
  Talent(id: 'gaming', nameAr: 'ألعاب إلكترونية', nameEn: 'Gaming', emoji: '🎮'),
  Talent(id: 'robotics', nameAr: 'روبوتات', nameEn: 'Robotics', emoji: '🤖'),
  Talent(id: 'fashion', nameAr: 'أزياء', nameEn: 'Fashion', emoji: '👗'),
  Talent(id: 'makeup', nameAr: 'تجميل', nameEn: 'Makeup', emoji: '💄'),
  Talent(id: 'first_aid', nameAr: 'إسعافات أولية', nameEn: 'First aid', emoji: '🩹'),
  Talent(id: 'baking', nameAr: 'خبز وحلويات', nameEn: 'Baking', emoji: '🧁'),
  Talent(id: 'hiking', nameAr: 'رحلات ومشي', nameEn: 'Hiking', emoji: '🥾'),
];

/// One family's My Account configuration (one draft and one published copy).
class ProfileLayout {
  const ProfileLayout({
    required this.familyId,
    this.sections = const [],
    this.status = LayoutStatus.published,
    this.bioMaxLength = 150,
    this.walletTransactions = false,
    this.visibleBasicFields = const {'fullName', 'birthDate', 'stage', 'group', 'family'},
    this.editable = AccountField.defaults,
    this.talents = defaultTalents,
    this.publishedAt,
    this.updatedBy = '',
    this.version = 0,
  });

  final String familyId;

  /// In display order. A section missing here is treated as hidden.
  final List<SectionCfg> sections;
  final LayoutStatus status;
  final int bioMaxLength;
  final bool walletTransactions;
  final Set<String> visibleBasicFields;

  /// Fields the student may edit in this family (subset of [AccountField.all]).
  final Set<String> editable;
  final List<Talent> talents;
  final DateTime? publishedAt;
  final String updatedBy;
  final int version;

  /// The built-in layout used when a family configured nothing.
  factory ProfileLayout.defaults(String familyId) => ProfileLayout(
    familyId: familyId,
    sections: [for (final s in ProfileSection.values) SectionCfg(s, visible: s != ProfileSection.offers && s != ProfileSection.confession)],
  );

  /// Visible sections, in the configured order.
  List<ProfileSection> get visibleSections => [for (final c in sections) if (c.visible) c.section];

  bool shows(ProfileSection s) => sections.any((c) => c.section == s && c.visible);

  bool canEdit(String field) => editable.contains(field);

  /// Missing sections are appended (hidden) so a new section never disappears from the admin screen.
  List<SectionCfg> get completeSections => [
    ...sections,
    for (final s in ProfileSection.values) if (!sections.any((c) => c.section == s)) SectionCfg(s, visible: false),
  ];

  ProfileLayout copyWith({
    List<SectionCfg>? sections,
    LayoutStatus? status,
    int? bioMaxLength,
    bool? walletTransactions,
    Set<String>? visibleBasicFields,
    Set<String>? editable,
    List<Talent>? talents,
    DateTime? publishedAt,
    String? updatedBy,
    int? version,
  }) => ProfileLayout(
    familyId: familyId,
    sections: sections ?? this.sections,
    status: status ?? this.status,
    bioMaxLength: bioMaxLength ?? this.bioMaxLength,
    walletTransactions: walletTransactions ?? this.walletTransactions,
    visibleBasicFields: visibleBasicFields ?? this.visibleBasicFields,
    editable: editable ?? this.editable,
    talents: talents ?? this.talents,
    publishedAt: publishedAt ?? this.publishedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    version: version ?? this.version,
  );

  String? validate() {
    if (familyId.isEmpty) return 'acct.v.family';
    if (bioMaxLength < 20 || bioMaxLength > 500) return 'acct.v.bioMax';
    if (sections.map((c) => c.section).toSet().length != sections.length) return 'acct.v.sections';
    if (talents.any((t) => t.id.isEmpty || (t.nameAr.trim().isEmpty && t.nameEn.trim().isEmpty))) return 'acct.v.talent';
    return null;
  }

  factory ProfileLayout.fromJson(Map<String, dynamic> j, {bool mergeCatalog = true}) {
    final secs = <SectionCfg>[];
    for (final e in (j['sections'] as List? ?? const [])) {
      if (e is Map) {
        final s = ProfileSection.parse(e['id']);
        if (s != null && !secs.any((c) => c.section == s)) secs.add(SectionCfg(s, visible: _b(e['visible'], true)));
      }
    }
    final talents = [for (final t in (j['talents'] as List? ?? const [])) if (t is Map) Talent.fromJson(Map<String, dynamic>.from(t))];
    final talentCatalog = <String, Talent>{for (final t in defaultTalents) t.id: t, for (final t in talents) t.id: t};
    final resolvedTalents = !mergeCatalog && talents.isNotEmpty ? talents : talentCatalog.values.toList();
    return ProfileLayout(
      familyId: _s(j['familyId']),
      sections: secs,
      status: LayoutStatus.parse(j['status']),
      bioMaxLength: _i(j['bioMaxLength'], 150),
      walletTransactions: _b(j['walletTransactions'], false),
      visibleBasicFields: {for (final e in (j['basicFields'] as List? ?? basicFieldIds)) '$e'},
      editable: {for (final e in (j['editable'] as List? ?? AccountField.defaults.toList())) '$e'}.intersection(AccountField.all),
      talents: resolvedTalents,
      publishedAt: _d(j['publishedAt']),
      updatedBy: _s(j['updatedBy']),
      version: _i(j['version']),
    );
  }

  Map<String, dynamic> toJson() => {
    'familyId': familyId,
    'status': status.name,
    'sections': [for (final c in sections) c.toJson()],
    'bioMaxLength': bioMaxLength,
    'walletTransactions': walletTransactions,
    'basicFields': visibleBasicFields.toList(),
    'editable': editable.toList(),
    'talents': [for (final t in talents) t.toJson()],
    'publishedAt': publishedAt?.toIso8601String(),
    'updatedBy': updatedBy,
    'version': version,
  };
}

// ───────────────────────────── permissions (staff side)

/// Module `profile_layout`: who may configure a family's My Account page.
/// Students' own rights (`profile.*`, `friends.*`) are family switches in the
/// layout (`editable`, section visibility), not role grants.
abstract final class ProfileLayoutPerm {
  static const module = 'profile_layout';
  static const view = 'view';
  static const manage = 'manage';
  static const publish = 'publish';
  static const preview = 'preview';
  static const manageFamily = 'manage_family_configuration';

  static const all = [view, manage, publish, preview, manageFamily];

  /// Admin and Secretary by default; everybody else only when the Admin grants it.
  static bool defaultAllows(UserRole role, String action) => switch (role) {
    UserRole.admin => true,
    UserRole.secretary => action != manageFamily,
    _ => false,
  };
}

// ───────────────────────────── edit rules

/// Validates a student's profile edit. `changes` is exactly what the screen
/// (or an API caller) sent, so a manipulated request is judged here too.
abstract final class ProfileEditRules {
  /// `null` when allowed, otherwise a translation key.
  static String? validate(Map<String, Object?> changes, ProfileLayout layout, {DateTime? now}) {
    if (changes.isEmpty) return 'acct.err.nothing';
    for (final k in changes.keys) {
      if (AccountField.protectedKeys.contains(k) || !AccountField.all.contains(k)) return 'acct.err.protected';
      if (!layout.canEdit(k)) return 'acct.err.disabled';
    }
    final name = changes[AccountField.fullName];
    if (changes.containsKey(AccountField.fullName)) {
      final n = '${name ?? ''}'.trim();
      if (n.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length < 2) return 'acct.v.name';
      if (n.length > 60) return 'acct.v.nameLong';
    }
    if (changes.containsKey(AccountField.bio)) {
      if ('${changes[AccountField.bio] ?? ''}'.trim().length > layout.bioMaxLength) return 'acct.v.bioLong';
    }
    if (changes.containsKey(AccountField.bioEn)) {
      if ('${changes[AccountField.bioEn] ?? ''}'.trim().length > layout.bioMaxLength) return 'acct.v.bioLong';
    }
    if (changes.containsKey(AccountField.birthDate) && changes[AccountField.birthDate] != null) {
      final d = DateTime.tryParse('${changes[AccountField.birthDate]}');
      final today = now ?? DateTime.now();
      if (d == null || d.isAfter(today) || d.year < today.year - 40) return 'acct.v.birth';
    }
    for (final f in [AccountField.confessionFather, AccountField.confessionChurch, AccountField.confessionFatherEn, AccountField.confessionChurchEn]) {
      if (changes.containsKey(f) && '${changes[f] ?? ''}'.trim().length > 60) return 'acct.v.tooLong';
    }
    if (changes.containsKey(AccountField.talents)) {
      final v = changes[AccountField.talents];
      if (v is! List) return 'acct.v.talent';
      final ok = {for (final t in layout.talents) if (t.active) t.id};
      if (v.any((e) => !ok.contains('$e'))) return 'acct.v.talent';
    }
    return null;
  }
}

// ───────────────────────────── friends

enum FriendshipStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  removed;

  static FriendshipStatus parse(Object? v) => values.firstWhere((e) => e.name == '$v', orElse: () => pending);
}

/// The relation between two students as the UI needs it
/// (not friends, sent, received, friends; rejected / cancelled are history).
enum FriendRelation { notFriends, requestSent, requestReceived, friends, requestRejected, requestCancelled }

class Friendship {
  const Friendship({required this.id, required this.requesterId, required this.receiverId, required this.status, required this.createdAt, required this.updatedAt});

  final String id;
  final String requesterId;
  final String receiverId;
  final FriendshipStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool involves(String a, String b) => (requesterId == a && receiverId == b) || (requesterId == b && receiverId == a);

  Friendship copyWith({FriendshipStatus? status, DateTime? updatedAt}) => Friendship(id: id, requesterId: requesterId, receiverId: receiverId, status: status ?? this.status, createdAt: createdAt, updatedAt: updatedAt ?? this.updatedAt);

  factory Friendship.fromJson(Map<String, dynamic> j) => Friendship(
    id: _s(j['id']),
    requesterId: _s(j['requesterId']),
    receiverId: _s(j['receiverId']),
    status: FriendshipStatus.parse(j['status']),
    createdAt: _d(j['createdAt']) ?? DateTime.utc(2026),
    updatedAt: _d(j['updatedAt']) ?? DateTime.utc(2026),
  );

  Map<String, dynamic> toJson() => {'id': id, 'requesterId': requesterId, 'receiverId': receiverId, 'status': status.name, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String()};
}

abstract final class FriendRules {
  /// Newest record between two students (a re-request after a rejection makes a new record).
  static Friendship? between(Iterable<Friendship> all, String a, String b) {
    Friendship? best;
    for (final f in all) {
      if (f.involves(a, b) && (best == null || f.updatedAt.isAfter(best.updatedAt) || (f.updatedAt == best.updatedAt && f.createdAt.isAfter(best.createdAt)))) best = f;
    }
    return best;
  }

  static FriendRelation relation(Iterable<Friendship> all, String viewer, String other) {
    final f = between(all, viewer, other);
    if (f == null) return FriendRelation.notFriends;
    return switch (f.status) {
      FriendshipStatus.accepted => FriendRelation.friends,
      FriendshipStatus.pending => f.requesterId == viewer ? FriendRelation.requestSent : FriendRelation.requestReceived,
      FriendshipStatus.rejected => FriendRelation.requestRejected,
      FriendshipStatus.cancelled => FriendRelation.requestCancelled,
      FriendshipStatus.removed => FriendRelation.notFriends,
    };
  }

  static Set<String> friendsOf(Iterable<Friendship> all, String id) => {
    for (final f in all)
      if (f.status == FriendshipStatus.accepted && (f.requesterId == id || f.receiverId == id)) f.requesterId == id ? f.receiverId : f.requesterId,
  };

  /// Students both are friends with.
  static Set<String> mutual(Iterable<Friendship> all, String a, String b) => friendsOf(all, a).intersection(friendsOf(all, b))..remove(a)..remove(b);

  /// Who a student may discover or befriend: another student of the SAME family.
  static bool eligible({required String viewerId, required String viewerFamily, required String targetId, required String targetFamily, required bool targetIsStudent}) =>
      targetIsStudent && viewerId != targetId && viewerFamily.isNotEmpty && viewerFamily == targetFamily;

  /// A request can start from "not friends", "rejected", "cancelled" (or after removal); never twice.
  static bool canRequest(FriendRelation r) => r == FriendRelation.notFriends || r == FriendRelation.requestRejected || r == FriendRelation.requestCancelled;
}

// ───────────────────────────── publishing audit

/// One change of a student's publishing permission.
class PublishAuditEntry {
  const PublishAuditEntry({required this.id, required this.studentId, required this.familyId, required this.permission, required this.previous, required this.next, required this.byId, required this.scope, required this.at});

  final String id;

  /// A student id, or `*` for the family default.
  final String studentId;
  final String familyId;

  /// `community`, `reels` or `profileContent`.
  final String permission;
  final bool previous;
  final bool next;
  final String byId;

  /// `family`, `student` (organizational scope the manager acted in).
  final String scope;
  final DateTime at;

  factory PublishAuditEntry.fromJson(Map<String, dynamic> j) => PublishAuditEntry(
    id: _s(j['id']),
    studentId: _s(j['studentId']),
    familyId: _s(j['familyId']),
    permission: _s(j['permission']),
    previous: _b(j['previous'], false),
    next: _b(j['next'], false),
    byId: _s(j['byId']),
    scope: _s(j['scope']),
    at: _d(j['at']) ?? DateTime.utc(2026),
  );

  Map<String, dynamic> toJson() => {'id': id, 'studentId': studentId, 'familyId': familyId, 'permission': permission, 'previous': previous, 'next': next, 'byId': byId, 'scope': scope, 'at': at.toIso8601String()};
}
