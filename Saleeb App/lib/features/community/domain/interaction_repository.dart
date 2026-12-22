import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show PublishAuditEntry;

/// A student as the publishing screen shows them.
class PublishStudent {
  const PublishStudent({required this.id, required this.name, required this.community, required this.reels, required this.explicit, this.classId, this.profileContent = false});

  final String id;
  final String name;
  final String? classId;

  /// The EFFECTIVE answer (own record, else the family default, else off).
  final bool community;
  final bool reels;
  final bool profileContent;

  /// `true` when this student has their own record (not just the default).
  final bool explicit;
}

/// One saved item.
class SavedRef {
  const SavedRef({required this.kind, required this.contentId, required this.savedAt});

  final ContentKind kind;
  final String contentId;
  final DateTime savedAt;
}

/// Everything Community and Reels share: who may publish, reactions, saves,
/// predefined comments and their management.
///
/// Every method re-checks the caller's real identity, family and permissions;
/// a `familyId` argument is only a request and is validated, never trusted.
/// PROPOSED server mapping (none of these endpoints exist yet) is documented
/// in `community/README.md`.
abstract interface class InteractionRepository {
  /// Families [actor] may manage content rules for (id + name), by real
  /// membership/grants; never a list a screen supplies.
  Future<List<({String id, String name})>> managedFamilies(AppUser actor);

  // ---- publishing ---------------------------------------------------------

  /// May [viewer] create content of [kind] right now? Used to show or hide the
  /// create button; the create methods enforce it again on their own.
  Future<bool> canPublish(AppUser viewer, ContentKind kind);

  /// Students of [familyId] that [actor] may manage, with their effective flags.
  Future<Result<List<PublishStudent>>> publishStudents(AppUser actor, String familyId);

  /// Turns Community and/or Reels publishing on or off for one student
  /// (`null` leaves that switch as it is).
  Future<Result<void>> setStudentPublishing(AppUser actor, {required String familyId, required String studentId, bool? community, bool? reels, bool? profileContent});

  /// The default for every student of the family without their own record.
  Future<Result<void>> setFamilyPublishingDefault(AppUser actor, {required String familyId, bool? community, bool? reels, bool? profileContent});

  /// Who changed which publishing permission, newest first (managers of that family only).
  Future<Result<List<PublishAuditEntry>>> publishingAudit(AppUser actor, String familyId);

  Future<Result<StudentPublishGrant?>> familyPublishingDefault(AppUser actor, String familyId);

  // ---- settings + reactions -------------------------------------------------

  Future<Result<InteractionSettings>> settings(AppUser viewer, {String? familyId});
  Future<Result<void>> saveSettings(AppUser actor, InteractionSettings settings);

  /// Records the caller's share before the app opens/copies the share link.
  Future<Result<void>> registerShare(AppUser viewer, ContentKind kind, String contentId);

  /// The reactions [viewer] may pick on [kind] (active ones, in order).
  Future<Result<List<ReactionDef>>> reactionCatalog(AppUser viewer, ContentKind kind);

  /// Sets, changes or removes (`null`) the viewer's reaction.
  Future<Result<void>> react(AppUser viewer, ContentKind kind, String contentId, String? reaction);

  // ---- saved ------------------------------------------------------------------

  /// Saves or unsaves; returns whether it is saved afterwards.
  Future<Result<bool>> toggleSave(AppUser viewer, ContentKind kind, String contentId);

  Future<Result<List<SavedRef>>> saved(AppUser viewer, {ContentKind? kind});

  // ---- predefined comments (student side) ------------------------------------------

  Future<Result<List<CategoryChoices>>> choices(AppUser viewer, ContentKind kind, String contentId);

  /// Publishes a configured template with that id and optionally mentions an
  /// accepted friend. There is no free-text parameter and no student keyboard.
  Future<Result<ContentComment>> submitPredefined(AppUser viewer, ContentKind kind, String contentId, String templateId, {String? mentionUserId});

  Future<Result<PageResult<ContentComment>>> commentsPage(AppUser viewer, ContentKind kind, String contentId, PageRequest request);

  Future<int> commentCount(ContentKind kind, String contentId);

  Future<Result<void>> removeComment(AppUser actor, String commentId);

  // ---- comment management --------------------------------------------------------------

  Future<Result<List<CommentCategory>>> categories(AppUser actor, String familyId);
  Future<Result<List<PredefinedComment>>> templates(AppUser actor, String familyId);

  /// Creates (empty id) or edits.
  Future<Result<void>> saveCategory(AppUser actor, CommentCategory category);
  Future<Result<void>> deleteCategory(AppUser actor, String familyId, String id);
  Future<Result<void>> reorderCategories(AppUser actor, String familyId, List<String> ids);

  Future<Result<void>> saveTemplate(AppUser actor, PredefinedComment template);
  Future<Result<void>> deleteTemplate(AppUser actor, String familyId, String id);
  Future<Result<void>> reorderTemplates(AppUser actor, String familyId, String categoryId, List<String> ids);

  /// What students would see for [kind] in [familyId] right now (management preview).
  Future<Result<List<CategoryChoices>>> previewChoices(AppUser actor, String familyId, ContentKind kind);
}
