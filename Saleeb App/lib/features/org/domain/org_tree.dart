import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';

/// Builds the organisation tree
/// `Family → Secretary → Stages → Groups → (Assistants, Servants → Students)`
/// filtered to what one user may see.
abstract final class OrgTreeBuilder {
  static List<OrgPerson> _ps(PersonLookup person, Iterable<String> ids) => [
    for (final id in ids)
      ?person(id),
  ];

  static OrgStats statsOf(
    OrgTables t,
    Iterable<String> groupIds,
    PersonLookup person, {
    int stages = 0,
    required double? Function(Iterable<String> studentIds) attendance,
  }) {
    final assistants = <String>{};
    final servants = <String>{};
    final students = <String>{};
    var points = 0;
    for (final g in groupIds) {
      assistants.addAll(t.assistantsOf(g));
      servants.addAll(t.servantsOf(g));
      students.addAll(t.studentsOfGroup(g));
    }
    for (final s in students) {
      points += person(s)?.points ?? 0;
    }
    return OrgStats(stages: stages, groups: groupIds.length, assistants: assistants.length, servants: servants.length, students: students.length, points: points, attendanceRate: attendance(students));
  }

  /// [visibleGroups]/[visibleStudents] restrict what the viewer sees; `null`
  /// stages/groups they have no access to are left out.
  static FamilyNode family(
    OrgTables t,
    Map<String, dynamic> fam,
    PersonLookup person, {
    required Set<String> visibleGroups,
    required Set<String> visibleStudents,
    required bool wholeFamily,
    required double? Function(Iterable<String> studentIds) attendance,
    required Iterable<String> familyStudentIds,
    bool includeInactive = true,
  }) {
    final fid = fam['id'] as String;
    OrgPerson? p(String id) => person(id);

    final stageNodes = <StageNode>[];
    final stages = t.stagesOfFamily(fid).toList()..sort((a, b) => ((a['order'] as int?) ?? 0).compareTo((b['order'] as int?) ?? 0));
    for (final s in stages) {
      if (!includeInactive && s['status'] != OrgTables.active) continue;
      final groupNodes = <GroupNode>[];
      final gs = t.groupsOfStage(s['id'] as String).toList()..sort((a, b) => ((a['order'] as int?) ?? 0).compareTo((b['order'] as int?) ?? 0));
      for (final g in gs) {
        final gid = g['id'] as String;
        if (!wholeFamily && !visibleGroups.contains(gid)) continue;
        if (!includeInactive && g['status'] != OrgTables.active) continue;
        final servantNodes = <ServantNode>[];
        for (final sid in t.servantsOf(gid)) {
          final sp = p(sid);
          if (sp == null) continue;
          final mine = _ps(person, t.studentsOfServant(sid, groupId: gid).where(visibleStudents.contains));
          servantNodes.add(ServantNode(person: sp, students: mine));
        }
        final noServant = _ps(person, t.studentsOfGroup(gid).where((st) => t.assignmentOf(st)?['servantId'] == null && visibleStudents.contains(st)));
        groupNodes.add(GroupNode(
          group: OrgGroup(id: gid, familyId: fid, stageId: s['id'] as String, name: g['name'] as String, description: (g['description'] as String?) ?? '', order: (g['order'] as int?) ?? 0, status: OrgStatus.parse(g['status']), nameEn: (g['nameEn'] as String?) ?? ''),
          assistants: _ps(person, t.assistantsOf(gid)),
          servants: servantNodes,
          unassigned: noServant,
        ));
      }
      if (!wholeFamily && groupNodes.isEmpty) continue;
      stageNodes.add(StageNode(
        stage: Stage(id: s['id'] as String, familyId: fid, name: s['name'] as String, description: (s['description'] as String?) ?? '', order: (s['order'] as int?) ?? 0, status: OrgStatus.parse(s['status']), nameEn: (s['nameEn'] as String?) ?? ''),
        groups: groupNodes,
      ));
    }

    final placed = {for (final st in familyStudentIds) if (t.assignmentOf(st) != null) st};
    final unplaced = _ps(person, familyStudentIds.where((st) => !placed.contains(st) && visibleStudents.contains(st)));
    final secretaryId = fam['secretaryUserId'] as String?;
    final shownGroups = {for (final sn in stageNodes) for (final g in sn.groups) g.group.id};
    return FamilyNode(
      familyId: fid,
      name: (fam['name'] as String?) ?? fid,
      nameEn: (fam['nameEn'] as String?) ?? '',
      description: (fam['description'] as String?) ?? '',
      descriptionEn: (fam['descriptionEn'] as String?) ?? '',
      logo: fam['logo'] as String?,
      enabled: fam['enabled'] != false,
      secretary: secretaryId == null ? null : p(secretaryId),
      stages: stageNodes,
      unplaced: unplaced,
      stats: statsOf(t, wholeFamily ? t.groupsOfFamily(fid).map((g) => g['id'] as String) : shownGroups, person, stages: stageNodes.length, attendance: attendance),
    );
  }

  /// Role-label helper used by the UI.
  static String roleKey(UserRole r) => r.labelKey;
}
