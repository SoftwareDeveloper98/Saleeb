import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/families/data/remote_family_repository.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _family(String id, {String name = 'St Mary', bool enabled = true, int students = 3}) => {
  'id': id,
  'name': name,
  'description': 'Desc $id',
  'tagline': 'Tag $id',
  'logo': null,
  'enabled': enabled,
  'stats': {
    'secretaries': 1,
    'assistants': 2,
    'servants': 3,
    'students': students,
    'classes': 4,
    'points': 120,
    'attendanceRate': 0.85,
  },
};

Map<String, Object?> _account(
  String id, {
  required String role,
  String name = 'Member',
  String? familyId = 'fam-1',
  String? familyName = 'St Mary',
  List<String> groups = const ['Group A'],
  bool active = true,
}) => {
  'id': id,
  'fullName': name,
  'role': role,
  'familyId': familyId,
  'familyName': familyName,
  'groupNames': groups,
  'active': active,
};

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false}) => {
  'items': items,
  'hasNext': hasNext,
};

void main() {
  late FakeApi fake;
  late RemoteFamilyRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteFamilyRepository(testDio(fake));
  });

  group('families and details', () {
    test('families walks pages and loads each family detail for its statistics', () async {
      fake.json('GET', 'families', _page([
        {'id': 'fam-1', 'name': 'St Mary'},
      ], hasNext: true));
      fake.json('GET', 'families', _page([
        {'id': 'fam-2', 'name': 'St Mark'},
      ]));
      fake.json('GET', 'families/fam-1', _family('fam-1', name: 'St Mary'));
      fake.json('GET', 'families/fam-2', _family('fam-2', name: 'St Mark', enabled: false));

      final result = await repo.families(adminUser);

      final families = result.valueOrNull!;
      expect(families.map((f) => f.id), ['fam-1', 'fam-2']);
      expect(families.first.stats.members, 9);
      expect(families.first.stats.attendanceRate, 0.85);
      expect(families.last.enabled, isFalse);
      expect(familyNameCache['fam-1'], 'St Mary');
      expect(familyNameCache['fam-2'], 'St Mark');
    });

    test('detail excludes administrators from family members and maps the rest', () async {
      fake.json('GET', 'families/fam-1', _family('fam-1'));
      fake.json('GET', 'accounts', _page([
        _account('s1', role: 'secretary', name: 'Secretary'),
        _account('a1', role: 'assistant_secretary', name: 'Assistant'),
        _account('v1', role: 'servant', name: 'Servant'),
        _account('st1', role: 'student', name: 'Student', groups: []),
        _account('adm', role: 'admin', name: 'Admin', familyId: null),
      ]));

      final detail = (await repo.detail(adminUser, 'fam-1')).valueOrNull!;

      expect(detail.family.name, 'St Mary');
      expect(detail.members.map((m) => m.id), ['s1', 'a1', 'v1', 'st1']);
      expect(detail.members.first.className, 'Group A');
      expect(detail.members.last.className, isNull);
      expect(detail.secretary!.name, 'Secretary');
      expect(detail.byRole(UserRole.servant).single.name, 'Servant');
      expect(fake.last('GET', 'accounts').queryParameters, {'familyId': 'fam-1', 'page': 1, 'pageSize': 100});
    });

    test('structure partitions each family into secretary, assistants and servants', () async {
      fake.json('GET', 'families', _page([
        {'id': 'fam-1', 'name': 'St Mary'},
      ]));
      fake.json('GET', 'families/fam-1', _family('fam-1', students: 12));
      fake.json('GET', 'accounts', _page([
        _account('s1', role: 'secretary', name: 'Secretary'),
        _account('s2', role: 'secretary', name: 'Second Secretary'),
        _account('a1', role: 'assistant_secretary', name: 'Assistant'),
        _account('v1', role: 'servant', name: 'Servant'),
        _account('st1', role: 'student', name: 'Student'),
      ]));

      final structure = (await repo.structure(adminUser)).valueOrNull!;

      final fam = structure.single;
      expect(fam.secretary!.id, 's1');
      expect(fam.assistants.map((m) => m.id), ['a1']);
      expect(fam.servants.map((m) => m.id), ['v1']);
      expect(fam.studentCount, 12);
    });

    test('a family detail request is always scoped to that family id', () async {
      fake.json('GET', 'families/fam-7', _family('fam-7', name: 'St George'));
      fake.json('GET', 'accounts', _page([]));

      await repo.detail(staffUser, 'fam-7');

      expect(fake.last('GET', 'families/fam-7').path, 'families/fam-7');
      expect(fake.last('GET', 'accounts').queryParameters['familyId'], 'fam-7');
    });
  });

  group('mutations', () {
    test('create posts the trimmed draft and maps the returned family', () async {
      fake.json('POST', 'families', _family('fam-9', name: 'New Family'));

      final family = (await repo.create(adminUser, const FamilyDraft(name: '  New Family ', description: 'D', tagline: 'T', logo: '/logo.png', enabled: true))).valueOrNull!;

      expect(family.id, 'fam-9');
      expect(FakeApi.bodyOf(fake.last('POST', 'families')), {
        'name': 'New Family',
        'description': 'D',
        'tagline': 'T',
        'logo': '/logo.png',
        'enabled': true,
      });
    });

    test('update puts the draft and reloads the stored family', () async {
      fake.noContent('PUT', 'families/fam-1');
      fake.json('GET', 'families/fam-1', _family('fam-1', name: 'Renamed'));

      final updated = (await repo.update(adminUser, 'fam-1', const FamilyDraft(name: 'Renamed', enabled: false))).valueOrNull!;

      expect(updated.name, 'Renamed');
      expect(FakeApi.bodyOf(fake.last('PUT', 'families/fam-1'))['enabled'], isFalse);
      expect(fake.sent('GET', 'families/fam-1'), hasLength(1));
    });

    test('setEnabled reads the family first so other fields are preserved', () async {
      fake.json('GET', 'families/fam-1', _family('fam-1', name: 'St Mary', enabled: false));
      fake.noContent('PUT', 'families/fam-1');

      final result = await repo.setEnabled(adminUser, 'fam-1', true);

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1'));
      expect(body['name'], 'St Mary');
      expect(body['description'], 'Desc fam-1');
      expect(body['tagline'], 'Tag fam-1');
      expect(body['enabled'], isTrue);
    });

    test('delete calls DELETE and maps family_not_empty to a validation failure', () async {
      fake.noContent('DELETE', 'families/fam-1');
      expect((await repo.delete(adminUser, 'fam-1')).isOk, isTrue);

      fake.problem('DELETE', 'families/fam-2', 409, 'family_not_empty');
      expect((await repo.delete(adminUser, 'fam-2')).failureOrNull, const ValidationFailure('families.err.notEmpty'));
    });

    test('assign, remove and move call their member endpoints', () async {
      fake.noContent('POST', 'families/fam-1/members');
      fake.noContent('DELETE', 'families/fam-1/members/u-2');
      fake.json('GET', 'accounts/u-2', {
        'row': {'familyId': 'fam-1'},
      });
      fake.noContent('POST', 'families/fam-1/members/u-2/move');

      expect((await repo.assign(adminUser, familyId: 'fam-1', userId: 'u-2', role: UserRole.servant)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/members')), {'userId': 'u-2', 'role': 'servant'});
      expect((await repo.remove(adminUser, familyId: 'fam-1', userId: 'u-2')).isOk, isTrue);

      final moved = await repo.move(adminUser, userId: 'u-2', toFamilyId: 'fam-2');
      expect(moved.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'families/fam-1/members/u-2/move')), {'toFamilyId': 'fam-2'});
    });

    test('move uses the stored family, not a caller supplied one, and fails for familyless users', () async {
      fake.json('GET', 'accounts/u-9', {
        'row': {'familyId': null},
      });

      final result = await repo.move(adminUser, userId: 'u-9', toFamilyId: 'fam-2');

      expect(result.failureOrNull, isA<NotFoundFailure>());
      expect(fake.sent('POST', 'families/x/members/u-9/move'), isEmpty);
      expect(fake.requests.where((r) => r.method == 'POST'), isEmpty);
    });
  });

  group('candidates', () {
    test('candidates lists active users outside the target family and skips admins', () async {
      fake.json('GET', 'accounts', _page([
        _account('u-in', role: 'student', familyId: 'fam-1', familyName: 'St Mary'),
        _account('u-out', role: 'servant', familyId: 'fam-2', familyName: 'St Mark'),
        _account('u-none', role: 'student', familyId: null, familyName: ''),
        _account('adm', role: 'admin', familyId: null, familyName: ''),
      ]));

      final candidates = (await repo.candidates(adminUser, 'fam-1')).valueOrNull!;

      expect(candidates.map((c) => c.id), ['u-out', 'u-none']);
      expect(candidates.first.familyName, 'St Mark');
      expect(candidates.last.familyName, isNull);
      expect(fake.last('GET', 'accounts').queryParameters['active'], true);
    });

    test('server errors map to failures', () async {
      fake.problem('GET', 'families', 403, 'forbidden');
      expect((await repo.families(staffUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('GET', 'accounts', 500, 'boom');
      expect((await repo.candidates(adminUser, 'fam-1')).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}
