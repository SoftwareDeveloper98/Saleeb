import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';

/// A student's own account as the page needs it. Attendance, wallet,
/// achievements and offers are NOT here: their own repositories stay the
/// single source of truth and the cards ask them directly.
class MyAccountView {
  const MyAccountView({
    required this.studentId,
    required this.familyId,
    required this.fullName,
    required this.displayName,
    required this.bio,
    required this.familyName,
    required this.stageName,
    required this.groupName,
    required this.layout,
    required this.friendCount,
    this.avatar,
    this.birthDate,
    this.confessionFather = '',
    this.confessionChurch = '',
    this.talents = const [],
    this.bioEn = '',
    this.familyNameEn = '',
    this.stageNameEn = '',
    this.groupNameEn = '',
    this.confessionFatherEn = '',
    this.confessionChurchEn = '',
  });

  final String studentId;
  final String familyId;
  final String fullName;
  final String displayName;
  final String? avatar;
  final String bio;
  final DateTime? birthDate;
  final String familyName;
  final String stageName;
  final String groupName;
  final String confessionFather;
  final String confessionChurch;

  /// Additive English copies; empty means fall back to the Arabic fields.
  final String bioEn;
  final String familyNameEn;
  final String stageNameEn;
  final String groupNameEn;
  final String confessionFatherEn;
  final String confessionChurchEn;

  String get displayBio => localizedText(bio, bioEn);
  String get displayFamilyName => localizedText(familyName, familyNameEn);
  String get displayStageName => localizedText(stageName, stageNameEn);
  String get displayGroupName => localizedText(groupName, groupNameEn);
  String get displayConfessionFather => localizedText(confessionFather, confessionFatherEn);
  String get displayConfessionChurch => localizedText(confessionChurch, confessionChurchEn);

  /// Talent ids (resolved to names with [layout]`.talents`).
  final List<String> talents;
  final int friendCount;

  /// The PUBLISHED layout of the student's real family.
  final ProfileLayout layout;

  bool canEdit(String field) => layout.canEdit(field);
}

/// The layouts of one family for the admin screens.
class LayoutPair {
  const LayoutPair({required this.published, this.draft});

  final ProfileLayout published;
  final ProfileLayout? draft;

  /// What the admin edits: the draft if there is one, else a copy of the published layout.
  ProfileLayout get working => draft ?? published.copyWith(status: LayoutStatus.draft);
}

/// My Account (student profile) rules. Every method re-checks who the caller
/// really is and which family they belong to; a `familyId` argument is only a
/// request, never trusted. The PROPOSED ASP.NET contract is in
/// `my_account/README.md`.
abstract interface class MyAccountRepository {
  /// The student's own account (students only).
  Future<Result<MyAccountView>> myAccount(AppUser viewer);

  /// Kept for API compatibility; student self-edits are disabled. The server
  /// rejects every request, and account changes must be made by assigned staff.
  Future<Result<MyAccountView>> updateProfile(AppUser viewer, Map<String, Object?> changes);

  /// Families [actor] may configure (id + name).
  Future<List<({String id, String name})>> managedFamilies(AppUser actor);

  Future<Result<LayoutPair>> layouts(AppUser actor, String familyId);

  /// Saves the draft. Section visibility / order needs `profile_layout.manage`;
  /// family options (editable fields, bio length, talents ...) need `manage_family_configuration`.
  Future<Result<void>> saveDraft(AppUser actor, ProfileLayout draft);

  /// Draft -> published (the students see it from now on). Needs `profile_layout.publish`.
  Future<Result<void>> publish(AppUser actor, String familyId);

  /// Replaces the draft with the built-in default layout.
  Future<Result<void>> restoreDefault(AppUser actor, String familyId);

  /// Drops the draft; the published layout stays.
  Future<Result<void>> discardDraft(AppUser actor, String familyId);
}
