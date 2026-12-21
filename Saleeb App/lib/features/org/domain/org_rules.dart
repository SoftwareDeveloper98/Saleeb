import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';

/// The business rules of the hierarchy, as pure code over [OrgTables].
///
/// Every operation validates the target, keeps referential integrity, ends
/// (never deletes) replaced assignments so history is preserved, and writes an
/// audit row. They return an [OrgOutcome] whose error is a translation key.
/// *Who may call them* is decided by the repository (authorization), not here:
/// this layer is exactly what the production backend must re-implement.
class OrgRules {
  OrgRules({
    required this.t,
    required this.families,
    required this.person,
    required this.now,
    required this.nextId,
    required this.setRole,
    required this.setFamily,
  });

  final OrgTables t;
  final List<Map<String, dynamic>> families;
  final PersonLookup person;
  final DateTime Function() now;
  final String Function(String prefix) nextId;

  /// Changes a staff account's role (secretary hand-over).
  final void Function(String userId, UserRole role) setRole;

  /// Changes a person's family (cross-family transfer).
  final void Function(String userId, String? familyId) setFamily;

  Map<String, dynamic>? family(String? id) {
    for (final f in families) {
      if (f['id'] == id) return f;
    }
    return null;
  }

  String get _stamp => now().toIso8601String();

  void audit(String actor, String action, {String? familyId, String? targetId, String detail = ''}) {
    t.audit.insert(0, {'id': nextId('AUD'), 'at': _stamp, 'actorId': actor, 'action': action, 'familyId': familyId, 'targetId': targetId, 'detail': detail});
    if (t.audit.length > 500) t.audit.removeRange(500, t.audit.length);
  }

  // ------------------------------------------------------------ names

  String? _nameError(String raw) {
    final n = raw.trim();
    if (n.length < 2) return 'org.err.name';
    if (n.length > 60) return 'org.err.nameLong';
    return null;
  }

  bool _taken(Iterable<Map<String, dynamic>> siblings, String name, {String? ignoreId}) => siblings.any((s) => s['id'] != ignoreId && s['status'] != OrgTables.archived && (s['name'] as String).trim().toLowerCase() == name.trim().toLowerCase());

  // ------------------------------------------------------------ stages

  OrgOutcome createStage(String actor, String familyId, String name, {String description = ''}) {
    final fam = family(familyId);
    if (fam == null) return const OrgOutcome.fail('org.err.notFound');
    if (fam['enabled'] == false) return const OrgOutcome.fail('org.err.familyInactive');
    final bad = _nameError(name);
    if (bad != null) return OrgOutcome.fail(bad);
    if (_taken(t.stagesOfFamily(familyId), name)) return const OrgOutcome.fail('org.err.stageNameTaken');
    final order = t.stagesOfFamily(familyId).fold<int>(0, (m, s) => ((s['order'] as int?) ?? 0) > m ? s['order'] as int : m) + 1;
    final id = nextId('STG');
    t.stages.add({'id': id, 'familyId': familyId, 'name': name.trim(), 'description': description.trim(), 'order': order, 'status': OrgTables.active, 'createdAt': _stamp, 'updatedAt': _stamp});
    audit(actor, 'stage.create', familyId: familyId, targetId: id, detail: name.trim());
    return OrgOutcome.ok(id);
  }

  OrgOutcome updateStage(String actor, String stageId, String name, {String description = ''}) {
    final s = t.stageById(stageId);
    if (s == null) return const OrgOutcome.fail('org.err.notFound');
    final bad = _nameError(name);
    if (bad != null) return OrgOutcome.fail(bad);
    if (_taken(t.stagesOfFamily(s['familyId'] as String), name, ignoreId: stageId)) return const OrgOutcome.fail('org.err.stageNameTaken');
    s
      ..['name'] = name.trim()
      ..['description'] = description.trim()
      ..['updatedAt'] = _stamp;
    audit(actor, 'stage.update', familyId: s['familyId'] as String?, targetId: stageId, detail: name.trim());
    return OrgOutcome.ok(stageId);
  }

  /// Deactivating/archiving a stage needs all its groups to be empty of
  /// students (move them first); the groups follow the stage and come back
  /// with it on re-activation.
  OrgOutcome setStageStatus(String actor, String stageId, OrgStatus status) {
    final s = t.stageById(stageId);
    if (s == null) return const OrgOutcome.fail('org.err.notFound');
    if (s['status'] == status.name) return OrgOutcome.ok(stageId);
    final groups = t.groupsOfStage(stageId).toList();
    if (status != OrgStatus.active) {
      for (final g in groups) {
        if (g['status'] == OrgTables.active && t.studentsOfGroup(g['id'] as String).isNotEmpty) return const OrgOutcome.fail('org.err.hasStudents');
      }
      for (final g in groups) {
        if (g['status'] == OrgTables.active) {
          g
            ..['status'] = status.name
            ..['cascade'] = true;
        }
      }
    } else {
      final fam = family(s['familyId'] as String?);
      if (fam != null && fam['enabled'] == false) return const OrgOutcome.fail('org.err.familyInactive');
      for (final g in groups) {
        if (g['cascade'] == true) {
          g
            ..['status'] = OrgTables.active
            ..remove('cascade');
        }
      }
    }
    s
      ..['status'] = status.name
      ..['updatedAt'] = _stamp;
    audit(actor, 'stage.${status.name}', familyId: s['familyId'] as String?, targetId: stageId);
    return OrgOutcome.ok(stageId);
  }

  // ------------------------------------------------------------ groups

  OrgOutcome createGroup(String actor, String stageId, String name, {String description = ''}) {
    final s = t.stageById(stageId);
    if (s == null) return const OrgOutcome.fail('org.err.notFound');
    if (s['status'] != OrgTables.active) return const OrgOutcome.fail('org.err.stageInactive');
    final bad = _nameError(name);
    if (bad != null) return OrgOutcome.fail(bad);
    if (_taken(t.groupsOfStage(stageId), name)) return const OrgOutcome.fail('org.err.groupNameTaken');
    final order = t.groupsOfStage(stageId).fold<int>(0, (m, g) => ((g['order'] as int?) ?? 0) > m ? g['order'] as int : m) + 1;
    final id = nextId('GRP');
    t.groups.add({
      'id': id,
      'familyId': s['familyId'],
      'stageId': stageId,
      'name': name.trim(),
      'description': description.trim(),
      'order': order,
      'status': OrgTables.active,
      'meetingWeekday': 5,
      'meetingTime': '18:00',
      'createdAt': _stamp,
      'updatedAt': _stamp,
    });
    audit(actor, 'group.create', familyId: s['familyId'] as String?, targetId: id, detail: name.trim());
    return OrgOutcome.ok(id);
  }

  OrgOutcome updateGroup(String actor, String groupId, String name, {String description = ''}) {
    final g = t.groupById(groupId);
    if (g == null) return const OrgOutcome.fail('org.err.notFound');
    final bad = _nameError(name);
    if (bad != null) return OrgOutcome.fail(bad);
    if (_taken(t.groupsOfStage(g['stageId'] as String), name, ignoreId: groupId)) return const OrgOutcome.fail('org.err.groupNameTaken');
    g
      ..['name'] = name.trim()
      ..['description'] = description.trim()
      ..['updatedAt'] = _stamp;
    audit(actor, 'group.update', familyId: g['familyId'] as String?, targetId: groupId, detail: name.trim());
    return OrgOutcome.ok(groupId);
  }

  OrgOutcome setGroupStatus(String actor, String groupId, OrgStatus status) {
    final g = t.groupById(groupId);
    if (g == null) return const OrgOutcome.fail('org.err.notFound');
    if (g['status'] == status.name) return OrgOutcome.ok(groupId);
    if (status != OrgStatus.active) {
      if (t.studentsOfGroup(groupId).isNotEmpty) return const OrgOutcome.fail('org.err.hasStudents');
    } else if (t.stageById(g['stageId'] as String?)?['status'] != OrgTables.active) {
      return const OrgOutcome.fail('org.err.stageInactive');
    }
    g
      ..['status'] = status.name
      ..remove('cascade')
      ..['updatedAt'] = _stamp;
    audit(actor, 'group.${status.name}', familyId: g['familyId'] as String?, targetId: groupId);
    return OrgOutcome.ok(groupId);
  }

  // ------------------------------------------------------------ staff in groups

  Map<String, dynamic>? _activeGroup(String groupId) {
    final g = t.groupById(groupId);
    return g != null && g['status'] == OrgTables.active ? g : null;
  }

  OrgOutcome _addStaff(String actor, List<Map<String, dynamic>> table, String prefix, String groupId, String userId, UserRole role, String action) {
    final g = t.groupById(groupId);
    if (g == null) return const OrgOutcome.fail('org.err.notFound');
    if (_activeGroup(groupId) == null) return const OrgOutcome.fail('org.err.groupInactive');
    final p = person(userId);
    if (p == null) return const OrgOutcome.fail('org.err.notFound');
    if (p.role != role) return OrgOutcome.fail(role == UserRole.assistantSecretary ? 'org.err.roleAssistant' : 'org.err.roleServant');
    if (!p.active) return const OrgOutcome.fail('org.err.userInactive');
    if (p.familyId != g['familyId']) return const OrgOutcome.fail('org.err.otherFamily');
    if (table.any((r) => r['groupId'] == groupId && r['userId'] == userId && OrgTables.isActive(r))) return const OrgOutcome.fail('org.err.alreadyAssigned');
    final id = nextId(prefix);
    table.add({'id': id, 'groupId': groupId, 'userId': userId, 'assignedAt': _stamp, 'status': OrgTables.active});
    audit(actor, action, familyId: g['familyId'] as String?, targetId: userId, detail: groupId);
    return OrgOutcome.ok(id);
  }

  OrgOutcome _endStaff(String actor, List<Map<String, dynamic>> table, String groupId, String userId, String action) {
    final rows = [for (final r in table) if (r['groupId'] == groupId && r['userId'] == userId && OrgTables.isActive(r)) r];
    if (rows.isEmpty) return const OrgOutcome.fail('org.err.notAssigned');
    for (final r in rows) {
      r
        ..['status'] = OrgTables.ended
        ..['endedAt'] = _stamp;
    }
    audit(actor, action, familyId: t.groupById(groupId)?['familyId'] as String?, targetId: userId, detail: groupId);
    return const OrgOutcome.ok();
  }

  /// A group can have any number of assistants and an assistant any number of groups.
  OrgOutcome assignAssistant(String actor, String groupId, String userId) => _addStaff(actor, t.groupAssistants, 'GA', groupId, userId, UserRole.assistantSecretary, 'assistant.assign');

  /// Removing an assistant from one group never touches their other groups.
  OrgOutcome unassignAssistant(String actor, String groupId, String userId) => _endStaff(actor, t.groupAssistants, groupId, userId, 'assistant.unassign');

  OrgOutcome assignServant(String actor, String groupId, String userId) => _addStaff(actor, t.groupServants, 'GS', groupId, userId, UserRole.servant, 'servant.assign');

  /// A servant with students can only leave when their students go to
  /// [moveStudentsTo] (another servant of the same group).
  OrgOutcome unassignServant(String actor, String groupId, String userId, {String? moveStudentsTo}) {
    final mine = t.studentsOfServant(userId, groupId: groupId);
    if (mine.isNotEmpty) {
      if (moveStudentsTo == null) return const OrgOutcome.fail('org.err.servantHasStudents');
      if (moveStudentsTo == userId || !t.servantsOf(groupId).contains(moveStudentsTo)) return const OrgOutcome.fail('org.err.servantNotInGroup');
      for (final s in mine) {
        _replaceAssignment(actor, s, groupId, moveStudentsTo, 'servant.leave');
      }
    }
    return _endStaff(actor, t.groupServants, groupId, userId, 'servant.unassign');
  }

  /// Moves a servant to another group of the same family, with their students
  /// by default.
  OrgOutcome moveServant(String actor, String userId, String fromGroupId, String toGroupId, {bool withStudents = true}) {
    if (fromGroupId == toGroupId) return const OrgOutcome.fail('org.err.sameAssignment');
    final from = t.groupById(fromGroupId);
    final to = t.groupById(toGroupId);
    if (from == null || to == null) return const OrgOutcome.fail('org.err.notFound');
    if (!t.servantsOf(fromGroupId).contains(userId)) return const OrgOutcome.fail('org.err.notAssigned');
    if (from['familyId'] != to['familyId']) return const OrgOutcome.fail('org.err.otherFamily');
    final mine = t.studentsOfServant(userId, groupId: fromGroupId);
    if (mine.isNotEmpty && !withStudents) return const OrgOutcome.fail('org.err.servantHasStudents');
    if (!t.servantsOf(toGroupId).contains(userId)) {
      final add = assignServant(actor, toGroupId, userId);
      if (!add.ok) return add;
    }
    for (final s in mine) {
      _replaceAssignment(actor, s, toGroupId, userId, 'servant.move');
    }
    return _endStaff(actor, t.groupServants, fromGroupId, userId, 'servant.move');
  }

  // ------------------------------------------------------------ students

  /// Ends the current assignment of [studentId] and writes a new one. History
  /// rows stay, so attendance and reports of the old group remain readable.
  void _replaceAssignment(String actor, String studentId, String groupId, String? servantId, String reason) {
    for (final r in t.studentAssignments) {
      if (r['studentId'] == studentId && OrgTables.isActive(r)) {
        r
          ..['status'] = OrgTables.ended
          ..['endedAt'] = _stamp
          ..['endReason'] = reason;
      }
    }
    t.studentAssignments.add({'id': nextId('SA'), 'studentId': studentId, 'servantId': servantId, 'groupId': groupId, 'assignedAt': _stamp, 'isPrimary': true, 'status': OrgTables.active});
  }

  /// Places or transfers a student: another servant, another group of the
  /// stage, another stage, or (with [allowCrossFamily]) another family.
  OrgOutcome placeStudent(String actor, String studentId, String groupId, {String? servantId, bool allowCrossFamily = false}) {
    final g = t.groupById(groupId);
    final p = person(studentId);
    if (g == null || p == null) return const OrgOutcome.fail('org.err.notFound');
    if (p.role != UserRole.student) return const OrgOutcome.fail('org.err.roleStudent');
    if (_activeGroup(groupId) == null) return const OrgOutcome.fail('org.err.groupInactive');
    final crossFamily = p.familyId != g['familyId'];
    if (crossFamily && !allowCrossFamily) return const OrgOutcome.fail('org.err.otherFamily');
    if (servantId != null && !t.servantsOf(groupId).contains(servantId)) return const OrgOutcome.fail('org.err.servantNotInGroup');
    final current = t.assignmentOf(studentId);
    if (current != null && current['groupId'] == groupId && current['servantId'] == servantId) return const OrgOutcome.fail('org.err.sameAssignment');
    final fromGroup = current?['groupId'];
    _replaceAssignment(actor, studentId, groupId, servantId, current == null ? 'assign' : 'transfer');
    if (crossFamily) setFamily(studentId, g['familyId'] as String?);
    audit(actor, current == null ? 'student.assign' : 'student.transfer', familyId: g['familyId'] as String?, targetId: studentId, detail: '${fromGroup ?? '-'}>$groupId${servantId == null ? '' : ' @ $servantId'}');
    return const OrgOutcome.ok();
  }

  /// Ends a student's placement (they stay a family member, "unplaced").
  OrgOutcome unplaceStudent(String actor, String studentId) {
    final current = t.assignmentOf(studentId);
    if (current == null) return const OrgOutcome.fail('org.err.notAssigned');
    for (final r in t.studentAssignments) {
      if (r['studentId'] == studentId && OrgTables.isActive(r)) {
        r
          ..['status'] = OrgTables.ended
          ..['endedAt'] = _stamp
          ..['endReason'] = 'unplace';
      }
    }
    audit(actor, 'student.unplace', familyId: t.groupById(current['groupId'] as String?)?['familyId'] as String?, targetId: studentId);
    return const OrgOutcome.ok();
  }

  // ------------------------------------------------------------ secretary

  /// Assigns (or clears, with `null`) the secretary of a family.
  ///
  /// The previous secretary becomes an assistant secretary of the family (no
  /// group yet). The new one becomes the secretary; any group duty they had
  /// ends because the secretary covers the whole family.
  OrgOutcome changeSecretary(String actor, String familyId, String? userId) {
    final fam = family(familyId);
    if (fam == null) return const OrgOutcome.fail('org.err.notFound');
    final old = fam['secretaryUserId'] as String?;
    if (old == userId) return const OrgOutcome.fail('org.err.sameSecretary');
    if (userId != null) {
      final p = person(userId);
      if (p == null) return const OrgOutcome.fail('org.err.notFound');
      if (p.role == UserRole.student || p.role == UserRole.admin) return const OrgOutcome.fail('org.err.roleSecretary');
      if (!p.active) return const OrgOutcome.fail('org.err.userInactive');
      for (final f in families) {
        if (f['id'] != familyId && f['secretaryUserId'] == userId) return const OrgOutcome.fail('org.err.secretaryElsewhere');
      }
      if (t.groupsOfServant(userId).any((g) => t.studentsOfServant(userId, groupId: g).isNotEmpty)) return const OrgOutcome.fail('org.err.servantHasStudents');
      for (final r in [...t.groupAssistants, ...t.groupServants]) {
        if (r['userId'] == userId && OrgTables.isActive(r)) {
          r
            ..['status'] = OrgTables.ended
            ..['endedAt'] = _stamp;
        }
      }
      setRole(userId, UserRole.secretary);
      setFamily(userId, familyId);
    }
    if (old != null) setRole(old, UserRole.assistantSecretary);
    fam['secretaryUserId'] = userId;
    audit(actor, 'family.secretary', familyId: familyId, targetId: userId, detail: old ?? '-');
    return const OrgOutcome.ok();
  }

  // ------------------------------------------------------------ leaving a family

  /// `null` when [userId] may leave their family now; otherwise the reason.
  String? leaveFamilyBlocker(String userId) {
    final p = person(userId);
    if (p == null) return null;
    if (p.role == UserRole.servant && t.groupsOfServant(userId).any((g) => t.studentsOfServant(userId, groupId: g).isNotEmpty)) return 'org.err.servantHasStudents';
    return null;
  }

  /// Ends every placement of [userId] (called when they leave or change family).
  void endPlacements(String actor, String userId, {String reason = 'leave'}) {
    for (final r in [...t.groupAssistants, ...t.groupServants]) {
      if (r['userId'] == userId && OrgTables.isActive(r)) {
        r
          ..['status'] = OrgTables.ended
          ..['endedAt'] = _stamp;
      }
    }
    for (final r in t.studentAssignments) {
      if (r['studentId'] == userId && OrgTables.isActive(r)) {
        r
          ..['status'] = OrgTables.ended
          ..['endedAt'] = _stamp
          ..['endReason'] = reason;
      }
    }
    for (final f in families) {
      if (f['secretaryUserId'] == userId) f['secretaryUserId'] = null;
    }
    audit(actor, 'member.$reason', targetId: userId);
  }
}
