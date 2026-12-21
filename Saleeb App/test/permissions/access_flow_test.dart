import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/remote_permission_directory.dart';
import 'package:saleeb_app/core/permissions/remote_permission_repository.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _workspace({String effect = 'allow'}) => {
  'version': 1,
  'roles': {
    'secretary': {
      'home_page': {
        'actions': {'view': effect},
        'scope': 'family',
        'familyIds': ['fam-1'],
      },
    },
  },
  'users': {
    'u-1': {
      'home_page': {
        'actions': {'edit': 'allow'},
      },
    },
  },
  'audit': [
    {
      'at': '2026-12-19T09:00:00Z',
      'actorId': 'u-admin',
      'target': 'role:secretary',
      'module': 'home_page',
      'summary': 'granted view',
      'action': 'grant',
      'key': 'home_page.view',
    },
  ],
};

void main() {
  late FakeApi fake;
  late RemotePermissionRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemotePermissionRepository(testDio(fake));
  });

  group('RemotePermissionRepository', () {
    test('load starts empty and stays empty until a server call', () {
      expect(repo.load(), PermissionGrants.empty);
      expect(fake.requests, isEmpty);
    });

    test('save sends the workspace document and caches the normalized reply', () async {
      final grants = PermissionGrants.empty
          .withRole(
            'secretary',
            'home_page',
            const ModuleGrant(actions: {'view': GrantEffect.deny}, scope: Scope.family, familyIds: ['fam-1']),
          )
          .withUser('u-1', 'home_page', const ModuleGrant(actions: {'edit': GrantEffect.allow}));
      fake.json('PUT', 'permissions/workspace', _workspace());

      await repo.save(grants);

      final request = fake.last('PUT', 'permissions/workspace');
      expect(FakeApi.bodyOf(request), grants.toJson());
      final cached = repo.load();
      expect(cached.roleGrant('secretary', 'home_page')!.effectOf('view'), GrantEffect.allow);
      expect(cached.roleGrant('secretary', 'home_page')!.scope, Scope.family);
      expect(cached.roleGrant('secretary', 'home_page')!.familyIds, ['fam-1']);
      expect(cached.userGrant('u-1', 'home_page')!.effectOf('edit'), GrantEffect.allow);
      expect(cached.audit.single.summary, 'granted view');
      expect(cached.audit.single.permissionKey, 'home_page.view');
    });

    test('reset posts to workspace/reset and replaces the cached grants', () async {
      fake.json('PUT', 'permissions/workspace', _workspace());
      await repo.save(PermissionGrants.empty);
      expect(repo.load().roles, isNotEmpty);

      fake.json('POST', 'permissions/workspace/reset', {'version': 1, 'roles': {}, 'users': {}, 'audit': []});
      await repo.reset();

      expect(fake.sent('POST', 'permissions/workspace/reset'), hasLength(1));
      expect(repo.load().roles, isEmpty);
      expect(repo.load().users, isEmpty);
      expect(repo.load().audit, isEmpty);
    });

    test('fetchWorkspace reads and caches a workspace returned by the server', () async {
      fake.json('GET', 'permissions/workspace', _workspace(effect: 'deny'));

      final fetched = await repo.fetchWorkspace();

      expect(fake.sent('GET', 'permissions/workspace'), hasLength(1));
      expect(fetched.roleGrant('secretary', 'home_page')!.effectOf('view'), GrantEffect.deny);
      expect(repo.load(), same(fetched));
    });

    test('customRoles GET and saveCustomRoles PUT pass the payload through', () async {
      final roles = {
        'roles': [
          {'id': 'cr-1', 'nameEn': 'Media team', 'baseRole': 'servant'},
        ],
        'assignments': {'u-9': 'cr-1'},
      };
      fake.json('GET', 'permissions/custom-roles', roles);
      expect(await repo.customRoles(), roles);

      final update = {
        'roles': [
          {'id': 'cr-1', 'nameEn': 'Media team', 'baseRole': 'servant', 'scopes': {'home_page': 'family'}},
        ],
        'assignments': <String, String>{},
      };
      fake.json('PUT', 'permissions/custom-roles', update);
      expect(await repo.saveCustomRoles(update), update);
      expect(FakeApi.bodyOf(fake.last('PUT', 'permissions/custom-roles')), update);
    });

    test('customRoles falls back to an empty document when the server sends null', () async {
      fake.on('GET', 'permissions/custom-roles', (_) => FakeApi.jsonBody(null));
      expect(await repo.customRoles(), isEmpty);
    });

    test('assignCustomRole sends the role id and null clears it', () async {
      fake.json('PUT', 'permissions/users/u-9/custom-role', {'userId': 'u-9', 'customRoleId': 'cr-1'});
      final assigned = await repo.assignCustomRole('u-9', 'cr-1');
      expect(assigned['customRoleId'], 'cr-1');
      expect(FakeApi.bodyOf(fake.last('PUT', 'permissions/users/u-9/custom-role')), {'customRoleId': 'cr-1'});

      fake.routes.clear();
      fake.json('PUT', 'permissions/users/u-9/custom-role', {'userId': 'u-9', 'customRoleId': null});
      final cleared = await repo.assignCustomRole('u-9', null);
      expect(cleared['customRoleId'], isNull);
      expect(FakeApi.bodyOf(fake.last('PUT', 'permissions/users/u-9/custom-role')), {'customRoleId': null});
    });

    test('catalog lists the server permission catalog', () async {
      fake.json('GET', 'permissions/catalog', [
        {'key': 'home_page.view', 'module': 'home_page', 'action': 'view', 'labelEn': 'View home'},
      ]);
      final rows = await repo.catalog();
      expect(rows.single['key'], 'home_page.view');
    });

    test('mine returns the granted keys and only sends familyId when given', () async {
      fake.json('GET', 'permissions/me', ['home_page.view', 'attendance.scan']);
      expect(await repo.mine(), {'home_page.view', 'attendance.scan'});
      expect(fake.last('GET', 'permissions/me').queryParameters, isEmpty);

      fake.routes.clear();
      fake.json('GET', 'permissions/me', ['home_page.view']);
      expect(await repo.mine(familyId: 'fam-1'), {'home_page.view'});
      expect(fake.last('GET', 'permissions/me').queryParameters, {'familyId': 'fam-1'});
    });

    test('userGrants reads the per-user grants list', () async {
      fake.json('GET', 'permissions/users/u-9', [
        {'key': 'home_page.view', 'effect': 'allow', 'familyId': 'fam-1'},
      ]);
      final rows = await repo.userGrants('u-9');
      expect(rows.single['key'], 'home_page.view');
      expect(rows.single['effect'], 'allow');
    });

    test('setUserGrants serializes grants with UTC expiry and returns the saved rows', () async {
      fake.json('PUT', 'permissions/users/u-9', [
        {'key': 'home_page.view', 'effect': 'allow'},
        {'key': 'attendance.scan', 'effect': 'deny'},
      ]);
      final saved = await repo.setUserGrants(
        'u-9',
        familyId: 'fam-1',
        grants: [
          (key: 'home_page.view', effect: 'allow', expiresAt: DateTime.utc(2027, 1, 2, 3, 4, 5)),
          (key: 'attendance.scan', effect: 'deny', expiresAt: null),
        ],
      );
      expect(saved.map((e) => e['key']), ['home_page.view', 'attendance.scan']);
      final body = FakeApi.bodyOf(fake.last('PUT', 'permissions/users/u-9'));
      expect(body['familyId'], 'fam-1');
      expect(body['grants'], [
        {'key': 'home_page.view', 'effect': 'allow', 'expiresAt': '2027-01-02T03:04:05.000Z'},
        {'key': 'attendance.scan', 'effect': 'deny', 'expiresAt': null},
      ]);
    });

    test('server errors propagate to the caller', () async {
      fake.problem('PUT', 'permissions/workspace', 403, 'forbidden');
      await expectLater(
        repo.save(PermissionGrants.empty),
        throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 403)),
      );
    });
  });

  group('RemotePermissionDirectory', () {
    test('signed out: nobody is visible and no families exist', () {
      final directory = RemotePermissionDirectory(() => null);
      expect(directory.user(studentUser.id), isNull);
      expect(directory.familyIds, isEmpty);
      expect(directory.people(), isEmpty);
      expect(directory.org, isA<OrgTables>());
    });

    test('signed in: only the current user and their own family are exposed', () {
      final directory = RemotePermissionDirectory(() => studentUser);
      expect(directory.user(studentUser.id), same(studentUser));
      expect(directory.user(otherStudentUser.id), isNull);
      expect(directory.familyIds, ['fam-1']);
      expect(directory.people(), [studentUser]);
      expect(directory.people(familyId: 'fam-1'), [studentUser]);
      expect(directory.people(familyId: 'fam-2'), isEmpty);
    });

    test('a user without a family still resolves as themselves but lists no families', () {
      final directory = RemotePermissionDirectory(() => adminUser);
      expect(adminUser.familyId, isNull);
      expect(directory.user(adminUser.id), same(adminUser));
      expect(directory.familyIds, isEmpty);
      expect(directory.people(), [adminUser]);
      expect(directory.people(familyId: 'fam-1'), isEmpty);
    });
  });
}
