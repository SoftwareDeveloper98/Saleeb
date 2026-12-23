import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

// ───────────────────────────── accounts

/// What the creator typed. Passwords are only ever in this object until the
/// repository hashes them; they are never returned or logged.
class AccountDraft {
  const AccountDraft({
    required this.role,
    required this.fullName,
    this.password = '',
    this.accountId = '',
    this.email = '',
    this.phone = '',
    this.familyId,
    this.stageId,
    this.groupId,
    this.groupIds = const [],
    this.servantId,
    this.active = true,
    this.birthDate,
    this.nationalId = '',
    this.whatsAppPhone = '',
    this.confessionFather = '',
    this.confessionChurch = '',
    this.isDeacon = false,
    this.outsideArea = false,
    this.registrationNotes = '',
    this.address = const UserAddress(),
    this.serviceClass = '',
    this.serviceClassYear = '',
  });

  final UserRole role;
  final String fullName;

  /// Empty = generate a secure initial password (shown once to the creator).
  final String password;

  /// Empty = generate (students: `STU-0014`, staff: `SVT-1009`...).
  final String accountId;
  final String email;
  final String phone;
  final String? familyId;
  final String? stageId;

  /// Servants and students: the group they are placed in.
  final String? groupId;

  /// Assistant secretaries: every group they will assist (many-to-many).
  final List<String> groupIds;

  /// Students: the primary servant.
  final String? servantId;
  final bool active;
  final DateTime? birthDate;
  final String nationalId;
  final String whatsAppPhone;
  final String confessionFather;
  final String confessionChurch;
  final bool isDeacon;
  final bool outsideArea;
  final String registrationNotes;
  final UserAddress address;
  final String serviceClass;
  final String serviceClassYear;
}

class CreatedAccount {
  CreatedAccount({required this.id, required this.accountId, required this.fullName, required this.role, required this.nationalId, this._initialPassword});

  final String id;

  /// A familiar account/reference ID (for example a student ID); it is not a login credential.
  final String accountId;
  final String nationalId;
  final String fullName;
  final UserRole role;

  String? _initialPassword;

  /// Only set when the system generated the password. It exists in memory for
  /// the creator's success screen and nowhere else (never stored or logged).
  String? get initialPassword => _initialPassword;

  /// Drops the plaintext as soon as the success screen is dismissed.
  void discardPassword() => _initialPassword = null;
}

class AccountRow {
  const AccountRow({
    required this.id,
    required this.accountId,
    required this.fullName,
    required this.role,
    required this.active,
    this.email,
    this.phone,
    this.familyName = '',
    this.placement = '',
    this.mustChangePassword = false,
    this.canEdit = false,
    this.familyId,
    this.stageIds = const [],
    this.groupIds = const [],
    this.managerIds = const [],
    this.managerName = '',
    this.stageNames = const [],
    this.groupNames = const [],
    this.familyNameEn = '',
    this.groupNamesEn = const [],
    this.managerNames = const [],
  });

  /// Parallel to [stageIds] / [groupIds] / [managerIds] (for filter labels).
  final List<String> stageNames;
  final List<String> groupNames;
  final List<String> managerNames;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String familyNameEn;
  final List<String> groupNamesEn;

  String get displayFamilyName => localizedText(familyName, familyNameEn);

  String displayGroupNameAt(int i) => localizedText(
    groupNames[i],
    i < groupNamesEn.length ? groupNamesEn[i] : '',
  );

  /// Localized stage › group list, as shown on cards and pickers.
  String get displayPlacement {
    if (groupNames.isEmpty) return placement;
    return [
      for (var i = 0; i < groupNames.length; i++) displayGroupNameAt(i),
    ].join(tr('common.listSeparator'));
  }

  final String? familyId;
  final List<String> stageIds;
  final List<String> groupIds;

  /// The people directly above (servant for a student, assistants for a servant…).
  final List<String> managerIds;
  final String managerName;

  final String id;
  final String accountId;
  final String fullName;
  final UserRole role;
  final bool active;
  final String? email;
  final String? phone;
  final String familyName;

  /// Stage › group (and servant for students), already formatted.
  final String placement;
  final bool mustChangePassword;
  final bool canEdit;
}

class AccountAuditEntry {
  const AccountAuditEntry({required this.id, required this.at, required this.action, required this.createdUserName, required this.createdAccountId, required this.createdRole, required this.byName, this.scope = '', this.result = 'ok', this.count = 1, this.detail = ''});

  final String id;
  final DateTime at;
  final String action;
  final String createdUserName;
  final String createdAccountId;
  final UserRole createdRole;
  final String byName;
  final String scope;

  /// `ok` or `denied`.
  final String result;

  /// How many records the action touched (bulk copy, bulk status…).
  final int count;

  /// Field names or counts only. Never values, passwords or secrets.
  final String detail;
}

/// Directory search and filters. Every filter is applied inside the actor's
/// scope; none of them can widen it.
class AccountQuery {
  const AccountQuery({this.search = '', this.role, this.familyId, this.stageId, this.groupId, this.managerId, this.active});

  final String search;
  final UserRole? role;
  final String? familyId;
  final String? stageId;
  final String? groupId;
  final String? managerId;
  final bool? active;

  AccountQuery copyWith({String? search, UserRole? role, String? familyId, String? stageId, String? groupId, String? managerId, bool? active, bool clearRole = false, bool clearFamily = false, bool clearStage = false, bool clearGroup = false, bool clearManager = false, bool clearActive = false}) => AccountQuery(
    search: search ?? this.search,
    role: clearRole ? null : (role ?? this.role),
    familyId: clearFamily ? null : (familyId ?? this.familyId),
    stageId: clearStage ? null : (stageId ?? this.stageId),
    groupId: clearGroup ? null : (groupId ?? this.groupId),
    managerId: clearManager ? null : (managerId ?? this.managerId),
    active: clearActive ? null : (active ?? this.active),
  );
}

/// Choices offered by the filter dropdowns (ids -> labels).
class AccountFacets {
  const AccountFacets({this.families = const {}, this.stages = const {}, this.groups = const {}, this.managers = const {}, this.roles = const {}});

  final Map<String, String> families;
  final Map<String, String> stages;
  final Map<String, String> groups;
  final Map<String, String> managers;
  final Set<UserRole> roles;

  factory AccountFacets.fromRows(Iterable<AccountRow> rows) {
    final families = <String, String>{};
    final stages = <String, String>{};
    final groups = <String, String>{};
    final managers = <String, String>{};
    final roles = <UserRole>{};
    for (final r in rows) {
      if (r.familyId != null) families[r.familyId!] = r.displayFamilyName;
      for (var i = 0; i < r.stageIds.length && i < r.stageNames.length; i++) {
        stages[r.stageIds[i]] = r.stageNames[i];
      }
      for (var i = 0; i < r.groupIds.length && i < r.groupNames.length; i++) {
        groups[r.groupIds[i]] = r.displayGroupNameAt(i);
      }
      for (var i = 0; i < r.managerIds.length && i < r.managerNames.length; i++) {
        managers[r.managerIds[i]] = r.managerNames[i];
      }
      roles.add(r.role);
    }
    return AccountFacets(families: families, stages: stages, groups: groups, managers: managers, roles: roles);
  }
}

enum ExportFormat { profiles, table }

class ExportResult {
  const ExportResult({required this.text, required this.count, required this.includesSensitive});

  final String text;
  final int count;
  final bool includesSensitive;
}

/// What one viewer may see and do on one person's page.
class UserDetails {
  const UserDetails({
    required this.row,
    required this.profile,
    required this.isSelf,
    required this.familyName,
    required this.stageNames,
    required this.groupNames,
    required this.secretaryName,
    required this.assistantNames,
    required this.servantNames,
    required this.canEditProfile,
    required this.canEditSensitive,
    required this.canViewNationalId,
    required this.canViewNotes,
    required this.canCopy,
    required this.canSetStatus,
    required this.copyIncludesSensitive,
    required this.editableFields,
    this.permissionSummary = const [],
    this.familyNameEn = '',
    this.groupNamesEn = const [],
  });

  final AccountRow row;

  /// Already filtered: a hidden field is empty here, not merely not drawn.
  final UserProfile profile;
  final bool isSelf;
  final String familyName;
  final List<String> stageNames;
  final List<String> groupNames;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String familyNameEn;
  final List<String> groupNamesEn;

  String get displayFamilyName => localizedText(familyName, familyNameEn);

  List<String> get displayGroupNames => [
    for (var i = 0; i < groupNames.length; i++)
      localizedText(groupNames[i], i < groupNamesEn.length ? groupNamesEn[i] : ''),
  ];
  final String secretaryName;
  final List<String> assistantNames;
  final List<String> servantNames;
  final bool canEditProfile;
  final bool canEditSensitive;
  final bool canViewNationalId;
  final bool canViewNotes;
  final bool canCopy;
  final bool canSetStatus;
  final bool copyIncludesSensitive;

  /// The fields this viewer may change (own profile: a smaller set).
  final Set<ProfileField> editableFields;
  final List<String> permissionSummary;
}

class OrgOption {
  const OrgOption(this.id, this.label, {this.parentId, this.extra = const []});

  final String id;
  final String label;

  /// Family (for stages/groups) or stage (for groups) etc.; see [AccountFormOptions].
  final String? parentId;
  final List<String> extra;
}

/// The choices a creator is allowed to pick from (already scoped).
class AccountFormOptions {
  const AccountFormOptions({required this.roles, required this.families, required this.stages, required this.groups, required this.servants, required this.fixedFamilyId, required this.fixedServantId});

  final List<UserRole> roles;
  final List<OrgOption> families;

  /// `parentId` = family.
  final List<OrgOption> stages;

  /// `parentId` = stage; `extra` = [familyId].
  final List<OrgOption> groups;

  /// `extra` = ids of the groups the servant serves.
  final List<OrgOption> servants;

  /// Secretary/assistant/servant creators can only use their own family.
  final String? fixedFamilyId;

  /// A servant creating a student is always that student's servant.
  final String? fixedServantId;

  /// The same options narrowed to one family (the admin's selected family
  /// workspace): only that family, its stages, groups and servants, and the
  /// family can no longer be changed in the form. A convenience for the form;
  /// the repository validates the family of every relationship again.
  AccountFormOptions inFamily(String familyId, {UserRole? onlyRole}) {
    final groupIds = {for (final g in groups) if (g.extra.contains(familyId)) g.id};
    return AccountFormOptions(
      roles: onlyRole != null && roles.contains(onlyRole) ? [onlyRole] : roles,
      families: [for (final f in families) if (f.id == familyId) f],
      stages: [for (final s in stages) if (s.parentId == familyId) s],
      groups: [for (final g in groups) if (groupIds.contains(g.id)) g],
      servants: [for (final s in servants) if (s.extra.any(groupIds.contains)) s],
      fixedFamilyId: familyId,
      fixedServantId: fixedServantId,
    );
  }
}

// ───────────────────────────── password reset

enum ResetStatus {
  pending,
  inReview,
  approved,
  completed,
  rejected,
  cancelled,
  expired;

  bool get isOpen => this == pending || this == inReview || this == approved;

  String get labelKey => 'reset.status.$name';

  static ResetStatus parse(Object? v) => ResetStatus.values.firstWhere((s) => s.name == v, orElse: () => ResetStatus.pending);
}

class ResetNote {
  const ResetNote({required this.at, required this.byName, required this.text});

  final DateTime at;
  final String byName;
  final String text;
}

class ResetRequest {
  const ResetRequest({
    required this.id,
    required this.targetUserId,
    required this.targetName,
    required this.targetAccountId,
    required this.targetRole,
    required this.status,
    required this.requestedAt,
    required this.identifierType,
    this.familyName = '',
    this.stageName = '',
    this.groupName = '',
    this.managerNames = const [],
    this.handlerNames = const [],
    this.processedAt,
    this.processedByName,
    this.resolution,
    this.notes = const [],
    this.canProcess = false,
    this.expiresAt,
    this.familyNameEn = '',
    this.stageNameEn = '',
    this.groupNameEn = '',
  });

  final String id;
  final String targetUserId;
  final String targetName;
  final String targetAccountId;
  final UserRole targetRole;
  final ResetStatus status;
  final DateTime requestedAt;
  final String identifierType;
  final String familyName;
  final String stageName;
  final String groupName;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String familyNameEn;
  final String stageNameEn;
  final String groupNameEn;

  String get displayFamilyName => localizedText(familyName, familyNameEn);
  String get displayStageName => localizedText(stageName, stageNameEn);
  String get displayGroupName => localizedText(groupName, groupNameEn);

  /// The direct (first-tier) responsible people.
  final List<String> managerNames;

  /// Everybody who may process it, nearest first.
  final List<String> handlerNames;
  final DateTime? processedAt;
  final String? processedByName;

  /// `password_set`, `temporary_generated`, `rejected`, `cancelled`, `expired`.
  final String? resolution;
  final List<ResetNote> notes;

  /// Whether the *viewing* user may process it right now.
  final bool canProcess;
  final DateTime? expiresAt;
}

class ResetAuditEntry {
  const ResetAuditEntry({required this.id, required this.requestId, required this.actorName, required this.action, required this.at, this.detail = ''});

  final String id;
  final String requestId;
  final String actorName;
  final String action;
  final DateTime at;
  final String detail;
}
