import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// An account as the dashboard manages it (no password is ever exposed).
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.role,
    required this.fullName,
    required this.displayName,
    required this.phone,
    this.customRoleId,
    this.gradeId,
    this.classId,
    this.familyId,
    this.classIds = const [],
    this.guardianName = '',
    this.guardianPhone = '',
    this.active = true,
  });

  final String id;

  /// Built-in role of the account (for a custom role: its base role).
  final UserRole role;

  /// Set when the account holds an admin-created role.
  final String? customRoleId;
  final String fullName;
  final String displayName;
  final String phone;
  final String? gradeId;
  final String? classId;
  final String? familyId;
  final List<String> classIds;
  final String guardianName;
  final String guardianPhone;
  final bool active;

  bool get isStudent => role.isStudent;
}

/// Fields of the create / edit form. [password] is required on create and
/// optional on edit (empty = unchanged).
class UserDraft {
  const UserDraft({
    required this.role,
    required this.fullName,
    required this.displayName,
    required this.phone,
    this.password = '',
    this.customRoleId,
    this.gradeId,
    this.classId,
    this.familyId,
    this.classIds = const [],
    this.guardianName = '',
    this.guardianPhone = '',
    this.active = true,
    this.birthDate,
    this.nationalId = '',
    this.whatsAppPhone = '',
    this.confessionFather = '',
    this.confessionChurch = '',
    this.isDeacon = false,
    this.outsideArea = false,
    this.registrationNotes = '',
    this.address = const <String, String>{},
    this.serviceClass = '',
    this.serviceClassYear = '',
  });

  final UserRole role;
  final String fullName;
  final String displayName;
  final String phone;
  final String password;
  final String? customRoleId;
  final String? gradeId;
  final String? classId;
  final String? familyId;
  final List<String> classIds;
  final String guardianName;
  final String guardianPhone;
  final bool active;
  final DateTime? birthDate;
  final String nationalId;
  final String whatsAppPhone;
  final String confessionFather;
  final String confessionChurch;
  final bool isDeacon;
  final bool outsideArea;
  final String registrationNotes;
  final Map<String, String> address;
  final String serviceClass;
  final String serviceClassYear;

  factory UserDraft.from(ManagedUser u) => UserDraft(
    role: u.role,
    fullName: u.fullName,
    displayName: u.displayName,
    phone: u.phone,
    customRoleId: u.customRoleId,
    gradeId: u.gradeId,
    classId: u.classId,
    familyId: u.familyId,
    classIds: u.classIds,
    guardianName: u.guardianName,
    guardianPhone: u.guardianPhone,
    active: u.active,
  );
}

class UserImportPreviewRow {
  const UserImportPreviewRow({
    required this.rowNumber,
    required this.fullName,
    required this.role,
    required this.phone,
    required this.isValid,
    required this.errors,
  });

  final int rowNumber;
  final String fullName;
  final String role;
  final String phone;
  final bool isValid;
  final List<String> errors;
}

class UserImportPreview {
  const UserImportPreview({
    required this.totalRows,
    required this.validRows,
    required this.invalidRows,
    required this.rows,
  });

  final int totalRows;
  final int validRows;
  final int invalidRows;
  final List<UserImportPreviewRow> rows;
}

class UserImportFailure {
  const UserImportFailure({
    required this.rowNumber,
    required this.fullName,
    required this.role,
    required this.phone,
    required this.errors,
    this.email,
  });

  final int rowNumber;
  final String fullName;
  final String role;
  final String phone;
  final String? email;
  final List<String> errors;
}

class UserImportOutcome {
  const UserImportOutcome({
    required this.imported,
    required this.failed,
    required this.errors,
  });

  final int imported;
  final int failed;
  final List<UserImportFailure> errors;
}

class PendingStudentRegistration {
  const PendingStudentRegistration({
    required this.id, required this.fullName, required this.phone, required this.familyName,
    required this.stageName, required this.groupName, required this.submittedAt,
    this.nationalId, this.guardianName, this.guardianPhone, this.fatherPhone, this.motherPhone,
    this.confessionFather, this.confessionChurch, this.isDeacon = false, this.outsideArea = false,
    this.whatsAppPhone, this.registrationNotes,
    this.familyNameEn = '', this.stageNameEn = '', this.groupNameEn = '',
  });

  final String id, fullName, phone, familyName, stageName, groupName;
  final DateTime submittedAt;
  final String? nationalId, guardianName, guardianPhone, fatherPhone, motherPhone;
  final String? confessionFather, confessionChurch, whatsAppPhone, registrationNotes;
  final bool isDeacon, outsideArea;

  /// Additive English copies; empty falls back to the Arabic/base value.
  final String familyNameEn, stageNameEn, groupNameEn;

  String get displayFamilyName => localizedText(familyName, familyNameEn);
  String get displayStageName => localizedText(stageName, stageNameEn);
  String get displayGroupName => localizedText(groupName, groupNameEn);
}

class Option {
  const Option(this.id, this.name, {this.nameEn = ''});

  final String id;
  final String name;

  /// Additive English copy; empty falls back to the Arabic/base value.
  final String nameEn;

  String get displayName => localizedText(name, nameEn);
}

/// Lists used by the form's dropdowns.
class UserLookups {
  const UserLookups({required this.grades, required this.classes, required this.families, this.classGrade = const {}, this.classFamily = const {}});

  final List<Option> grades;
  final List<Option> classes;
  final List<Option> families;

  /// class id -> grade id / family id (to pre-fill the form).
  final Map<String, String> classGrade;
  final Map<String, String> classFamily;
}

/// Backend seam for user administration. The mock keeps everything in memory;
/// the production implementation calls the API, which must re-check every
/// permission, never trust the `role` sent by the client, and hash passwords.
abstract interface class UserAdminRepository {
  /// Accounts the actor may see (students scoped by `viewStudents`; staff only
  /// for actors who manage users or see at least a family).
  Future<Result<List<ManagedUser>>> list(AppUser actor);

  Future<Result<List<PendingStudentRegistration>>> pendingRegistrations(AppUser actor);

  Future<Result<List<int>>> downloadImportTemplate(String format);

  Future<Result<UserImportPreview>> previewImport(List<int> bytes, String fileName);

  Future<Result<UserImportOutcome>> importUsers(List<int> bytes, String fileName);

  Future<Result<List<int>>> exportRealUserData(Map<String, Object?> request);

  Future<Result<void>> reviewRegistration(AppUser actor, String id, {required bool approve, String? rejectionReason});

  Future<Result<UserLookups>> lookups();

  Future<Result<ManagedUser>> create(AppUser actor, UserDraft draft);

  Future<Result<ManagedUser>> update(AppUser actor, String id, UserDraft draft);

  Future<Result<void>> setActive(AppUser actor, String id, bool active);

  Future<Result<void>> resetPassword(AppUser actor, String id, String password);

  Future<Result<void>> delete(AppUser actor, String id);
}
