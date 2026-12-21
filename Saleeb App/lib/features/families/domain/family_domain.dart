import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Rank used by the hierarchy rule: a person may only assign or change roles
/// strictly below their own. Admin > secretary > assistant > servant > student.
int roleRank(UserRole r) => switch (r) {
  UserRole.student => 0,
  UserRole.servant => 1,
  UserRole.assistantSecretary => 2,
  UserRole.secretary => 3,
  UserRole.admin => 4,
};

/// Roles that can be given inside a family (admins are never family members).
const familyRoles = [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student];

class FamilyStats extends Equatable {
  const FamilyStats({this.secretaries = 0, this.assistants = 0, this.servants = 0, this.students = 0, this.classes = 0, this.points = 0, this.attendanceRate});

  final int secretaries;
  final int assistants;
  final int servants;
  final int students;
  final int classes;
  final int points;

  /// 0..1, `null` when there are no attendance records.
  final double? attendanceRate;

  int get members => secretaries + assistants + servants + students;

  @override
  List<Object?> get props => [secretaries, assistants, servants, students, classes, points, attendanceRate];
}

class Family extends Equatable {
  const Family({required this.id, required this.name, this.description = '', this.logo, this.enabled = true, this.tagline = '', required this.stats, this.nameEn = '', this.descriptionEn = '', this.taglineEn = ''});

  final String id;
  final String name;
  final String nameEn;
  final String description;
  final String descriptionEn;
  final String tagline;
  final String taglineEn;

  /// Asset path or URL; `null` shows the default emblem.
  final String? logo;
  final bool enabled;
  final FamilyStats stats;

  String get displayName => localizedText(name, nameEn);

  String get displayDescription => localizedText(description, descriptionEn);

  String get displayTagline => localizedText(tagline, taglineEn);

  @override
  List<Object?> get props => [id, name, description, tagline, logo, enabled, stats];
}

class FamilyMember extends Equatable {
  const FamilyMember({required this.id, required this.name, required this.role, this.classId, this.className, this.active = true, this.points = 0});

  final String id;
  final String name;
  final UserRole role;
  final String? classId;
  final String? className;
  final bool active;
  final int points;

  @override
  List<Object?> get props => [id, name, role, classId, className, active, points];
}

class FamilyDetail extends Equatable {
  const FamilyDetail({required this.family, required this.members});

  final Family family;
  final List<FamilyMember> members;

  List<FamilyMember> byRole(UserRole r) => [for (final m in members) if (m.role == r) m];

  FamilyMember? get secretary => byRole(UserRole.secretary).firstOrNull;

  @override
  List<Object?> get props => [family, members];
}

class FamilyDraft extends Equatable {
  const FamilyDraft({required this.name, this.description = '', this.tagline = '', this.logo, this.enabled = true, this.nameEn = '', this.descriptionEn = '', this.taglineEn = ''});

  final String name;
  final String description;
  final String tagline;
  final String? logo;
  final bool enabled;
  final String nameEn;
  final String descriptionEn;
  final String taglineEn;

  @override
  List<Object?> get props => [name, description, tagline, logo, enabled];
}

/// A person who can be added to a family (not a member of it yet).
class FamilyCandidate extends Equatable {
  const FamilyCandidate({required this.id, required this.name, required this.role, this.familyId, this.familyName});

  final String id;
  final String name;
  final UserRole role;
  final String? familyId;
  final String? familyName;

  @override
  List<Object?> get props => [id, name, role, familyId, familyName];
}

/// One node of the organisation chart: a family with its people by level.
class OrgFamily extends Equatable {
  const OrgFamily({required this.family, required this.secretary, required this.assistants, required this.servants, required this.studentCount});

  final Family family;
  final FamilyMember? secretary;
  final List<FamilyMember> assistants;
  final List<FamilyMember> servants;
  final int studentCount;

  @override
  List<Object?> get props => [family, secretary, assistants, servants, studentCount];
}

/// Backend-ready contract. Every method re-checks the actor's permission and
/// scope itself: hiding a button is never the only protection.
abstract interface class FamilyRepository {
  Future<Result<List<Family>>> families(AppUser actor);

  Future<Result<FamilyDetail>> detail(AppUser actor, String familyId);

  Future<Result<List<OrgFamily>>> structure(AppUser actor);

  Future<Result<Family>> create(AppUser actor, FamilyDraft draft);

  Future<Result<Family>> update(AppUser actor, String familyId, FamilyDraft draft);

  Future<Result<void>> setEnabled(AppUser actor, String familyId, bool enabled);

  /// Fails while the family still has members or classes.
  Future<Result<void>> delete(AppUser actor, String familyId);

  /// People [actor] may add to [familyId] (everyone outside it that the actor
  /// is allowed to place).
  Future<Result<List<FamilyCandidate>>> candidates(AppUser actor, String familyId);

  /// Adds [userId] to [familyId] with [role], or changes the role of an
  /// existing member. Giving the secretary role demotes the current secretary
  /// to assistant. Students can only be students.
  Future<Result<void>> assign(AppUser actor, {required String familyId, required String userId, required UserRole role});

  /// Moves [userId] to another family keeping their role (a secretary moves as
  /// an assistant so the target family keeps its own secretary).
  Future<Result<void>> move(AppUser actor, {required String userId, required String toFamilyId});

  /// Takes [userId] out of [familyId] (the account itself stays).
  Future<Result<void>> remove(AppUser actor, {required String familyId, required String userId});
}

/// Names of the families seen so far (id -> name), filled by whichever
/// repository lists families. Lets synchronous widgets show a name without a
/// round trip; an unknown id falls back to the id itself.
final Map<String, String> familyNameCache = {};
