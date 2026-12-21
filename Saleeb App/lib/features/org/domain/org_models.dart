import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Lifecycle shared by stages and groups. Nothing in the hierarchy is ever
/// deleted: inactive/archived units keep their history.
enum OrgStatus {
  active,
  inactive,
  archived;

  static OrgStatus parse(Object? v) => OrgStatus.values.firstWhere((s) => s.name == v, orElse: () => OrgStatus.active);

  String get labelKey => 'org.status.$name';
}

/// A person as the hierarchy sees them (display facts only).
class OrgPerson extends Equatable {
  const OrgPerson({required this.id, required this.name, required this.role, this.familyId, this.active = true, this.avatar, this.points = 0});

  final String id;
  final String name;
  final UserRole role;
  final String? familyId;
  final bool active;
  final String? avatar;
  final int points;

  @override
  List<Object?> get props => [id, name, role, familyId, active, avatar, points];
}

typedef PersonLookup = OrgPerson? Function(String id);

/// Result of an organisational operation: `error` is a translation key.
class OrgOutcome {
  const OrgOutcome.ok([this.id]) : error = null;
  const OrgOutcome.fail(this.error) : id = null;

  final String? error;

  /// Id of the created entity, when the operation creates one.
  final String? id;

  bool get ok => error == null;
}

class Stage extends Equatable {
  const Stage({required this.id, required this.familyId, required this.name, this.description = '', this.order = 0, this.status = OrgStatus.active, this.nameEn = ''});

  final String id;
  final String familyId;
  final String name;
  final String nameEn;
  final String description;
  final int order;
  final OrgStatus status;

  String get displayName => localizedText(name, nameEn);

  @override
  List<Object?> get props => [id, familyId, name, description, order, status];
}

class OrgGroup extends Equatable {
  const OrgGroup({required this.id, required this.familyId, required this.stageId, required this.name, this.description = '', this.order = 0, this.status = OrgStatus.active, this.nameEn = ''});

  final String id;
  final String familyId;
  final String stageId;
  final String name;
  final String nameEn;
  final String description;
  final int order;
  final OrgStatus status;

  String get displayName => localizedText(name, nameEn);

  @override
  List<Object?> get props => [id, familyId, stageId, name, description, order, status];
}

/// One servant of a group with the students assigned to them.
class ServantNode extends Equatable {
  const ServantNode({required this.person, required this.students});

  final OrgPerson person;
  final List<OrgPerson> students;

  @override
  List<Object?> get props => [person, students];
}

class GroupNode extends Equatable {
  const GroupNode({required this.group, required this.assistants, required this.servants, required this.unassigned});

  final OrgGroup group;
  final List<OrgPerson> assistants;
  final List<ServantNode> servants;

  /// Students placed in the group that have no servant yet.
  final List<OrgPerson> unassigned;

  int get studentCount => unassigned.length + servants.fold(0, (n, s) => n + s.students.length);

  @override
  List<Object?> get props => [group, assistants, servants, unassigned];
}

class StageNode extends Equatable {
  const StageNode({required this.stage, required this.groups});

  final Stage stage;
  final List<GroupNode> groups;

  int get studentCount => groups.fold(0, (n, g) => n + g.studentCount);

  @override
  List<Object?> get props => [stage, groups];
}

/// Counters and ranking inputs of one node (family, stage or group).
class OrgStats extends Equatable {
  const OrgStats({this.stages = 0, this.groups = 0, this.assistants = 0, this.servants = 0, this.students = 0, this.points = 0, this.attendanceRate});

  final int stages;
  final int groups;
  final int assistants;
  final int servants;
  final int students;
  final int points;

  /// 0..1, `null` without attendance records.
  final double? attendanceRate;

  @override
  List<Object?> get props => [stages, groups, assistants, servants, students, points, attendanceRate];
}

class FamilyNode extends Equatable {
  const FamilyNode({required this.familyId, required this.name, required this.enabled, required this.secretary, required this.stages, required this.unplaced, required this.stats, this.description = '', this.logo, this.nameEn = '', this.descriptionEn = ''});

  final String familyId;
  final String name;
  final String nameEn;
  final String description;
  final String descriptionEn;
  final String? logo;
  final bool enabled;
  final OrgPerson? secretary;
  final List<StageNode> stages;

  /// Family students not placed in any group yet.
  final List<OrgPerson> unplaced;
  final OrgStats stats;

  String get displayName => localizedText(name, nameEn);

  String get displayDescription => localizedText(description, descriptionEn);

  @override
  List<Object?> get props => [familyId, name, description, logo, enabled, secretary, stages, unplaced, stats];
}

class OrgAuditEntry extends Equatable {
  const OrgAuditEntry({required this.id, required this.at, required this.actorId, required this.action, this.familyId, this.targetId, this.detail = ''});

  final String id;
  final DateTime at;
  final String actorId;
  final String action;
  final String? familyId;
  final String? targetId;
  final String detail;

  @override
  List<Object?> get props => [id, at, actorId, action, familyId, targetId, detail];
}

/// A person who can be put on a position (picker row).
class OrgCandidate extends Equatable {
  const OrgCandidate({required this.person, this.note = ''});

  final OrgPerson person;

  /// Why they may be unavailable / where they are now (display only).
  final String note;

  @override
  List<Object?> get props => [person, note];
}
