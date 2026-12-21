/// The organisational hierarchy as relation tables (the single source of truth):
///
/// `Family → Stage → Group`, and the people placed on it:
/// `GroupAssistant` (many-to-many), `GroupServant` (many-to-many) and
/// `StudentAssignment` (student ↔ servant inside one group).
///
/// Rows are never deleted when people move: an assignment is *ended*
/// (`status: ended`, `endedAt`, `endReason`) so history stays readable. Stages
/// and groups are archived, not deleted.
///
/// The old flat fields (`grades`, `classes`, `classIds`, `classId`,
/// `gradeId`, `servantIds`) are *derived* from these tables by the org projection
/// so every feature written before the hierarchy keeps working.
class OrgTables {
  OrgTables({
    List<Map<String, dynamic>>? stages,
    List<Map<String, dynamic>>? groups,
    List<Map<String, dynamic>>? groupAssistants,
    List<Map<String, dynamic>>? groupServants,
    List<Map<String, dynamic>>? studentAssignments,
    List<Map<String, dynamic>>? audit,
  }) : stages = stages ?? [],
       groups = groups ?? [],
       groupAssistants = groupAssistants ?? [],
       groupServants = groupServants ?? [],
       studentAssignments = studentAssignments ?? [],
       audit = audit ?? [];

  final List<Map<String, dynamic>> stages;
  final List<Map<String, dynamic>> groups;
  final List<Map<String, dynamic>> groupAssistants;
  final List<Map<String, dynamic>> groupServants;
  final List<Map<String, dynamic>> studentAssignments;
  final List<Map<String, dynamic>> audit;

  static const active = 'active';
  static const inactive = 'inactive';
  static const archived = 'archived';
  static const ended = 'ended';

  static bool isActive(Map<String, dynamic> row) => row['status'] == active;

  Map<String, dynamic>? stageById(String? id) => id == null ? null : _first(stages, id);

  Map<String, dynamic>? groupById(String? id) => id == null ? null : _first(groups, id);

  static Map<String, dynamic>? _first(List<Map<String, dynamic>> l, String id) {
    for (final r in l) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  Iterable<Map<String, dynamic>> groupsOfStage(String stageId) => groups.where((g) => g['stageId'] == stageId);

  Iterable<Map<String, dynamic>> groupsOfFamily(String familyId) => groups.where((g) => g['familyId'] == familyId);

  Iterable<Map<String, dynamic>> stagesOfFamily(String familyId) => stages.where((s) => s['familyId'] == familyId);

  /// Active assistant ids of a group.
  List<String> assistantsOf(String groupId) => [for (final r in groupAssistants) if (r['groupId'] == groupId && isActive(r)) r['userId'] as String];

  /// Active servant ids of a group.
  List<String> servantsOf(String groupId) => [for (final r in groupServants) if (r['groupId'] == groupId && isActive(r)) r['userId'] as String];

  List<String> groupsOfAssistant(String userId) => [for (final r in groupAssistants) if (r['userId'] == userId && isActive(r)) r['groupId'] as String];

  List<String> groupsOfServant(String userId) => [for (final r in groupServants) if (r['userId'] == userId && isActive(r)) r['groupId'] as String];

  /// The current assignment of a student, or `null` when not placed.
  Map<String, dynamic>? assignmentOf(String studentId) {
    Map<String, dynamic>? best;
    for (final r in studentAssignments) {
      if (r['studentId'] != studentId || !isActive(r)) continue;
      if (best == null || r['isPrimary'] == true) best = r;
    }
    return best;
  }

  /// Current students of a group (placed, with or without a servant).
  List<String> studentsOfGroup(String groupId) => [for (final r in studentAssignments) if (r['groupId'] == groupId && isActive(r) && r['isPrimary'] != false) r['studentId'] as String];

  /// Current students of one servant (optionally within one group).
  List<String> studentsOfServant(String servantId, {String? groupId}) => [
    for (final r in studentAssignments)
      if (r['servantId'] == servantId && isActive(r) && (groupId == null || r['groupId'] == groupId)) r['studentId'] as String,
  ];

  Map<String, dynamic> toJson() => {
    'stages': stages,
    'groups': groups,
    'groupAssistants': groupAssistants,
    'groupServants': groupServants,
    'studentAssignments': studentAssignments,
    'audit': audit,
  };

  /// Replaces the content with a saved snapshot (used to keep edits across runs).
  void restore(Map<String, dynamic> json) {
    void fill(List<Map<String, dynamic>> target, Object? raw) {
      if (raw is! List) return;
      target
        ..clear()
        ..addAll([for (final e in raw) if (e is Map) Map<String, dynamic>.from(e)]);
    }

    fill(stages, json['stages']);
    fill(groups, json['groups']);
    fill(groupAssistants, json['groupAssistants']);
    fill(groupServants, json['groupServants']);
    fill(studentAssignments, json['studentAssignments']);
    fill(audit, json['audit']);
  }
}
