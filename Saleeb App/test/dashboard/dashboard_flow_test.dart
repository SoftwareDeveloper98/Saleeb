import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/data/remote_dashboard_repository.dart';
import 'package:saleeb_app/features/dashboard/data/remote_user_admin_repository.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _session(String id, {int present = 8, int absent = 2}) => {
  'id': id,
  'title': 'Sunday School',
  'groupName': 'Grade 7 A',
  'scheduledAt': '2026-12-19T08:00:00Z',
  'status': 'closed',
  'present': present,
  'absent': absent,
};

Map<String, Object?> _dashboard({int sessions30d = 10, num rate = 82.5}) => {
  'students': 40,
  'servants': 6,
  'groups': 4,
  'sessions30d': sessions30d,
  'attendanceRate30d': rate,
  'pointsTotal': 900,
  'recentSessions': [_session('s1')],
  'upcomingSessions': [_session('s2', present: 0, absent: 0)],
  'studentsByStage': [
    {'name': 'Grade 7', 'count': 25},
    {'name': 'Grade 8', 'count': 15},
  ],
  'topStudents': [
    {'name': 'Mina', 'count': 120},
  ],
  'recentStudents': [
    {'id': 'st-1', 'name': 'Mina', 'subtitle': 'Grade 7 A', 'avatar': '/a.png'},
    {'id': 'st-2', 'name': 'John'},
  ],
};

Map<String, Object?> _userJson(
  String id, {
  String role = 'student',
  String fullName = 'Mina Samir',
  String? displayName,
  String? phone = '01000000011',
  String? customRoleId,
  String? familyId = 'fam-1',
  bool active = true,
}) => {
  'id': id,
  'role': role,
  'fullName': fullName,
  'displayName': displayName,
  'phone': phone,
  'customRoleId': customRoleId,
  'familyId': familyId,
  'active': active,
};

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  group('dashboard summary and staff', () {
    test('family-scoped summary maps counters, rates, sessions and people', () async {
      final repo = RemoteDashboardRepository(testDio(fake));
      fake.json('GET', 'families/fam-1/dashboard', _dashboard());

      final s = (await repo.summary(staffUser)).valueOrNull!;

      expect(fake.sent('GET', 'families/fam-1/dashboard'), hasLength(1));
      expect(fake.sent('GET', 'families'), isEmpty);
      expect(s.students, 40);
      expect(s.servants, 6);
      expect(s.families, isNull);
      expect(s.classes, 4);
      expect(s.attendanceRate, closeTo(0.825, 1e-9));
      expect(s.pointsTotal, 900);
      expect(s.sessions, hasLength(1));
      final session = s.sessions.single;
      expect(session.id, 's1');
      expect(session.title, 'Sunday School');
      expect(session.className, 'Grade 7 A');
      expect(session.at, DateTime.utc(2026, 12, 19, 8).toLocal());
      expect(session.status, 'closed');
      expect(session.present, 8);
      expect(session.absent, 2);
      expect(session.total, 10);
      expect(session.rate, closeTo(0.8, 1e-9));
      expect(s.upcoming.single.id, 's2');
      expect(s.upcoming.single.total, 0);
      expect(s.upcoming.single.rate, 0);
      expect(s.studentsByGrade.map((e) => e.key).toList(), ['Grade 7', 'Grade 8']);
      expect(s.studentsByGrade.map((e) => e.value).toList(), [25, 15]);
      expect(s.topStudents.map((e) => e.key).toList(), ['Mina']);
      expect(s.topStudents.map((e) => e.value).toList(), [120]);
      expect(s.recentStudents, hasLength(2));
      expect(s.recentStudents.first.id, 'st-1');
      expect(s.recentStudents.first.name, 'Mina');
      expect(s.recentStudents.first.role, UserRole.student);
      expect(s.recentStudents.first.subtitle, 'Grade 7 A');
      expect(s.recentStudents.first.avatar, '/a.png');
      expect(s.recentStudents.last.subtitle, '');
      expect(s.recentStudents.last.avatar, isNull);
    });

    test('admin summary discovers the family and adds the total family count', () async {
      final repo = RemoteDashboardRepository(testDio(fake));
      fake.json('GET', 'families', {
        'items': [
          {'id': 'fam-9'},
        ],
        'totalCount': 3,
        'hasNext': false,
      });
      fake.json('GET', 'families/fam-9/dashboard', _dashboard());

      final s = (await repo.summary(adminUser)).valueOrNull!;

      expect(s.families, 3);
      expect(fake.sent('GET', 'families/fam-9/dashboard'), hasLength(1));
      final famCalls = fake.sent('GET', 'families');
      expect(famCalls, hasLength(2));
      expect(famCalls.every((r) => r.queryParameters['pageSize'] == 1), isTrue);
    });

    test('summary with no family and no records handles empty/unknown counters', () async {
      final repo = RemoteDashboardRepository(testDio(fake));
      fake.json('GET', 'families', {'items': [], 'totalCount': 0});
      expect((await repo.summary(adminUser)).failureOrNull, const NotFoundFailure('family'));
      expect(fake.sent('GET', 'families/fam-1/dashboard'), isEmpty);

      fake.routes.clear();
      fake.json('GET', 'families/fam-1/dashboard', {
        'students': 0,
        'servants': 0,
        'groups': 0,
        'sessions30d': 0,
        'attendanceRate30d': 0,
        'recentSessions': [],
      });

      final s = (await repo.summary(staffUser)).valueOrNull!;
      expect(s.attendanceRate, isNull, reason: 'no records in scope');
      expect(s.pointsTotal, 0);
      expect(s.sessions, isEmpty);
      expect(s.upcoming, isEmpty);
      expect(s.studentsByGrade, isEmpty);
      expect(s.topStudents, isEmpty);
      expect(s.recentStudents, isEmpty);
    });

    test('summary maps server errors and not-found problems', () async {
      final repo = RemoteDashboardRepository(testDio(fake));
      fake.problem('GET', 'families/fam-1/dashboard', 403, 'forbidden');
      expect((await repo.summary(staffUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.routes.clear();
      fake.problem('GET', 'families/fam-1/dashboard', 404, 'not_found', detail: 'Family not found');
      expect((await repo.summary(staffUser)).failureOrNull, isA<NotFoundFailure>());
    });

    test('staff walks the three staff roles with pagination and scopes to the actor family', () async {
      final repo = RemoteDashboardRepository(testDio(fake));
      fake.json('GET', 'accounts', {
        'items': [
          {'id': 'u1', 'fullName': 'Secretary One', 'role': 'secretary', 'groupNames': ['G1', 'G2']},
        ],
        'hasNext': true,
      });
      fake.json('GET', 'accounts', {
        'items': [
          {'id': 'u2', 'fullName': 'Secretary Two', 'role': 'secretary', 'groupNames': []},
        ],
        'hasNext': false,
      });
      fake.json('GET', 'accounts', {
        'items': [
          {'id': 'a1', 'fullName': 'Assistant One', 'role': 'assistant_secretary'},
        ],
        'hasNext': false,
      });
      fake.json('GET', 'accounts', {
        'items': [
          {'id': 'sv1', 'fullName': 'Servant One', 'role': 'servant', 'groupNames': ['G3']},
        ],
        'hasNext': false,
      });

      final rows = (await repo.staff(staffUser)).valueOrNull!;

      expect(rows.map((r) => r.id), ['u1', 'u2', 'a1', 'sv1']);
      expect(rows.map((r) => r.role), [
        UserRole.secretary,
        UserRole.secretary,
        UserRole.assistantSecretary,
        UserRole.servant,
      ]);
      expect(rows.first.name, 'Secretary One');
      expect(rows.first.subtitle, 'G1، G2');
      expect(rows[1].subtitle, '');
      expect(rows.last.subtitle, 'G3');

      final calls = fake.sent('GET', 'accounts');
      expect(calls.map((r) => r.queryParameters['role']), ['secretary', 'secretary', 'assistant_secretary', 'servant']);
      expect(calls.map((r) => r.queryParameters['page']), [1, 2, 1, 1]);
      expect(calls.every((r) => r.queryParameters['pageSize'] == 100), isTrue);
      expect(calls.every((r) => r.queryParameters['familyId'] == 'fam-1'), isTrue);
    });

    test('staff for an admin without a family omits the family filter and maps errors', () async {
      final repo = RemoteDashboardRepository(testDio(fake));
      fake.json('GET', 'accounts', {'items': [], 'hasNext': false});
      expect((await repo.staff(adminUser)).valueOrNull, isEmpty);
      final calls = fake.sent('GET', 'accounts');
      expect(calls, hasLength(3));
      expect(calls.every((r) => !r.queryParameters.containsKey('familyId')), isTrue);

      fake.routes.clear();
      fake.problem('GET', 'accounts', 403, 'forbidden');
      expect((await repo.staff(staffUser)).failureOrNull, isA<UnauthorizedFailure>());
    });
  });

  group('user admin repository', () {
    late RemoteUserAdminRepository repo;

    setUp(() => repo = RemoteUserAdminRepository(testDio(fake)));

    test('list walks pages and maps accounts including custom roles', () async {
      fake.json('GET', 'accounts', {
        'items': [
          _userJson('u1', role: 'student', displayName: 'Mina', customRoleId: null, active: true),
          _userJson('u2', role: 'servant', displayName: null, customRoleId: 'role-9', active: false, phone: null),
        ],
        'hasNext': true,
      });
      fake.json('GET', 'accounts', {
        'items': [
          _userJson('u3', role: 'secretary', displayName: '', customRoleId: '', familyId: null),
        ],
        'hasNext': false,
      });

      final list = (await repo.list(staffUser)).valueOrNull!;

      expect(list.map((u) => u.id), ['u1', 'u2', 'u3']);
      expect(list.first.role, UserRole.student);
      expect(list.first.displayName, 'Mina');
      expect(list.first.phone, '01000000011');
      expect(list.first.customRoleId, isNull);
      expect(list.first.familyId, 'fam-1');
      expect(list.first.active, isTrue);
      expect(list[1].displayName, 'Mina Samir', reason: 'falls back to fullName when displayName is null');
      expect(list[1].phone, '', reason: 'missing phone defaults to empty');
      expect(list[1].customRoleId, 'role-9');
      expect(list[1].active, isFalse);
      expect(list[2].displayName, '');
      expect(list[2].customRoleId, isNull, reason: 'empty custom role id is normalised to null');
      expect(list[2].familyId, isNull);
      expect(fake.sent('GET', 'accounts').map((r) => r.queryParameters['page']), [1, 2]);
    });

    test('lookups lists families, stages as grades and groups with their mappings', () async {
      fake.json('GET', 'families', {
        'items': [
          {'id': 'fam-1', 'name': 'St Mary'},
          {'id': 'fam-2', 'name': 'St Mark'},
        ],
        'hasNext': false,
      });
      fake.json('GET', 'families/fam-1/stages', [
        {'id': 'st-1', 'name': 'Preparatory'},
      ]);
      fake.json('GET', 'families/fam-1/groups', {
        'items': [
          {'id': 'g-1', 'name': 'Grade 7', 'stageId': 'st-1'},
        ],
        'hasNext': false,
      });
      fake.json('GET', 'families/fam-2/stages', [
        {'id': 'st-2', 'name': 'Secondary'},
      ]);
      fake.json('GET', 'families/fam-2/groups', {
        'items': [
          {'id': 'g-2', 'name': 'Grade 10', 'stageId': 'st-2'},
        ],
        'hasNext': false,
      });

      final look = (await repo.lookups()).valueOrNull!;

      expect(look.families.map((o) => o.id), ['fam-1', 'fam-2']);
      expect(look.families.map((o) => o.name), ['St Mary', 'St Mark']);
      expect(look.grades.map((o) => o.id), ['st-1', 'st-2']);
      expect(look.grades.map((o) => o.name), ['Preparatory', 'Secondary']);
      expect(look.classes.map((o) => o.id), ['g-1', 'g-2']);
      expect(look.classes.map((o) => o.name), ['Grade 7', 'Grade 10']);
      expect(look.classGrade, {'g-1': 'st-1', 'g-2': 'st-2'});
      expect(look.classFamily, {'g-1': 'fam-1', 'g-2': 'fam-2'});
    });

    test('create posts the trimmed draft with the actor family fallback and maps the result', () async {
      fake.json('POST', 'accounts', {'id': 'new-1', 'role': 'servant', 'fullName': 'Mina Samir'});

      final draft = const UserDraft(
        role: UserRole.servant,
        fullName: '  Mina Samir  ',
        displayName: 'Mina',
        phone: ' 01000000011 ',
        password: 'Secret123',
        customRoleId: ' role-1 ',
        classId: 'g-1',
        classIds: ['g-1', 'g-2'],
        guardianName: 'Samir',
        guardianPhone: '01000000099',
        active: true,
      );
      final created = (await repo.create(staffUser, draft)).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'accounts')), {
        'role': 'servant',
        'fullName': 'Mina Samir',
        'phone': '01000000011',
        'password': 'Secret123',
        'familyId': 'fam-1',
        'groupId': 'g-1',
        'groupIds': ['g-1', 'g-2'],
        'active': true,
        'guardianName': 'Samir',
        'guardianPhone': '01000000099',
        'customRoleId': 'role-1',
      });
      expect(created.id, 'new-1');
      expect(created.role, UserRole.servant);
      expect(created.fullName, 'Mina Samir');
      expect(created.displayName, 'Mina');
      expect(created.phone, ' 01000000011 ');
      expect(created.customRoleId, 'role-1');
      expect(created.familyId, 'fam-1');
      expect(created.active, isTrue);
    });

    test('create sends null optional fields for a minimal draft', () async {
      fake.json('POST', 'accounts', {'id': 'new-2', 'role': 'student', 'fullName': 'John'});

      final created = (await repo.create(adminUser, const UserDraft(
        role: UserRole.student,
        fullName: 'John',
        displayName: 'Johnny',
        phone: '01000000022',
        familyId: 'fam-2',
      ))).valueOrNull!;

      final body = FakeApi.bodyOf(fake.last('POST', 'accounts'));
      expect(body['password'], isNull);
      expect(body['groupId'], isNull);
      expect(body['groupIds'], isNull);
      expect(body['familyId'], 'fam-2');
      expect(body.containsKey('customRoleId'), isFalse);
      expect(created.customRoleId, isNull);
      expect(created.familyId, 'fam-2');
    });

    test('update preserves server-side breakdown fields and clears an existing custom role when asked', () async {
      fake.json('GET', 'accounts/u-1', {
        'row': {
          'id': 'u-1',
          'role': 'student',
          'fullName': 'Old Name',
          'displayName': 'Old',
          'phone': '01000000000',
          'email': 'old@example.com',
          'active': true,
        },
        'customRoleId': 'role-old',
        'avatar': '/old.png',
        'birthDate': '2012-05-01',
        'nationalId': '1234567890',
        'guardianName': 'Old Guardian',
        'guardianPhone': '01000000088',
        'confessionFather': 'Fr. Bishoy',
        'confessionChurch': 'St Mary',
        'isDeacon': true,
        'bio': 'Old bio',
        'fatherPhone': '01000000077',
        'motherPhone': '01000000066',
      });
      fake.noContent('PUT', 'accounts/u-1');
      fake.noContent('POST', 'accounts/u-1/set-password');

      final draft = const UserDraft(
        role: UserRole.student,
        fullName: 'New Name',
        displayName: 'New',
        phone: '01000000011',
        password: 'NewPass123',
        customRoleId: '',
        guardianName: '   ',
        guardianPhone: '01000000055',
        active: true,
      );
      final updated = (await repo.update(staffUser, 'u-1', draft)).valueOrNull!;

      final put = FakeApi.bodyOf(fake.last('PUT', 'accounts/u-1'));
      expect(put['fullName'], 'New Name');
      expect(put['displayName'], 'New');
      expect(put['phone'], '01000000011');
      expect(put['email'], 'old@example.com');
      expect(put['avatar'], '/old.png');
      expect(put['birthDate'], '2012-05-01');
      expect(put['nationalId'], '1234567890');
      expect(put['guardianName'], 'Old Guardian', reason: 'blank input keeps the existing guardian name');
      expect(put['guardianPhone'], '01000000055', reason: 'typed guardian phone replaces the existing one');
      expect(put['confessionFather'], 'Fr. Bishoy');
      expect(put['confessionChurch'], 'St Mary');
      expect(put['isDeacon'], true);
      expect(put['bio'], 'Old bio');
      expect(put['fatherPhone'], '01000000077');
      expect(put['motherPhone'], '01000000066');
      expect(put['customRoleId'], '', reason: 'empty string asks the server to clear the custom role');
      expect(FakeApi.bodyOf(fake.last('POST', 'accounts/u-1/set-password')), {'password': 'NewPass123'});
      expect(fake.sent('PUT', 'accounts/u-1/status'), isEmpty, reason: 'active did not change');

      expect(updated.id, 'u-1');
      expect(updated.fullName, 'New Name');
      expect(updated.phone, '01000000011');
      expect(updated.customRoleId, isNull);
      expect(updated.role, UserRole.student);
      expect(updated.familyId, isNull);
      expect(updated.active, isTrue);
    });

    test('update omits customRoleId when neither the draft nor the account has one, and toggles status', () async {
      fake.json('GET', 'accounts/u-2', {
        'row': {
          'id': 'u-2',
          'role': 'servant',
          'fullName': 'Servant',
          'displayName': 'Servant',
          'phone': '01000000000',
          'email': null,
          'active': true,
        },
        'guardianName': null,
        'guardianPhone': null,
      });
      fake.noContent('PUT', 'accounts/u-2');
      fake.noContent('PUT', 'accounts/u-2/status');

      final updated = (await repo.update(staffUser, 'u-2', const UserDraft(
        role: UserRole.servant,
        fullName: 'Servant',
        displayName: 'Servant',
        phone: '01000000000',
        guardianName: 'Guardian',
        active: false,
      ))).valueOrNull!;

      final put = FakeApi.bodyOf(fake.last('PUT', 'accounts/u-2'));
      expect(put.containsKey('customRoleId'), isFalse);
      expect(put['guardianName'], 'Guardian');
      expect(put['guardianPhone'], '');
      expect(FakeApi.bodyOf(fake.last('PUT', 'accounts/u-2/status')), {'active': false});
      expect(fake.sent('POST', 'accounts/u-2/set-password'), isEmpty);
      expect(updated.active, isFalse);
      expect(updated.customRoleId, isNull);
    });

    test('update assigns a new custom role', () async {
      fake.json('GET', 'accounts/u-3', {
        'row': {
          'id': 'u-3',
          'role': 'servant',
          'fullName': 'Servant',
          'phone': '01000000000',
          'active': false,
        },
      });
      fake.noContent('PUT', 'accounts/u-3');

      final updated = (await repo.update(staffUser, 'u-3', const UserDraft(
        role: UserRole.servant,
        fullName: 'Servant',
        displayName: 'Servant',
        phone: '01000000000',
        customRoleId: 'role-new',
        active: false,
      ))).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('PUT', 'accounts/u-3'))['customRoleId'], 'role-new');
      expect(updated.customRoleId, 'role-new');
      expect(fake.sent('PUT', 'accounts/u-3/status'), isEmpty, reason: 'already inactive');
    });

    test('setActive, resetPassword, temporary password and delete call their endpoints', () async {
      fake.noContent('PUT', 'accounts/u-1/status');
      fake.noContent('POST', 'accounts/u-1/set-password');
      fake.json('POST', 'accounts/u-1/reset-password', {'temporaryPassword': 'Temp-1234'});
      fake.noContent('DELETE', 'accounts/u-1');

      expect((await repo.setActive(staffUser, 'u-1', false)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'accounts/u-1/status')), {'active': false});

      expect((await repo.resetPassword(staffUser, 'u-1', 'Chosen123')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'accounts/u-1/set-password')), {'password': 'Chosen123'});

      expect((await repo.generateTemporaryPassword('u-1')).valueOrNull, 'Temp-1234');

      expect((await repo.delete(staffUser, 'u-1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'accounts/u-1'), hasLength(1));
    });

    test('user admin maps server failures', () async {
      fake.problem('GET', 'accounts', 403, 'forbidden');
      expect((await repo.list(staffUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('POST', 'accounts', 409, 'duplicate_phone', title: 'Phone already used');
      expect(
        (await repo.create(staffUser, const UserDraft(role: UserRole.student, fullName: 'A', displayName: 'A', phone: '1'))).failureOrNull,
        const ValidationFailure('Phone already used'),
      );

      fake.problem('DELETE', 'accounts/u-1', 500, 'server_error');
      expect((await repo.delete(staffUser, 'u-1')).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}
