import 'package:equatable/equatable.dart';

/// The five roles of the platform.
///
/// "Staff" is every role except [student]. The legacy [isServant] getter means
/// "staff" so the Sprint 1 screens keep working for all staff roles.
enum UserRole {
  student('student'),
  servant('servant'),
  assistantSecretary('assistant_secretary'),
  secretary('secretary'),
  admin('admin');

  const UserRole(this.id);

  final String id;

  bool get isStudent => this == UserRole.student;

  bool get isStaff => !isStudent;

  /// Alias of [isStaff] kept for the Sprint 1 code.
  bool get isServant => isStaff;

  /// Localization key of the role's display name.
  String get labelKey => 'role.$id';

  static UserRole fromId(String? id) => UserRole.values.firstWhere(
    (r) => r.id == id,
    orElse: () => UserRole.student,
  );
}

/// The signed-in person (student or servant).
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.role,
    required this.fullName,
    required this.displayName,
    this.phone = '',
    this.email,
    this.accountId,
    this.mustChangePassword = false,
    this.avatar,
    this.gradeId,
    this.classId,
    this.familyId,
    this.churchId,
    this.classIds = const [],
    this.nationalId,
    this.qrPayload,
    this.qrIssuedAt,
    this.qrExpiresAt,
  });

  final String id;
  final UserRole role;
  final String fullName;

  /// Short first name used in greetings ("أهلاً يا مينا").
  final String displayName;
  /// Empty for students (they log in with their Student ID only).
  final String phone;
  final String? email;

  /// The unique ID the person logs in with (the Student ID for students).
  final String? accountId;

  /// A temporary/handler-set password is active: the app forces a change first.
  final bool mustChangePassword;

  /// Asset path of the profile picture (a URL once the API exists).
  final String? avatar;
  final String? gradeId;
  final String? classId;
  final String? familyId;
  final String? churchId;

  /// Classes a staff member is assigned to (empty for students).
  final List<String> classIds;

  /// 14-digit National ID (the login identifier).
  final String? nationalId;

  /// Short-lived personal QR payload issued for the signed-in user.
  final String? qrPayload;
  final DateTime? qrIssuedAt;
  final DateTime? qrExpiresAt;

  bool get isStaff => role.isStaff;

  bool get isStudent => role.isStudent;

  bool get isServant => role.isServant;

  @override
  List<Object?> get props => [
    id,
    role,
    fullName,
    displayName,
    phone,
    email,
    accountId,
    mustChangePassword,
    avatar,
    gradeId,
    classId,
    familyId,
    churchId,
    classIds,
    nationalId,
    qrPayload,
    qrIssuedAt,
    qrExpiresAt,
  ];
}

class GradeOption extends Equatable {
  const GradeOption({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
