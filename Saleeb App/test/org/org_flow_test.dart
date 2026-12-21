import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/org/data/remote_org_repository.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/features/org/domain/org_repository.dart';

import '../helpers/test_harness.dart';

const _servantUser = AppUser(
  id: 'sv-1',
  role: UserRole.servant,
  fullName: 'Servant One',
  displayName: 'Servant',
  accountId: 'SEC-1002',
  familyId: 'fam-1',
);

/// Registers the full `tree()` call sequence for family `fam-1`.
void _treeRoutes(
  FakeApi fake, {
  int assistants = 1,
  int servants = 2,
  int students = 5,
  int points = 10,
  num? attendanceRate = 80,
}) {
  fake.json('GET', 'families', {
    'items': [
      {
        'id': 'fam-1',
        'name': 'St Mary',
        'description': 'Main family',
        'logo': '/logo.png',
        'enabled': true,
        'stats': {
          'assistants': assistants,
          'servants': servants,
          'students': students,
          'points': points,
          'attendanceRate': attendanceRate,
        },
      },
    ],
    'hasNext': false,
  });
  fake.json('GET', 'families/fam-1/org/tree', [
    {
      'id': 'st-1',
      'name': 'Stage One',
      'groups': [
        {'id': 'g-1', 'name': 'Group One'},
      ],
    },
  ]);
  fake.json('GET', 'families/fam-1/stages', [
    {'id': 'st-1', 'name': 'Stage One', 'order': 2, 'status': 'inactive'},
  ]);
  fake.json('GET', 'families/fam-1/groups', {
    'items': [
      {'id': 'g-1', 'name': 'Group One', 'stageId': 'st-1', 'order': 3, 'status': 'archived'},
    ],
    'hasNext': false,
  });
  fake.json('GET', 'families/fam-1/groups/g-1/members', {
    'items': [
      {'userId': 'a-1', 'name': 'Assistant', 'role': 'assistant_secretary', 'avatar': '/as.png'},
      {'userId': 'sv-1', 'name': 'Servant', 'role': 'servant'},
      {'userId': 's-1', 'name': 'Student One', 'role': 'student', 'servantId': 'sv-1'},
      {'userId': 's-2', 'name': 'Student Two', 'role': 'student', 'servantId': 'sv-1', 'active': false},
      {'userId': 's-3', 'name': 'Student Three', 'role': 'student', 'servantId': 'sv-missing'},
      {'id': 's-4', 'fullName': 'Student Four', 'role': 'student'},
    ],
    'hasNext': false,
  });
  fake.json('GET', 'accounts', {
    'items': [
      {'id': 'sec-1', 'fullName': 'Secretary', 'role': 'secretary'},
    ],
    'hasNext': false,
  });
  fake.json('GET', 'accounts', {
    'items': [
      {'id': 's-1', 'fullName': 'Student One', 'role': 'student'},
      {'id': 's-2', 'fullName': 'Student Two', 'role': 'student'},
      {'id': 's-3', 'fullName': 'Student Three', 'role': 'student'},
      {'id': 's-4', 'fullName': 'Student Four', 'role': 'student'},
      {'id': 's-5', 'fullName': 'Student Five', 'role': 'student'},
    ],
    'hasNext': false,
  });
}

void main() {
  late FakeApi fake;
  late RemoteOrgRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteOrgRepository(testDio(fake));
  });

  test('tree maps family, stages, groups, memberships, unplaced students and stats', () async {
    _treeRoutes(fake);
    final rows = (await repo.tree(adminUser)).valueOrNull!;
    expect(rows, hasLength(1));
    final fam = rows.single;
    expect(fam.familyId, 'fam-1');
    expect(fam.name, 'St Mary');
    expect(fam.description, 'Main family');
    expect(fam.logo, '/logo.png');
    expect(fam.enabled, isTrue);
    expect(fam.secretary!.id, 'sec-1');
    expect(fam.secretary!.name, 'Secretary');
    expect(fam.secretary!.role, UserRole.secretary);
    expect(fam.secretary!.familyId, 'fam-1');
    expect(fam.stages, hasLength(1));

    final stage = fam.stages.single;
    expect(stage.stage.id, 'st-1');
    expect(stage.stage.name, 'Stage One');
    expect(stage.stage.order, 2);
    expect(stage.stage.status, OrgStatus.inactive);
    expect(stage.stage.familyId, 'fam-1');
    expect(stage.groups, hasLength(1));

    final group = stage.groups.single;
    expect(group.group.id, 'g-1');
    expect(group.group.familyId, 'fam-1');
    expect(group.group.stageId, 'st-1');
    expect(group.group.name, 'Group One');
    expect(group.group.order, 3);
    expect(group.group.status, OrgStatus.archived);
    expect(group.assistants.single.id, 'a-1');
    expect(group.assistants.single.role, UserRole.assistantSecretary);
    expect(group.assistants.single.avatar, '/as.png');
    expect(group.servants, hasLength(1));
    expect(group.servants.single.person.id, 'sv-1');
    expect(group.servants.single.students.map((s) => s.id), ['s-1', 's-2']);
    expect(group.servants.single.students.last.active, isFalse);
    expect(group.unassigned.map((s) => s.id), ['s-3', 's-4']);
    expect(group.unassigned.last.name, 'Student Four', reason: 'falls back to fullName');
    expect(group.studentCount, 4);
    expect(stage.studentCount, 4);

    expect(fam.unplaced.map((s) => s.id), ['s-5']);
    expect(fam.unplaced.single.familyId, 'fam-1');
    expect(fam.stats.stages, 1);
    expect(fam.stats.groups, 1);
    expect(fam.stats.assistants, 1);
    expect(fam.stats.servants, 2);
    expect(fam.stats.students, 5);
    expect(fam.stats.points, 10);
    expect(fam.stats.attendanceRate, closeTo(0.8, 1e-9));
  });

  test('tree handles missing stats, null attendance rate and family filter', () async {
    fake.json('GET', 'families', {
      'items': [
        {
          'id': 'fam-1',
          'name': 'One',
          'enabled': false,
          'stats': {'attendanceRate': -1},
        },
        {
          'id': 'fam-2',
          'name': 'Two',
          'stats': {'attendanceRate': 0},
        },
      ],
      'hasNext': false,
    });
    // fam-1 is filtered out by familyId=fam-2, so its tree is never requested.
    fake.json('GET', 'families/fam-2/org/tree', <Object?>[]);
    fake.json('GET', 'families/fam-2/stages', <Object?>[]);
    fake.json('GET', 'families/fam-2/groups', {'items': [], 'hasNext': false});
    fake.json('GET', 'accounts', {'items': [], 'hasNext': false});
    fake.json('GET', 'accounts', {'items': [], 'hasNext': false});

    final rows = (await repo.tree(adminUser, familyId: 'fam-2')).valueOrNull!;
    expect(rows.map((f) => f.familyId), ['fam-2']);
    final fam = rows.single;
    expect(fam.enabled, isTrue, reason: 'missing enabled defaults to true');
    expect(fam.description, '');
    expect(fam.logo, isNull);
    expect(fam.secretary, isNull);
    expect(fam.stages, isEmpty);
    expect(fam.unplaced, isEmpty);
    expect(fam.stats.attendanceRate, 0);
    expect(fake.sent('GET', 'families/fam-1/org/tree'), isEmpty);

    fake.routes.clear();
    fake.json('GET', 'families', {
      'items': [
        {'id': 'fam-3', 'name': 'Three', 'stats': {'attendanceRate': -1}},
      ],
      'hasNext': false,
    });
    fake.json('GET', 'families/fam-3/org/tree', <Object?>[]);
    fake.json('GET', 'families/fam-3/stages', <Object?>[]);
    fake.json('GET', 'families/fam-3/groups', {'items': [], 'hasNext': false});
    fake.json('GET', 'accounts', {'items': [], 'hasNext': false});
    fake.json('GET', 'accounts', {'items': [], 'hasNext': false});
    final noRate = (await repo.tree(adminUser, familyId: 'fam-3')).valueOrNull!.single;
    expect(noRate.stats.attendanceRate, isNull, reason: 'negative rate means no attendance records');
  });

  test('mine returns the actor groups and their unassigned students', () async {
    _treeRoutes(fake);
    final asServant = (await repo.mine(_servantUser)).valueOrNull!;
    expect(asServant.groups.map((g) => g.group.id), ['g-1']);
    expect(asServant.students.map((s) => s.id), ['s-3', 's-4']);

    final asAssistant = await repo.mine(const AppUser(id: 'a-1', role: UserRole.assistantSecretary, fullName: 'A', displayName: 'A', accountId: 'AS-1', familyId: 'fam-1'));
    expect(asAssistant.valueOrNull!.groups.map((g) => g.group.id), ['g-1']);

    final asOther = await repo.mine(const AppUser(id: 'sv-9', role: UserRole.servant, fullName: 'B', displayName: 'B', accountId: 'SEC-9', familyId: 'fam-1'));
    expect(asOther.valueOrNull!.groups, isEmpty);
    expect(asOther.valueOrNull!.students, isEmpty);
  });

  test('mine without a family returns an empty result without HTTP', () async {
    final result = (await repo.mine(adminUser)).valueOrNull!;
    expect(result.groups, isEmpty);
    expect(result.students, isEmpty);
    expect(fake.requests, isEmpty);
  });

  test('placement maps names, assistants and empty 204 responses', () async {
    fake.json('GET', 'org/me/placement', {
      'family': 'St Mary',
      'stage': 'Preparatory',
      'group': 'Grade 7 A',
      'secretary': 'Secretary',
      'servant': 'Servant',
      'assistants': ['A1', 'A2'],
    });
    final p = (await repo.placement(studentUser)).valueOrNull!;
    expect(p.family, 'St Mary');
    expect(p.stage, 'Preparatory');
    expect(p.group, 'Grade 7 A');
    expect(p.secretary, 'Secretary');
    expect(p.servant, 'Servant');
    expect(p.assistants, ['A1', 'A2']);

    fake.routes.clear();
    fake.noContent('GET', 'org/me/placement');
    expect((await repo.placement(studentUser)).valueOrNull, isNull);

    fake.routes.clear();
    fake.json('GET', 'org/me/placement', <String, Object?>{});
    expect((await repo.placement(studentUser)).valueOrNull, isNull);

    fake.routes.clear();
    fake.json('GET', 'org/me/placement', {'family': 'F', 'stage': 'S', 'group': 'G'});
    final minimal = (await repo.placement(studentUser)).valueOrNull!;
    expect(minimal.secretary, isNull);
    expect(minimal.servant, isNull);
    expect(minimal.assistants, isEmpty);
  });

  test('candidates maps each kind to its server role', () async {
    for (final entry in {
      OrgCandidateKind.secretary: 'secretary',
      OrgCandidateKind.assistant: 'assistant_secretary',
      OrgCandidateKind.servant: 'servant',
      OrgCandidateKind.student: 'student',
    }.entries) {
      fake.routes.clear();
      fake.json('GET', 'accounts', {
        'items': [
          {'id': 'u-${entry.key.name}', 'fullName': 'Person', 'role': entry.value, 'active': true},
        ],
        'hasNext': false,
      });
      final rows = (await repo.candidates(adminUser, familyId: 'fam-1', kind: entry.key)).valueOrNull!;
      expect(rows.single.person.id, 'u-${entry.key.name}');
      expect(rows.single.person.name, 'Person');
      expect(rows.single.person.role.id, entry.value);
      expect(rows.single.person.familyId, 'fam-1');
      expect(fake.last('GET', 'accounts').queryParameters, {
        'role': entry.value,
        'familyId': 'fam-1',
        'active': true,
        'page': 1,
        'pageSize': 100,
      });
    }
  });

  test('audit maps rows and forwards optional familyId', () async {
    fake.json('GET', 'org/audit', [
      {
        'id': 'a1',
        'at': '2026-12-19T10:00:00Z',
        'actorId': 'u1',
        'action': 'group.created',
        'familyId': 'fam-1',
        'targetId': 'g-1',
        'detail': 'Created',
      },
      {'id': 'a2', 'at': 'bad', 'action': 'x', 'detail': null},
    ]);

    final rows = (await repo.audit(adminUser, familyId: 'fam-1')).valueOrNull!;
    expect(fake.last('GET', 'org/audit').queryParameters, {'familyId': 'fam-1'});
    expect(rows.first.id, 'a1');
    expect(rows.first.at, DateTime.utc(2026, 12, 19, 10));
    expect(rows.first.actorId, 'u1');
    expect(rows.first.action, 'group.created');
    expect(rows.first.familyId, 'fam-1');
    expect(rows.first.targetId, 'g-1');
    expect(rows.first.detail, 'Created');
    expect(rows.last.actorId, '');
    expect(rows.last.at, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    expect(rows.last.detail, '');

    fake.routes.clear();
    fake.json('GET', 'org/audit', <Object?>[]);
    await repo.audit(adminUser);
    expect(fake.last('GET', 'org/audit').queryParameters.containsKey('familyId'), isFalse);
  });

  test('structure operations use and cache the family mapping, bump changes and validate ids', () async {
    _treeRoutes(fake);
    await repo.tree(adminUser);
    var changes = 0;
    repo.changes.addListener(() => changes++);

    fake.on('POST', 'families/fam-1/stages', (_) => FakeApi.jsonBody({'id': 'st-9'}));
    expect((await repo.createStage(adminUser, 'fam-1', 'New Stage')).valueOrNull, 'st-9');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/stages')), {'name': 'New Stage'});
    expect(changes, 1);

    fake.noContent('PUT', 'families/fam-1/stages/st-9');
    expect((await repo.updateStage(adminUser, 'st-9', 'Renamed')).valueOrNull, 'st-9');
    expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/stages/st-9')), {'name': 'Renamed'});
    expect(changes, 2);

    fake.noContent('POST', 'families/fam-1/stages/st-9/status');
    expect((await repo.setStageStatus(adminUser, 'st-9', OrgStatus.active)).valueOrNull, 'st-9');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/stages/st-9/status')), {'status': 'active'});
    expect(changes, 3);

    fake.on('POST', 'families/fam-1/groups', (_) => FakeApi.jsonBody({'id': 'g-9'}));
    expect((await repo.createGroup(adminUser, 'st-9', 'New Group')).valueOrNull, 'g-9');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups')), {'stageId': 'st-9', 'name': 'New Group'});
    expect(changes, 4);

    // updateGroup reloads the family groups from the server to keep stageId/order.
    fake.routes.remove('GET families/fam-1/groups');
    fake.json('GET', 'families/fam-1/groups', {
      'items': [
        {'id': 'g-9', 'name': 'New Group', 'stageId': 'st-9', 'order': 7},
        {'id': 'g-1', 'name': 'Group One', 'stageId': 'st-1', 'order': 3},
      ],
      'hasNext': false,
    });
    fake.noContent('PUT', 'families/fam-1/groups/g-9');
    expect((await repo.updateGroup(adminUser, 'g-9', 'Renamed Group')).valueOrNull, 'g-9');
    expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/groups/g-9')), {
      'stageId': 'st-9',
      'name': 'Renamed Group',
      'order': 7,
    });
    expect(changes, 5);

    fake.noContent('POST', 'families/fam-1/groups/g-9/status');
    expect((await repo.setGroupStatus(adminUser, 'g-9', OrgStatus.inactive)).valueOrNull, 'g-9');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-9/status')), {'status': 'inactive'});
    expect(changes, 6);

    expect((await repo.updateStage(adminUser, 'unknown', 'X')).failureOrNull, const NotFoundFailure('stage'));
    expect((await repo.setStageStatus(adminUser, 'unknown', OrgStatus.active)).failureOrNull, const NotFoundFailure('stage'));
    expect((await repo.createGroup(adminUser, 'unknown', 'X')).failureOrNull, const NotFoundFailure('stage'));
    expect((await repo.updateGroup(adminUser, 'unknown', 'X')).failureOrNull, const NotFoundFailure('group'));
    expect((await repo.setGroupStatus(adminUser, 'unknown', OrgStatus.active)).failureOrNull, const NotFoundFailure('group'));

    expect((await repo.updateGroup(adminUser, 'g-missing', 'X')).failureOrNull, const NotFoundFailure('group'));
  });

  test('member operations post, delete and move with the documented bodies', () async {
    _treeRoutes(fake);
    await repo.tree(adminUser);
    var changes = 0;
    repo.changes.addListener(() => changes++);

    fake.noContent('POST', 'families/fam-1/groups/g-1/members');
    expect((await repo.assignAssistant(adminUser, 'g-1', 'u-a')).valueOrNull, 'u-a');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-1/members')), {
      'userId': 'u-a',
      'role': 'assistant_secretary',
    });
    expect((await repo.assignServant(adminUser, 'g-1', 'u-s')).valueOrNull, 'u-s');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-1/members')), {
      'userId': 'u-s',
      'role': 'servant',
    });
    expect((await repo.placeStudent(adminUser, 's-7', 'g-1', servantId: 'sv-1')).valueOrNull, 's-7');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-1/members')), {
      'userId': 's-7',
      'role': 'student',
      'servantId': 'sv-1',
    });
    expect((await repo.placeStudent(adminUser, 's-8', 'g-1')).valueOrNull, 's-8');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-1/members')), {
      'userId': 's-8',
      'role': 'student',
    });
    expect(changes, 4);

    fake.noContent('DELETE', 'families/fam-1/groups/g-1/members/u-a');
    expect((await repo.unassignAssistant(adminUser, 'g-1', 'u-a')).valueOrNull, 'u-a');
    expect(fake.sent('DELETE', 'families/fam-1/groups/g-1/members/u-a'), hasLength(1));

    fake.noContent('DELETE', 'families/fam-1/groups/g-1/members/u-s');
    expect((await repo.unassignServant(adminUser, 'g-1', 'u-s', moveStudentsTo: 'g-2')).valueOrNull, 'u-s');
    expect(fake.last('DELETE', 'families/fam-1/groups/g-1/members/u-s').queryParameters, {'moveStudentsTo': 'g-2'});
    expect((await repo.unassignServant(adminUser, 'g-1', 'u-s')).valueOrNull, 'u-s');
    expect(fake.last('DELETE', 'families/fam-1/groups/g-1/members/u-s').queryParameters.containsKey('moveStudentsTo'), isFalse);

    fake.noContent('POST', 'families/fam-1/groups/g-1/members/u-s/move');
    expect((await repo.moveServant(adminUser, 'u-s', 'g-1', 'g-2')).valueOrNull, 'u-s');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-1/members/u-s/move')), {
      'toGroupId': 'g-2',
      'withStudents': true,
    });
    expect((await repo.moveServant(adminUser, 'u-s', 'g-1', 'g-2', withStudents: false)).valueOrNull, 'u-s');
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/groups/g-1/members/u-s/move')), {
      'toGroupId': 'g-2',
      'withStudents': false,
    });

    // s-7 was placed above, so unplacing uses the cached group id without re-reading.
    fake.noContent('DELETE', 'families/fam-1/groups/g-1/members/s-7');
    expect((await repo.unplaceStudent(adminUser, 's-7')).valueOrNull, 's-7');
    expect(fake.sent('DELETE', 'families/fam-1/groups/g-1/members/s-7'), hasLength(1));
    expect((await repo.unplaceStudent(adminUser, 's-7')).failureOrNull, const NotFoundFailure('placement'));
    expect(fake.sent('DELETE', 'families/fam-1/groups/g-1/members/s-7'), hasLength(1));

    expect((await repo.assignAssistant(adminUser, 'unknown', 'u')).failureOrNull, const NotFoundFailure('group'));
    expect((await repo.placeStudent(adminUser, 's-1', 'unknown')).failureOrNull, const NotFoundFailure('group'));
    expect((await repo.unplaceStudent(adminUser, 'never-placed')).failureOrNull, const NotFoundFailure('placement'));
  });

  test('notify and changeSecretary call org endpoints', () async {
    fake.json('POST', 'org/announce', {'reached': 12});
    expect((await repo.notify(adminUser, audience: 'all', title: 'Hello', body: 'Body')).valueOrNull, 12);
    expect(FakeApi.bodyOf(fake.last('POST', 'org/announce')), {
      'audience': 'all',
      'title': 'Hello',
      'body': 'Body',
    });

    fake.routes.clear();
    fake.json('POST', 'org/announce', <String, Object?>{});
    expect((await repo.notify(adminUser, audience: 'students', title: 'T', body: 'B')).valueOrNull, 0);

    fake.noContent('PUT', 'families/fam-1/secretary');
    expect((await repo.changeSecretary(adminUser, 'fam-1', 'sec-2')).valueOrNull, 'sec-2');
    expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/secretary')), {'userId': 'sec-2'});
    expect((await repo.changeSecretary(adminUser, 'fam-1', null)).valueOrNull, isNull);
    expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/secretary')), {'userId': null});
  });

  test('failures map API problems', () async {
    _treeRoutes(fake);
    await repo.tree(adminUser);

    fake.routes.clear();
    fake.problem('GET', 'families', 403, 'forbidden');
    expect((await repo.tree(adminUser)).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'org/audit', 403, 'forbidden');
    expect((await repo.audit(adminUser)).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('POST', 'org/announce', 500, 'server_error');
    expect((await repo.notify(adminUser, audience: 'all', title: 'T', body: 'B')).failureOrNull, isA<UnexpectedFailure>());

    fake.routes.clear();
    fake.problem('POST', 'families/fam-1/groups/g-1/members', 409, 'conflict', title: 'Already assigned');
    expect((await repo.assignServant(adminUser, 'g-1', 'u')).failureOrNull, const ValidationFailure('Already assigned'));
  });
}
