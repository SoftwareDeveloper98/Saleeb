/// Pure rules of Community + Reels interactions: who may publish, which
/// predefined comments a student may pick, reactions, saved items.
/// No Flutter imports, so all of it is unit-testable and can move to a
/// backend unchanged.
///
/// Every record carries a `familyId`. A student's comment is always a
/// reference to a configured template plus a text SNAPSHOT: students never
/// send text of their own.
library;

import 'package:saleeb_app/features/auth/domain/entities/app_user.dart' show UserRole;

String _s(Object? v, [String d = '']) => v == null ? d : '$v';
int _i(Object? v, [int d = 0]) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? d;
bool _b(Object? v, [bool d = false]) => v is bool ? v : d;
DateTime? _dt(Object? v) => v == null ? null : DateTime.tryParse('$v')?.toUtc();

/// What a piece of content is. The same interaction engine serves both.
enum ContentKind {
  community('community'),
  reel('reel');

  const ContentKind(this.id);
  final String id;

  static ContentKind parse(Object? v) => ContentKind.values.firstWhere((e) => e.id == '$v', orElse: () => ContentKind.community);
}

/// Where a comment category / template is offered.
enum CommentScope {
  both,
  community,
  reels;

  static CommentScope parse(Object? v) => CommentScope.values.firstWhere((e) => e.name == '$v', orElse: () => CommentScope.both);

  bool includes(ContentKind k) => this == CommentScope.both || (this == CommentScope.community && k == ContentKind.community) || (this == CommentScope.reels && k == ContentKind.reel);
}

// ───────────────────────────── permissions

/// Module `community` (Community + Reels share one module: they share the
/// comment engine). One action per capability; nothing implies another.
abstract final class CommunityPerm {
  static const module = 'community';
  static const view = 'view';
  static const create = 'create';
  static const publish = 'publish';
  static const editOwn = 'edit_own';
  static const editAny = 'edit_any';
  static const deleteOwn = 'delete_own';
  static const deleteAny = 'delete_any';
  static const manageComments = 'manage_comments';
  static const manageCategories = 'manage_comment_categories';
  static const manageTemplates = 'manage_comment_templates';
  static const reelsCreate = 'reels_create';
  static const reelsPublish = 'reels_publish';
  static const reelsEditOwn = 'reels_edit_own';
  static const reelsEditAny = 'reels_edit_any';
  static const reelsDeleteOwn = 'reels_delete_own';
  static const reelsDeleteAny = 'reels_delete_any';
  static const reelsManageComments = 'reels_manage_comments';
  static const studentsCommunityCreate = 'students_community_create';
  static const studentsReelsCreate = 'students_reels_create';
  static const manageSettings = 'manage_settings';

  static const all = [
    view, create, publish, editOwn, editAny, deleteOwn, deleteAny, manageComments, manageCategories, manageTemplates,
    reelsCreate, reelsPublish, reelsEditOwn, reelsEditAny, reelsDeleteOwn, reelsDeleteAny, reelsManageComments,
    studentsCommunityCreate, studentsReelsCreate, manageSettings,
  ];

  static const _own = {view, create, publish, editOwn, deleteOwn, reelsCreate, reelsPublish, reelsEditOwn, reelsDeleteOwn};
  static const _servantStudents = {studentsCommunityCreate, studentsReelsCreate};
  static const _assistant = {..._own, studentsCommunityCreate, studentsReelsCreate};

  /// Defaults only apply when the admin granted / denied nothing explicitly.
  /// Servants may publish their own content but manage nothing about students
  /// or comment templates unless they were explicitly granted it.
  static bool defaultAllows(UserRole role, String action) => switch (role) {
    UserRole.admin => true,
    UserRole.secretary => true,
    UserRole.assistantSecretary => _assistant.contains(action),
    // Servants may enable students they are assigned to, but only while the
    // family lets the Servant role grant publishing (InteractionSettings.grantRoles).
    UserRole.servant => _own.contains(action) || _servantStudents.contains(action),
    UserRole.student => false,
  };
}

// ───────────────────────────── student publishing

/// "May this student publish?" Per student, or `*` = the family default.
/// Community and Reels are two separate switches; both default to OFF.
class StudentPublishGrant {
  const StudentPublishGrant({required this.id, required this.familyId, required this.studentId, this.community = false, this.reels = false, this.profileContent = false, this.grantedBy = '', this.updatedAt});

  static const familyDefault = '*';

  final String id;
  final String familyId;
  final String studentId;
  final bool community;
  final bool reels;

  /// Public photos/videos on the profile (not the profile picture or the bio).
  final bool profileContent;
  final String grantedBy;
  final DateTime? updatedAt;

  bool get isFamilyDefault => studentId == familyDefault;

  StudentPublishGrant copyWith({bool? community, bool? reels, bool? profileContent, String? grantedBy, DateTime? updatedAt}) => StudentPublishGrant(
    id: id,
    familyId: familyId,
    studentId: studentId,
    community: community ?? this.community,
    reels: reels ?? this.reels,
    profileContent: profileContent ?? this.profileContent,
    grantedBy: grantedBy ?? this.grantedBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory StudentPublishGrant.fromJson(Map<String, dynamic> j) => StudentPublishGrant(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    studentId: _s(j['studentId']),
    community: _b(j['communityCanPublish']),
    reels: _b(j['reelsCanPublish']),
    profileContent: _b(j['profileContentCanUpload']),
    grantedBy: _s(j['grantedBy']),
    updatedAt: _dt(j['updatedAt']),
  );

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'studentId': studentId, 'communityCanPublish': community, 'reelsCanPublish': reels, 'profileContentCanUpload': profileContent, 'grantedBy': grantedBy, 'updatedAt': updatedAt?.toIso8601String()};
}

abstract final class PublishRules {
  /// A student record for that student wins over the family default; with
  /// neither the answer is NO. Each kind is read on its own.
  static bool studentMay(ContentKind kind, Iterable<StudentPublishGrant> grants, String studentId, String familyId) {
    StudentPublishGrant? own;
    StudentPublishGrant? fam;
    for (final g in grants) {
      if (g.familyId != familyId) continue;
      if (g.studentId == studentId) own = g;
      if (g.isFamilyDefault) fam = g;
    }
    final g = own ?? fam;
    if (g == null) return false;
    return kind == ContentKind.community ? g.community : g.reels;
  }

  /// Public profile photos/videos (never the avatar or bio). Off unless granted.
  static bool studentMayProfileContent(Iterable<StudentPublishGrant> grants, String studentId, String familyId) {
    StudentPublishGrant? own;
    StudentPublishGrant? fam;
    for (final g in grants) {
      if (g.familyId != familyId) continue;
      if (g.studentId == studentId) own = g;
      if (g.isFamilyDefault) fam = g;
    }
    return (own ?? fam)?.profileContent ?? false;
  }
}

// ───────────────────────────── reactions + interaction settings

class ReactionDef {
  const ReactionDef({required this.id, required this.emoji, this.nameAr = '', this.nameEn = '', this.active = true, this.order = 0});

  final String id;
  final String emoji;
  final String nameAr;
  final String nameEn;
  final bool active;
  final int order;

  String name(bool ar) => (ar ? nameAr : nameEn).isNotEmpty ? (ar ? nameAr : nameEn) : (ar ? nameEn : nameAr);

  ReactionDef copyWith({String? emoji, String? nameAr, String? nameEn, bool? active, int? order}) => ReactionDef(id: id, emoji: emoji ?? this.emoji, nameAr: nameAr ?? this.nameAr, nameEn: nameEn ?? this.nameEn, active: active ?? this.active, order: order ?? this.order);

  factory ReactionDef.fromJson(Map<String, dynamic> j) => ReactionDef(id: _s(j['id']), emoji: _s(j['emoji']), nameAr: _s(j['nameAr']), nameEn: _s(j['nameEn']), active: _b(j['active'], true), order: _i(j['order']));

  Map<String, dynamic> toJson() => {'id': id, 'emoji': emoji, 'nameAr': nameAr, 'nameEn': nameEn, 'active': active, 'order': order};
}

/// The default reaction catalog (ids are stable; emoji and names are editable).
const defaultReactions = [
  ReactionDef(id: 'like', emoji: '👍', nameAr: 'إعجاب', nameEn: 'Like', order: 0),
  ReactionDef(id: 'love', emoji: '❤️', nameAr: 'حب', nameEn: 'Love', order: 1),
  ReactionDef(id: 'happy', emoji: '😊', nameAr: 'فرحان', nameEn: 'Happy', order: 2),
  ReactionDef(id: 'laugh', emoji: '😂', nameAr: 'ضحك', nameEn: 'Laugh', order: 3),
  ReactionDef(id: 'sad', emoji: '😢', nameAr: 'زعلان', nameEn: 'Sad', order: 4),
  ReactionDef(id: 'angry', emoji: '😡', nameAr: 'غضبان', nameEn: 'Angry', order: 5),
  ReactionDef(id: 'pray', emoji: '🙏', nameAr: 'صلاة', nameEn: 'Pray', order: 6),
  ReactionDef(id: 'clap', emoji: '👏', nameAr: 'تشجيع', nameEn: 'Clap', order: 7),
];

/// What students may do with posts / reels in one family. Every switch is on
/// by default except publishing (which lives in [StudentPublishGrant]).
class InteractionSettings {
  const InteractionSettings({
    required this.familyId,
    this.communityReact = true,
    this.communityShare = true,
    this.communitySave = true,
    this.communityComment = true,
    this.reelsReact = true,
    this.reelsShare = true,
    this.reelsSave = true,
    this.reelsComment = true,
    this.reactions = defaultReactions,
    this.grantRoles = defaultGrantRoles,
  });

  /// Roles (besides the Admin, who always may) that can grant or revoke student publishing.
  static const defaultGrantRoles = {'secretary', 'assistant_secretary'};

  final String familyId;
  final Set<String> grantRoles;
  final bool communityReact;
  final bool communityShare;
  final bool communitySave;
  final bool communityComment;
  final bool reelsReact;
  final bool reelsShare;
  final bool reelsSave;
  final bool reelsComment;
  final List<ReactionDef> reactions;

  List<ReactionDef> get activeReactions => [for (final r in reactions) if (r.active) r]..sort((a, b) => a.order.compareTo(b.order));

  bool allows(ContentKind k, String what) {
    final c = k == ContentKind.community;
    return switch (what) {
      'react' => c ? communityReact : reelsReact,
      'share' => c ? communityShare : reelsShare,
      'save' => c ? communitySave : reelsSave,
      'comment' => c ? communityComment : reelsComment,
      _ => false,
    };
  }

  bool mayGrantPublishing(UserRole role) => role == UserRole.admin || (role != UserRole.student && grantRoles.contains(role.id));

  bool reactionAllowed(String id) => reactions.any((r) => r.id == id && r.active);

  InteractionSettings copyWith({bool? communityReact, bool? communityShare, bool? communitySave, bool? communityComment, bool? reelsReact, bool? reelsShare, bool? reelsSave, bool? reelsComment, List<ReactionDef>? reactions, Set<String>? grantRoles}) => InteractionSettings(
    familyId: familyId,
    communityReact: communityReact ?? this.communityReact,
    communityShare: communityShare ?? this.communityShare,
    communitySave: communitySave ?? this.communitySave,
    communityComment: communityComment ?? this.communityComment,
    reelsReact: reelsReact ?? this.reelsReact,
    reelsShare: reelsShare ?? this.reelsShare,
    reelsSave: reelsSave ?? this.reelsSave,
    reelsComment: reelsComment ?? this.reelsComment,
    reactions: reactions ?? this.reactions,
    grantRoles: grantRoles ?? this.grantRoles,
  );

  factory InteractionSettings.fromJson(Map<String, dynamic> j) => InteractionSettings(
    familyId: _s(j['familyId']),
    communityReact: _b(j['communityReact'], true),
    communityShare: _b(j['communityShare'], true),
    communitySave: _b(j['communitySave'], true),
    communityComment: _b(j['communityComment'], true),
    reelsReact: _b(j['reelsReact'], true),
    reelsShare: _b(j['reelsShare'], true),
    reelsSave: _b(j['reelsSave'], true),
    reelsComment: _b(j['reelsComment'], true),
    reactions: j['reactions'] is List ? [for (final r in j['reactions'] as List) ReactionDef.fromJson(Map<String, dynamic>.from(r as Map))] : defaultReactions,
    grantRoles: j['grantRoles'] is List ? {for (final e in j['grantRoles'] as List) '$e'} : defaultGrantRoles,
  );

  Map<String, dynamic> toJson() => {
    'familyId': familyId,
    'grantRoles': grantRoles.toList(),
    'communityReact': communityReact,
    'communityShare': communityShare,
    'communitySave': communitySave,
    'communityComment': communityComment,
    'reelsReact': reelsReact,
    'reelsShare': reelsShare,
    'reelsSave': reelsSave,
    'reelsComment': reelsComment,
    'reactions': [for (final r in reactions) r.toJson()],
  };
}

// ───────────────────────────── predefined comments

class CommentCategory {
  const CommentCategory({required this.id, required this.familyId, this.nameAr = '', this.nameEn = '', this.emoji = '', this.order = 0, this.active = true, this.scope = CommentScope.both});

  final String id;
  final String familyId;
  final String nameAr;
  final String nameEn;
  final String emoji;
  final int order;
  final bool active;
  final CommentScope scope;

  String name(bool ar) => (ar ? nameAr : nameEn).isNotEmpty ? (ar ? nameAr : nameEn) : (ar ? nameEn : nameAr);

  String? validate() {
    if (familyId.isEmpty) return 'comm.v.family';
    if (nameAr.trim().isEmpty && nameEn.trim().isEmpty) return 'comm.v.catName';
    if (nameAr.length > 40 || nameEn.length > 40) return 'comm.v.tooLong';
    return null;
  }

  CommentCategory copyWith({String? nameAr, String? nameEn, String? emoji, int? order, bool? active, CommentScope? scope}) => CommentCategory(
    id: id,
    familyId: familyId,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    emoji: emoji ?? this.emoji,
    order: order ?? this.order,
    active: active ?? this.active,
    scope: scope ?? this.scope,
  );

  factory CommentCategory.fromJson(Map<String, dynamic> j) => CommentCategory(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    nameAr: _s(j['nameAr']),
    nameEn: _s(j['nameEn']),
    emoji: _s(j['emoji']),
    order: _i(j['displayOrder']),
    active: _b(j['isActive'], true),
    scope: CommentScope.parse(j['availabilityScope']),
  );

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'nameAr': nameAr, 'nameEn': nameEn, 'emoji': emoji, 'displayOrder': order, 'isActive': active, 'availabilityScope': scope.name};
}

class PredefinedComment {
  const PredefinedComment({required this.id, required this.familyId, required this.categoryId, this.textAr = '', this.textEn = '', this.emoji = '', this.order = 0, this.active = true});

  final String id;
  final String familyId;
  final String categoryId;
  final String textAr;
  final String textEn;
  final String emoji;
  final int order;
  final bool active;

  String text(bool ar) => (ar ? textAr : textEn).isNotEmpty ? (ar ? textAr : textEn) : (ar ? textEn : textAr);

  /// The text exactly as configured (emoji appended when set), per language.
  String snapshot(bool ar) => [text(ar), if (emoji.isNotEmpty) emoji].join(' ').trim();

  String? validate() {
    if (familyId.isEmpty) return 'comm.v.family';
    if (categoryId.isEmpty) return 'comm.v.category';
    if (textAr.trim().isEmpty && textEn.trim().isEmpty) return 'comm.v.text';
    if (textAr.length > 160 || textEn.length > 160) return 'comm.v.tooLong';
    return null;
  }

  PredefinedComment copyWith({String? categoryId, String? textAr, String? textEn, String? emoji, int? order, bool? active}) => PredefinedComment(
    id: id,
    familyId: familyId,
    categoryId: categoryId ?? this.categoryId,
    textAr: textAr ?? this.textAr,
    textEn: textEn ?? this.textEn,
    emoji: emoji ?? this.emoji,
    order: order ?? this.order,
    active: active ?? this.active,
  );

  factory PredefinedComment.fromJson(Map<String, dynamic> j) => PredefinedComment(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    categoryId: _s(j['categoryId']),
    textAr: _s(j['textAr']),
    textEn: _s(j['textEn']),
    emoji: _s(j['emoji']),
    order: _i(j['displayOrder']),
    active: _b(j['isActive'], true),
  );

  Map<String, dynamic> toJson() => {'id': id, 'familyId': familyId, 'categoryId': categoryId, 'textAr': textAr, 'textEn': textEn, 'emoji': emoji, 'displayOrder': order, 'isActive': active};
}

/// A category with the templates a student can pick in it.
class CategoryChoices {
  const CategoryChoices(this.category, this.comments);

  final CommentCategory category;
  final List<PredefinedComment> comments;
}

/// A comment as published: the template id plus the text frozen at send time,
/// so editing or deleting the template later never changes history.
class ContentComment {
  const ContentComment({required this.id, required this.familyId, required this.kind, required this.contentId, required this.userId, required this.predefinedId, required this.textAr, required this.textEn, required this.createdAt, this.removed = false});

  final String id;
  final String familyId;
  final ContentKind kind;
  final String contentId;
  final String userId;
  final String predefinedId;
  final String textAr;
  final String textEn;
  final DateTime createdAt;
  final bool removed;

  String text(bool ar) => (ar ? textAr : textEn).isNotEmpty ? (ar ? textAr : textEn) : (ar ? textEn : textAr);

  ContentComment copyWith({bool? removed}) => ContentComment(id: id, familyId: familyId, kind: kind, contentId: contentId, userId: userId, predefinedId: predefinedId, textAr: textAr, textEn: textEn, createdAt: createdAt, removed: removed ?? this.removed);

  factory ContentComment.fromJson(Map<String, dynamic> j) => ContentComment(
    id: _s(j['id']),
    familyId: _s(j['familyId']),
    kind: ContentKind.parse(j['contentType']),
    contentId: _s(j['contentId']),
    userId: _s(j['userId']),
    predefinedId: _s(j['predefinedCommentId']),
    textAr: _s(j['textArSnapshot']),
    textEn: _s(j['textEnSnapshot']),
    createdAt: _dt(j['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    removed: _s(j['status']) == 'removed',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'familyId': familyId,
    'contentType': kind.id,
    'contentId': contentId,
    'userId': userId,
    'predefinedCommentId': predefinedId,
    'textArSnapshot': textAr,
    'textEnSnapshot': textEn,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'status': removed ? 'removed' : 'active',
  };
}

abstract final class CommentRules {
  /// What a student sees for [kind] in [familyId]: active categories offered
  /// there, each with its active templates, in the managers' order. A category
  /// with no active template is left out. Another family's records never appear.
  static List<CategoryChoices> choices(Iterable<CommentCategory> categories, Iterable<PredefinedComment> comments, ContentKind kind, String familyId) {
    final cats = [for (final c in categories) if (c.familyId == familyId && c.active && c.scope.includes(kind)) c]..sort((a, b) {
      final r = a.order.compareTo(b.order);
      return r != 0 ? r : a.id.compareTo(b.id);
    });
    final out = <CategoryChoices>[];
    for (final c in cats) {
      final list = [for (final p in comments) if (p.familyId == familyId && p.categoryId == c.id && p.active) p]..sort((a, b) {
        final r = a.order.compareTo(b.order);
        return r != 0 ? r : a.id.compareTo(b.id);
      });
      if (list.isNotEmpty) out.add(CategoryChoices(c, list));
    }
    return out;
  }

  /// The template a student asked for, only if it is offered right now for
  /// that kind in that family; otherwise `null` (and nothing is published).
  static PredefinedComment? resolve(String templateId, Iterable<CommentCategory> categories, Iterable<PredefinedComment> comments, ContentKind kind, String familyId) {
    for (final c in choices(categories, comments, kind, familyId)) {
      for (final p in c.comments) {
        if (p.id == templateId) return p;
      }
    }
    return null;
  }
}
