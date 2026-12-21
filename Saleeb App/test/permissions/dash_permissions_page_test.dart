import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_manager.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';
import 'package:saleeb_app/core/permissions/remote_permission_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/dashboard/data/remote_user_admin_repository.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_permissions_page.dart';
import 'package:saleeb_app/features/families/data/remote_family_repository.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';

import '../helpers/test_harness.dart';

class _AuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

const _admin = AppUser(id: 'adm', role: UserRole.admin, fullName: 'Admin', displayName: 'Admin', familyId: 'f1');
const _student = AppUser(id: 'st1', role: UserRole.student, fullName: 'Mina', displayName: 'Mina', familyId: 'f1');

void main() {
  late FakeApi api;
  late AuthorizationService authz;
  late PermissionManager mgr;
  Map<String, dynamic> server = {'roles': {}, 'users': {}, 'audit': []};

  // Dio must be created in the zone that runs the test (widget tests use a fake clock).
  void wire() {
    final dio = testDio(api);
    final repo = RemotePermissionRepository(dio);
    authz = AuthorizationService();
    mgr = PermissionManager(repo, authz);
    sl
      ..allowReassignment = true
      ..registerSingleton<AuthorizationService>(authz)
      ..registerSingleton<PermissionRepository>(repo)
      ..registerSingleton<PermissionManager>(mgr)
      ..registerSingleton<UserAdminRepository>(RemoteUserAdminRepository(dio))
      ..registerSingleton<FamilyRepository>(RemoteFamilyRepository(dio));
  }

  setUp(() {
    server = {'roles': {}, 'users': {}, 'audit': []};
    api = FakeApi()
      ..on('GET', 'permissions/workspace', (_) => FakeApi.jsonBody(server))
      ..on('PUT', 'permissions/workspace', (o) {
        server = jsonDecode(jsonEncode(o.data)) as Map<String, dynamic>;
        return FakeApi.jsonBody(server);
      })
      ..json('GET', 'accounts', {
        'items': [
          {'id': 'sec1', 'accountId': 'SEC-1', 'fullName': 'Sara', 'role': 'secretary', 'active': true, 'familyId': 'f1'},
          {'id': 'st1', 'accountId': 'STU-1', 'fullName': 'Mina', 'role': 'student', 'active': true, 'familyId': 'f1'},
          {'id': 'adm', 'accountId': 'ADM-1', 'fullName': 'Admin', 'role': 'admin', 'active': true},
        ],
        'hasNext': false,
      })
      ..json('GET', 'families', {'items': [{'id': 'f1', 'name': 'Fam'}], 'hasNext': false})
      ..json('GET', 'families/f1', {'id': 'f1', 'name': 'Fam', 'enabled': true});
    wire();
  });

  tearDown(() async {
    sl.allowReassignment = false;
    await sl.reset();
  });

  group('PermissionManager', () {
    test('students only take their own-account abilities, staff never do', () async {
      expect((await mgr.setRoleGrant(_admin, 'student', 'events', const ModuleGrant(actions: {'view': GrantEffect.allow}))).failureOrNull, isA<ValidationFailure>());
      expect((await mgr.setRoleGrant(_admin, 'servant', 'self', const ModuleGrant(actions: {'edit_profile': GrantEffect.deny}))).failureOrNull, isA<ValidationFailure>());
      expect((await mgr.setRoleGrant(_admin, 'admin', 'events', const ModuleGrant())).failureOrNull, isA<ValidationFailure>());
      expect(api.sent('PUT', 'permissions/workspace'), isEmpty);

      final ok = await mgr.setRoleGrant(_admin, 'student', 'self', const ModuleGrant(actions: {'join_challenges': GrantEffect.deny}));
      expect(ok.failureOrNull, isNull);
      expect(server['roles']['student']['self']['actions'], {'join_challenges': 'deny'});
      expect(authz.canSelf(_student, 'join_challenges'), isFalse);
      expect(authz.canSelf(_student, 'view_challenges'), isTrue);
      expect(authz.canSelf(_admin, 'join_challenges'), isTrue);

      await mgr.setUserGrant(_admin, 'st1', UserRole.student, 'self', const ModuleGrant(actions: {'join_challenges': GrantEffect.allow}));
      expect(authz.canSelf(_student, 'join_challenges'), isTrue, reason: 'a per-student allow beats the rule for all students');
    });

    test('quick changes are saved one after another and none is lost', () async {
      final gate = Completer<void>();
      var first = true;
      api.routes['PUT permissions/workspace'] = [
        (o) {
          server = jsonDecode(jsonEncode(o.data)) as Map<String, dynamic>;
          return FakeApi.jsonBody(server);
        },
      ];
      final slowDio = Dio(BaseOptions(baseUrl: 'http://saleeb.test/api/v1/'))
        ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) async {
          if (o.method == 'PUT' && first) {
            first = false;
            await gate.future;
          }
          h.next(o);
        }))
        ..httpClientAdapter = api;
      final repo = RemotePermissionRepository(slowDio);
      final m = PermissionManager(repo, authz);
      final a = m.setRoleGrant(_admin, 'servant', 'events', const ModuleGrant(actions: {'create': GrantEffect.allow}));
      final b = m.setRoleGrant(_admin, 'servant', 'shop', const ModuleGrant(actions: {'view': GrantEffect.deny}));
      gate.complete();
      await Future.wait([a, b]);
      expect((server['roles']['servant'] as Map).keys, containsAll(['events', 'shop']));
    });
  });

  testWidgets('admin edits a role and the students from the page', (tester) async {
    wire();
    final auth = _AuthBloc();
    whenListen(auth, const Stream<AuthState>.empty(), initialState: const AuthState.authenticated(_admin));
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp(
        locale: AppLocales.en,
        supportedLocales: AppLocales.supported,
        localizationsDelegates: [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: const Scaffold(body: DashPermissionsPage()),
      ),
    ));
    await tester.pumpAndSettle();
    expect(api.sent('GET', 'permissions/workspace'), hasLength(1), reason: 'edits start from the server copy');

    // Secretary role: open "Events", deny "Create".
    await tester.tap(find.text(enStrings['perm.m.events']!));
    await tester.pumpAndSettle();
    final createRow = find.ancestor(of: find.text(enStrings['perm.a.events.create']!), matching: find.byType(Wrap)).first;
    await tester.ensureVisible(createRow);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: createRow, matching: find.text(enStrings['perm.deny']!)));
    await tester.pumpAndSettle();
    expect(server['roles']['secretary']['events']['actions'], {'create': 'deny'});
    expect(tester.takeException(), isNull);

    // Students as a role: only their abilities are offered.
    await tester.fling(find.byType(ListView), const Offset(0, 3000), 3000);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('perm-role')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(enStrings['role.student']!).last);
    await tester.pumpAndSettle();
    expect(find.text(enStrings['perm.m.events']!), findsNothing);
    expect(find.text(enStrings['perm.m.student']!), findsOneWidget);
    final row = find.ancestor(of: find.text(enStrings['perm.a.self.view_leaderboards']!), matching: find.byType(Wrap)).first;
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: row, matching: find.text(enStrings['perm.deny']!)));
    await tester.pumpAndSettle();
    expect(server['roles']['student']['self']['actions'], {'view_leaderboards': 'deny'});
    expect(tester.takeException(), isNull);
  });
}
