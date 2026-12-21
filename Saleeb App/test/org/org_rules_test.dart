import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/domain/org_access.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/features/org/domain/org_rules.dart';

/// Pure tests of the hierarchy rules (no Flutter, no database).
void main() {
  late OrgTables t;
  late List<Map<String, dynamic>> families;
  late Map<String, OrgPerson> people;
  late OrgRules rules;
  var seq = 0;

  OrgPerson p(String id, UserRole r, String fam) => OrgPerson(id: id, name: id, role: r, familyId: fam);

  setUp(() {
    seq = 0;
    families = [
      {'id': 'FAM-001', 'name': 'أسرتي', 'secretaryUserId': 'SEC-1', 'enabled': true},
      {'id': 'FAM-002', 'name': 'العذراء', 'secretaryUserId': null, 'enabled': true},
    ];
    people = {
      'SEC-1': p('SEC-1', UserRole.secretary, 'FAM-001'),
      'AST-1': p('AST-1', UserRole.assistantSecretary, 'FAM-001'),
      'AST-2': p('AST-2', UserRole.assistantSecretary, 'FAM-001'),
      'SRV-A': p('SRV-A', UserRole.servant, 'FAM-001'),
      'SRV-B': p('SRV-B', UserRole.servant, 'FAM-001'),
      'SRV-X': p('SRV-X', UserRole.servant, 'FAM-002'),
      'STU-1': p('STU-1', UserRole.student, 'FAM-001'),
      'STU-2': p('STU-2', UserRole.student, 'FAM-001'),
      'STU-3': p('STU-3', UserRole.student, 'FAM-002'),
    };
    t = OrgTables(
      stages: [
        {'id': 'ST-1', 'familyId': 'FAM-001', 'name': 'إعدادي', 'status': 'active'},
        {'id': 'ST-2', 'familyId': 'FAM-001', 'name': 'ثانوي', 'status': 'active'},
        {'id': 'ST-X', 'familyId': 'FAM-002', 'name': 'إعدادي', 'status': 'active'},
      ],
      groups: [
        {'id': 'G-1', 'familyId': 'FAM-001', 'stageId': 'ST-1', 'name': 'مجموعة أ', 'status': 'active'},
        {'id': 'G-2', 'familyId': 'FAM-001', 'stageId': 'ST-1', 'name': 'مجموعة ب', 'status': 'active'},
        {'id': 'G-3', 'familyId': 'FAM-001', 'stageId': 'ST-2', 'name': 'مجموعة أ', 'status': 'active'},
        {'id': 'G-X', 'familyId': 'FAM-002', 'stageId': 'ST-X', 'name': 'مجموعة أ', 'status': 'active'},
      ],
    );
    rules = OrgRules(
      t: t,
      families: families,
      person: (id) => people[id],
      now: () => DateTime(2026, 12, 12, 10),
      nextId: (prefix) => '$prefix-${++seq}',
      setRole: (id, role) => people[id] = OrgPerson(id: id, name: id, role: role, familyId: people[id]?.familyId),
      setFamily: (id, fam) => people[id] = OrgPerson(id: id, name: id, role: people[id]!.role, familyId: fam),
    );
  });

  group('stages & groups', () {
    test('the same stage name may exist in two families, not twice in one', () {
      expect(rules.createStage('A', 'FAM-002', 'ثانوي').ok, isTrue);
      expect(rules.createStage('A', 'FAM-001', 'إعدادي').error, 'org.err.stageNameTaken');
      expect(rules.createStage('A', 'FAM-001', ' ').error, 'org.err.name');
      expect(t.stagesOfFamily('FAM-002').length, 2);
    });

    test('a group needs an active stage; names are unique per stage only', () {
      expect(rules.createGroup('A', 'ST-1', 'مجموعة أ').error, 'org.err.groupNameTaken');
      expect(rules.createGroup('A', 'ST-2', 'مجموعة ب').ok, isTrue);
      expect(rules.setStageStatus('A', 'ST-2', OrgStatus.archived).ok, isTrue);
      expect(rules.createGroup('A', 'ST-2', 'مجموعة ج').error, 'org.err.stageInactive');
    });

    test('a stage or group with active students cannot be archived', () {
      rules.placeStudent('A', 'STU-1', 'G-1');
      expect(rules.setGroupStatus('A', 'G-1', OrgStatus.archived).error, 'org.err.hasStudents');
      expect(rules.setStageStatus('A', 'ST-1', OrgStatus.archived).error, 'org.err.hasStudents');
      rules.unplaceStudent('A', 'STU-1');
      expect(rules.setStageStatus('A', 'ST-1', OrgStatus.archived).ok, isTrue);
      expect(t.groupById('G-1')!['status'], isNot('active'));
      // archiving is reversible and nothing was deleted
      expect(rules.setStageStatus('A', 'ST-1', OrgStatus.active).ok, isTrue);
      expect(t.groupById('G-1')!['status'], 'active');
    });
  });

  group('assistants (many-to-many)', () {
    test('a group has several assistants and an assistant several groups', () {
      expect(rules.assignAssistant('A', 'G-1', 'AST-1').ok, isTrue);
      expect(rules.assignAssistant('A', 'G-1', 'AST-2').ok, isTrue);
      expect(rules.assignAssistant('A', 'G-2', 'AST-1').ok, isTrue);
      expect(t.assistantsOf('G-1'), ['AST-1', 'AST-2']);
      expect(t.groupsOfAssistant('AST-1'), ['G-1', 'G-2']);
    });

    test('removing from one group keeps the others, and the row is kept as history', () {
      rules.assignAssistant('A', 'G-1', 'AST-1');
      rules.assignAssistant('A', 'G-2', 'AST-1');
      expect(rules.unassignAssistant('A', 'G-1', 'AST-1').ok, isTrue);
      expect(t.groupsOfAssistant('AST-1'), ['G-2']);
      expect(t.groupAssistants.where((r) => r['status'] == 'ended').length, 1);
      expect(rules.unassignAssistant('A', 'G-1', 'AST-1').error, 'org.err.notAssigned');
    });

    test('validates role, family and duplicates', () {
      expect(rules.assignAssistant('A', 'G-1', 'SRV-A').error, 'org.err.roleAssistant');
      expect(rules.assignAssistant('A', 'G-X', 'AST-1').error, 'org.err.otherFamily');
      rules.assignAssistant('A', 'G-1', 'AST-1');
      expect(rules.assignAssistant('A', 'G-1', 'AST-1').error, 'org.err.alreadyAssigned');
      expect(rules.assignAssistant('A', 'G-1', 'NOPE').error, 'org.err.notFound');
    });
  });

  group('servants & students', () {
    setUp(() {
      rules.assignServant('A', 'G-1', 'SRV-A');
      rules.assignServant('A', 'G-1', 'SRV-B');
      rules.assignServant('A', 'G-2', 'SRV-B');
    });

    test('one primary servant per student; transfer ends the old row', () {
      expect(rules.placeStudent('A', 'STU-1', 'G-1', servantId: 'SRV-A').ok, isTrue);
      expect(t.assignmentOf('STU-1')!['servantId'], 'SRV-A');
      expect(rules.placeStudent('A', 'STU-1', 'G-1', servantId: 'SRV-A').error, 'org.err.sameAssignment');
      expect(rules.placeStudent('A', 'STU-1', 'G-2', servantId: 'SRV-B').ok, isTrue);
      expect(t.assignmentOf('STU-1')!['groupId'], 'G-2');
      expect(t.studentAssignments.where((r) => r['studentId'] == 'STU-1').length, 2);
      expect(t.studentAssignments.where((r) => r['studentId'] == 'STU-1' && r['status'] == 'ended').length, 1);
      expect(t.studentsOfServant('SRV-A'), isEmpty);
    });

    test('the servant must belong to the target group; other families need allowCrossFamily', () {
      expect(rules.placeStudent('A', 'STU-1', 'G-3', servantId: 'SRV-A').error, 'org.err.servantNotInGroup');
      expect(rules.placeStudent('A', 'STU-1', 'G-X').error, 'org.err.otherFamily');
      expect(rules.placeStudent('A', 'STU-1', 'G-X', allowCrossFamily: true).ok, isTrue);
      expect(people['STU-1']!.familyId, 'FAM-002');
      expect(rules.placeStudent('A', 'SRV-A', 'G-1').error, 'org.err.roleStudent');
    });

    test('a servant with students leaves only by handing them over', () {
      rules.placeStudent('A', 'STU-1', 'G-1', servantId: 'SRV-A');
      expect(rules.unassignServant('A', 'G-1', 'SRV-A').error, 'org.err.servantHasStudents');
      expect(rules.unassignServant('A', 'G-1', 'SRV-A', moveStudentsTo: 'SRV-X').error, 'org.err.servantNotInGroup');
      expect(rules.unassignServant('A', 'G-1', 'SRV-A', moveStudentsTo: 'SRV-B').ok, isTrue);
      expect(t.assignmentOf('STU-1')!['servantId'], 'SRV-B');
      expect(t.servantsOf('G-1'), ['SRV-B']);
    });

    test('moving a servant carries their students', () {
      rules.placeStudent('A', 'STU-1', 'G-1', servantId: 'SRV-A');
      expect(rules.moveServant('A', 'SRV-A', 'G-1', 'G-3').ok, isTrue);
      expect(t.groupsOfServant('SRV-A'), ['G-3']);
      expect(t.assignmentOf('STU-1')!['groupId'], 'G-3');
      expect(rules.moveServant('A', 'SRV-A', 'G-3', 'G-X').error, 'org.err.otherFamily');
    });

    test('unplace keeps the history row', () {
      rules.placeStudent('A', 'STU-2', 'G-1');
      expect(rules.unplaceStudent('A', 'STU-2').ok, isTrue);
      expect(t.assignmentOf('STU-2'), isNull);
      expect(t.studentAssignments.single['endReason'], 'unplace');
    });
  });

  group('secretary', () {
    test('the old secretary becomes an assistant; the new one is promoted', () {
      expect(rules.changeSecretary('ADM', 'FAM-001', 'SRV-B').ok, isTrue);
      expect(families.first['secretaryUserId'], 'SRV-B');
      expect(people['SRV-B']!.role, UserRole.secretary);
      expect(people['SEC-1']!.role, UserRole.assistantSecretary);
      expect(rules.changeSecretary('ADM', 'FAM-001', 'SRV-B').error, 'org.err.sameSecretary');
    });

    test('blocked for students, secretaries of another family and servants with students', () {
      expect(rules.changeSecretary('ADM', 'FAM-002', 'STU-3').error, 'org.err.roleSecretary');
      expect(rules.changeSecretary('ADM', 'FAM-002', 'SEC-1').error, 'org.err.secretaryElsewhere');
      rules.assignServant('A', 'G-1', 'SRV-A');
      rules.placeStudent('A', 'STU-1', 'G-1', servantId: 'SRV-A');
      expect(rules.changeSecretary('ADM', 'FAM-001', 'SRV-A').error, 'org.err.servantHasStudents');
    });

    test('every change is audited', () {
      rules.changeSecretary('ADM', 'FAM-001', null);
      expect(t.audit.first['action'], 'family.secretary');
      expect(t.audit.first['actorId'], 'ADM');
    });
  });

  group('default org actions', () {
    test('secretary structures their family, assistant only assigns, others nothing', () {
      expect(OrgPolicy.defaultAllows(UserRole.secretary, 'manage_stages'), isTrue);
      expect(OrgPolicy.defaultAllows(UserRole.secretary, 'change_secretary'), isFalse);
      expect(OrgPolicy.defaultAllows(UserRole.assistantSecretary, 'assign_students'), isTrue);
      expect(OrgPolicy.defaultAllows(UserRole.assistantSecretary, 'manage_stages'), isFalse);
      expect(OrgPolicy.defaultAllows(UserRole.servant, 'view'), isFalse);
      expect(OrgPolicy.defaultAllows(UserRole.student, 'view'), isFalse);
    });
  });

  group('student scope', () {
    AppUser u(String id, UserRole r, {String fam = 'FAM-001', List<String> classes = const []}) => AppUser(id: id, role: r, fullName: id, displayName: id, phone: '0', familyId: fam, churchId: 'CH-001', classIds: classes);

    test('servant sees only assigned students; assistant sees their groups; secretary the family', () {
      rules.assignServant('A', 'G-1', 'SRV-A');
      rules.assignServant('A', 'G-1', 'SRV-B');
      rules.placeStudent('A', 'STU-1', 'G-1', servantId: 'SRV-A');
      rules.placeStudent('A', 'STU-2', 'G-1', servantId: 'SRV-B');
      final s1 = {'id': 'STU-1', 'familyId': 'FAM-001', 'classId': 'G-1'};
      final s3 = {'id': 'STU-3', 'familyId': 'FAM-002'};
      expect(studentInScope(u('SRV-A', UserRole.servant, classes: ['G-1']), t, Permission.viewStudents, s1), isTrue);
      expect(studentInScope(u('SRV-B', UserRole.servant, classes: ['G-1']), t, Permission.viewStudents, s1), isFalse);
      expect(studentInScope(u('AST-2', UserRole.assistantSecretary, classes: ['G-1']), t, Permission.viewStudents, s1), isTrue);
      expect(studentInScope(u('AST-2', UserRole.assistantSecretary, classes: ['G-2']), t, Permission.viewStudents, s1), isFalse);
      expect(studentInScope(u('SEC-1', UserRole.secretary), t, Permission.viewStudents, s1), isTrue);
      expect(studentInScope(u('SEC-1', UserRole.secretary), t, Permission.viewStudents, s3), isFalse);
      expect(studentInScope(u('ADM', UserRole.admin), t, Permission.viewStudents, s3), isTrue);
      expect(studentInScope(u('STU-1', UserRole.student), t, Permission.viewStudents, s1), isFalse);
    });
  });
}
