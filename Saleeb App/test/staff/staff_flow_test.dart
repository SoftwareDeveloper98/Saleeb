import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/staff/data/remote_staff_repository.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _student({
  String id = 's1',
  String name = 'Mina',
  String? gradeName = 'Grade 7',
  String? className = 'Grade 7 A',
  Object? balance = 30,
  String? avatar = '/a.png',
}) => {
  'id': id,
  'name': name,
  'gradeName': gradeName,
  'className': className,
  'balance': balance,
  'avatar': avatar,
};

void main() {
  late FakeApi fake;
  late RemoteStaffRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteStaffRepository(testDio(fake), () => 'fam-1');
  });

  test('students pages through and maps rows with defaults', () async {
    fake.json('GET', 'students', {
      'items': [_student()],
      'hasNext': true,
    });
    fake.json('GET', 'students', {
      'items': [
        {'id': 's2', 'name': 'John'},
      ],
      'hasNext': false,
    });

    final rows = (await repo.students('servant-1')).valueOrNull!;
    expect(rows.map((r) => r.id), ['s1', 's2']);
    expect(rows.first.gradeName, 'Grade 7');
    expect(rows.first.className, 'Grade 7 A');
    expect(rows.first.balance, 30);
    expect(rows.first.avatar, '/a.png');
    expect(rows.last.gradeName, '');
    expect(rows.last.className, '');
    expect(rows.last.balance, 0);
    expect(rows.last.avatar, isNull);
    expect(fake.sent('GET', 'students').map((r) => r.queryParameters['page']), [1, 2]);
  });

  test('student maps detail fields and formats birthDate', () async {
    fake.json('GET', 'students/s1', {
      'row': _student(),
      'familyName': 'St Mary',
      'birthDate': '2012-05-01T00:00:00Z',
      'present': 4,
      'absent': 1,
      'canAwardPoints': true,
      'guardianName': 'Ignored',
    });

    final d = (await repo.student('a', 's1')).valueOrNull!;
    expect(d.row.id, 's1');
    expect(d.familyName, 'St Mary');
    expect(d.guardianName, '');
    expect(d.guardianPhone, '');
    expect(d.birthDate, '2012-05-01');
    expect(d.present, 4);
    expect(d.absent, 1);
    expect(d.talents, isEmpty);
    expect(d.canAwardPoints, isTrue);
  });

  test('student handles missing detail fields', () async {
    fake.json('GET', 'students/s2', {
      'row': {'id': 's2', 'name': 'John'},
    });
    final d = (await repo.student('a', 's2')).valueOrNull!;
    expect(d.familyName, '');
    expect(d.birthDate, '');
    expect(d.present, 0);
    expect(d.absent, 0);
    expect(d.canAwardPoints, isFalse);
    expect(d.row.balance, 0);
  });

  test('awardPoints posts the family-scoped gamification body', () async {
    fake.noContent('POST', 'families/fam-1/gamification/points');
    final r = await repo.awardPoints(actorId: 'a', studentId: 's1', amount: 5, reason: 'Memory verse');
    expect(r.isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/gamification/points')), {
      'studentId': 's1',
      'amount': 5,
      'reason': 'Memory verse',
    });
  });

  test('families pages families and reads each family stats', () async {
    fake.json('GET', 'families', {
      'items': [
        {'id': 'fam-1', 'name': 'St Mary', 'tagline': 'Tag'},
        {'id': 'fam-2', 'name': 'St Mark'},
      ],
      'hasNext': false,
    });
    fake.json('GET', 'families/fam-1', {'stats': {'students': 12}});
    fake.json('GET', 'families/fam-2', {'stats': {}});

    final rows = (await repo.families('a')).valueOrNull!;
    expect(rows.map((r) => r.id), ['fam-1', 'fam-2']);
    expect(rows.first.title, 'St Mary');
    expect(rows.first.subtitle, 'Tag');
    expect(rows.first.count, 12);
    expect(rows.last.subtitle, '');
    expect(rows.last.count, 0);
  });

  test('family loads metadata, students and servants', () async {
    fake.json('GET', 'families/fam-1', {'name': 'St Mary', 'tagline': 'Tag'});
    fake.json('GET', 'students', {
      'items': [_student(), _student(id: 's2', name: 'John')],
      'hasNext': false,
    });
    fake.json('GET', 'accounts', {
      'items': [
        {'id': 'u1', 'fullName': 'Servant One'},
        {'id': 'u2', 'fullName': 'Servant Two'},
      ],
      'hasNext': false,
    });

    final d = (await repo.family('a', 'fam-1')).valueOrNull!;
    expect(d.group.id, 'fam-1');
    expect(d.group.title, 'St Mary');
    expect(d.group.subtitle, 'Tag');
    expect(d.group.count, 2);
    expect(d.students.map((s) => s.id), ['s1', 's2']);
    expect(d.servants, ['Servant One', 'Servant Two']);
    expect(fake.last('GET', 'students').queryParameters['familyId'], 'fam-1');
    expect(fake.last('GET', 'accounts').queryParameters, {
      'familyId': 'fam-1',
      'role': 'servant',
      'page': 1,
      'pageSize': 100,
    });
  });

  test('classes maps groups with stage names and student counts', () async {
    fake.json('GET', 'families/fam-1/stages', [
      {'id': 'st-1', 'name': 'Preparatory'},
      {'id': 'st-2', 'name': 'Secondary'},
    ]);
    fake.json('GET', 'families/fam-1/groups', {
      'items': [
        {'id': 'g1', 'name': 'Grade 7', 'stageId': 'st-1', 'studentCount': 8},
        {'id': 'g2', 'name': 'Grade 10', 'stageId': 'st-2'},
        {'id': 'g3', 'name': 'Other', 'stageId': 'missing'},
      ],
      'hasNext': false,
    });

    final rows = (await repo.classes('a')).valueOrNull!;
    expect(rows.map((r) => r.id), ['g1', 'g2', 'g3']);
    expect(rows.map((r) => r.title), ['Grade 7', 'Grade 10', 'Other']);
    expect(rows.map((r) => r.subtitle), ['Preparatory', 'Secondary', '']);
    expect(rows.map((r) => r.count), [8, 0, 0]);
  });

  test('classDetail finds the group, its students and servants', () async {
    fake.json('GET', 'families/fam-1/groups', {
      'items': [
        {'id': 'g1', 'name': 'Grade 7'},
        {'id': 'g2', 'name': 'Grade 8'},
      ],
      'hasNext': false,
    });
    fake.json('GET', 'students', {
      'items': [_student()],
      'hasNext': false,
    });
    fake.json('GET', 'families/fam-1/groups/g2/members', {
      'items': [
        {'id': 'm1', 'name': 'Servant A'},
        {'id': 'm2', 'name': 'Servant B'},
      ],
      'hasNext': false,
    });

    final d = (await repo.classDetail('a', 'g2')).valueOrNull!;
    expect(d.group.id, 'g2');
    expect(d.group.title, 'Grade 8');
    expect(d.group.subtitle, '');
    expect(d.group.count, 1);
    expect(d.students.single.id, 's1');
    expect(d.servants, ['Servant A', 'Servant B']);
    expect(fake.last('GET', 'students').queryParameters, {
      'groupId': 'g2',
      'page': 1,
      'pageSize': 100,
    });
    expect(fake.last('GET', 'families/fam-1/groups/g2/members').queryParameters, {
      'role': 'servant',
      'page': 1,
      'pageSize': 100,
    });
  });

  test('a missing group in classDetail maps to NotFound', () async {
    fake.json('GET', 'families/fam-1/groups', {
      'items': [
        {'id': 'g1', 'name': 'Grade 7'},
      ],
      'hasNext': false,
    });
    final r = await repo.classDetail('a', 'missing');
    expect(r.failureOrNull, const NotFoundFailure('family'));
  });

  test('no family fails locally with NotFound without sending HTTP', () async {
    final noFam = RemoteStaffRepository(testDio(fake), () => null);
    expect((await noFam.awardPoints(actorId: 'a', studentId: 's1', amount: 1, reason: 'r')).failureOrNull, const NotFoundFailure('family'));
    expect((await noFam.classes('a')).failureOrNull, const NotFoundFailure('family'));
    expect((await noFam.classDetail('a', 'g1')).failureOrNull, const NotFoundFailure('family'));
    expect(fake.requests, isEmpty);

    fake.json('GET', 'students', {'items': [], 'hasNext': false});
    expect((await noFam.students('a')).isOk, isTrue, reason: 'students does not need the family id');
  });

  test('API failures map to failures', () async {
    fake.problem('GET', 'students', 403, 'forbidden');
    expect((await repo.students('a')).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'students/s1', 404, 'not_found');
    expect((await repo.student('a', 's1')).failureOrNull, isA<NotFoundFailure>());

    fake.routes.clear();
    fake.problem('POST', 'families/fam-1/gamification/points', 500, 'server_error');
    expect((await repo.awardPoints(actorId: 'a', studentId: 's1', amount: 1, reason: 'x')).failureOrNull, isA<UnexpectedFailure>());
  });
}
