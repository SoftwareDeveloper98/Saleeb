import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/delegation_manager.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/gamification/domain/gami_access.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';

class _MemRepo implements PermissionRepository {
  PermissionGrants stored = PermissionGrants.empty;
  @override
  PermissionGrants load() => stored;
  @override
  Future<void> save(PermissionGrants grants) async => stored = grants;
  @override
  Future<void> reset() async => stored = PermissionGrants.empty;
}

AppUser u(String id, UserRole role, String? fam) => AppUser(id: id, role: role, fullName: id, displayName: id, familyId: fam, churchId: 'CH-001');

Map<String, dynamic> grp(String id, String fam, String stage) => {'id': id, 'familyId': fam, 'stageId': stage, 'status': 'active'};
Map<String, dynamic> stg(String id, String fam) => {'id': id, 'familyId': fam, 'status': 'active'};
Map<String, dynamic> rel(String id, String g, String uid) => {'id': id, 'groupId': g, 'userId': uid, 'status': 'active'};
Map<String, dynamic> asg(String s, String g, String? sv) => {'id': 'A-$s', 'studentId': s, 'groupId': g, 'servantId': sv, 'status': 'active', 'isPrimary': true};

void main() {
  // Family 1: stages ST1, ST2; groups G1A,G1B (ST1), G2A (ST2).  Family 2: stage STX, group GX.
  final admin = u('ADM', UserRole.admin, null);
  final sec1 = u('SEC1', UserRole.secretary, 'F1');
  final sec2 = u('SEC2', UserRole.secretary, 'F2');
  final asst1 = u('AST1', UserRole.assistantSecretary, 'F1'); // G1A + G2A (two stages)
  final asst2 = u('AST2', UserRole.assistantSecretary, 'F1'); // G1B
  final asstX = u('ASTX', UserRole.assistantSecretary, 'F2');
  final srv1 = u('SRV1', UserRole.servant, 'F1'); // G1A, students s1 s2
  final srv2 = u('SRV2', UserRole.servant, 'F1'); // G1B, student s4
  final srvX = u('SRVX', UserRole.servant, 'F2');
  final s1 = u('s1', UserRole.student, 'F1');
  final s2 = u('s2', UserRole.student, 'F1');
  final s3 = u('s3', UserRole.student, 'F1'); // G1A, no servant
  final s4 = u('s4', UserRole.student, 'F1'); // G1B
  final s5 = u('s5', UserRole.student, 'F1'); // G2A
  final x1 = u('x1', UserRole.student, 'F2');
  final people = [admin, sec1, sec2, asst1, asst2, asstX, srv1, srv2, srvX, s1, s2, s3, s4, s5, x1];

  late AuthorizationService authz;
  late _MemRepo repo;
  late AccessEngine engine;
  late DelegationManager mgr;
  late GamiAccess gami;
  late DateTime clockNow;

  void fresh({bool studentsEnabled = false}) {
    final org = OrgTables(
      stages: [stg('ST1', 'F1'), stg('ST2', 'F1'), stg('STX', 'F2')],
      groups: [grp('G1A', 'F1', 'ST1'), grp('G1B', 'F1', 'ST1'), grp('G2A', 'F1', 'ST2'), grp('GX', 'F2', 'STX')],
      groupAssistants: [rel('1', 'G1A', 'AST1'), rel('2', 'G2A', 'AST1'), rel('3', 'G1B', 'AST2'), rel('4', 'GX', 'ASTX')],
      groupServants: [rel('5', 'G1A', 'SRV1'), rel('6', 'G1B', 'SRV2'), rel('7', 'GX', 'SRVX')],
      studentAssignments: [asg('s1', 'G1A', 'SRV1'), asg('s2', 'G1A', 'SRV1'), asg('s3', 'G1A', null), asg('s4', 'G1B', 'SRV2'), asg('s5', 'G2A', null), asg('x1', 'GX', 'SRVX')],
    );
    final dir = MemoryDirectory(users: people, org: org, families: ['F1', 'F2']);
    repo = _MemRepo();
    clockNow = DateTime.utc(2026, 12, 13, 12);
    AuthorizationService.clock = () => clockNow;
    authz = AuthorizationService()..load(PermissionGrants.empty);
    engine = AccessEngine(authz, dir);
    mgr = DelegationManager(repo, authz, engine);
    gami = GamiAccess(authz, () => org, (id) {
      final p = dir.user(id);
      return p == null ? null : (p.familyId ?? '', p.role);
    });
    if (studentsEnabled) {
      authz.load(authz.grants.withPolicy('F1', const FamilyPermissionPolicy(familyId: 'F1', studentPermissionsEnabled: true)));
    }
  }

  bool ok(Object? r) => (r as dynamic).isOk as bool;
  String? why(Object? r) => ((r as dynamic).failureOrNull as dynamic)?.message as String?;

  group('catalog', () {
    test('keys are unique, translated in both languages and in known modules', () {
      expect(PermissionCatalog.validate(), isEmpty);
    });
    test('spec-style aliases resolve to the real key', () {
      expect(PermissionCatalog.byKey('challenges.create')?.key, 'gamification.challenges_create');
      expect(PermissionCatalog.byKey('groups.assign_servant')?.key, 'org.assign_servants');
      expect(PermissionCatalog.byKey('nope.nothing'), isNull);
    });
    test('sensitive and admin-only metadata is set', () {
      expect(PermissionCatalog.byKey('gamification.cross_family_manage')!.delegatable, false);
      expect(PermissionCatalog.byKey('accounts.view_national_id')!.sensitive, true);
      expect(PermissionCatalog.byKey('permissions.delegate')!.requiresApproval, true);
    });
  });

  group('hierarchy: who may manage whom', () {
    setUp(fresh);
    test('admin manages everyone but another admin and never himself', () {
      expect(engine.canManageUser(admin, sec1).allowed, true);
      expect(engine.canManageUser(admin, s1).allowed, true);
      expect(engine.canManageUser(admin, admin).allowed, false);
    });
    test('secretary: own family staff only', () {
      expect(engine.canManageUser(sec1, asst1).allowed, true);
      expect(engine.canManageUser(sec1, srv2).allowed, true);
      expect(engine.canManageUser(sec1, srvX).allowed, false);
      expect(engine.canManageUser(sec1, sec2).allowed, false);
      expect(engine.canManageUser(sec1, admin).allowed, false);
      expect(engine.canManageUser(sec1, sec1).reason, 'perm.deny.self');
    });
    test('assistant: only servants of her own groups; never peers or above', () {
      expect(engine.canManageUser(asst1, srv1).allowed, true);
      expect(engine.canManageUser(asst1, srv2).allowed, false);
      expect(engine.canManageUser(asst1, asst2).allowed, false);
      expect(engine.canManageUser(asst1, sec1).allowed, false);
    });
    test('servant manages nobody by default; students never manage', () {
      expect(engine.canManageUser(srv1, s1).allowed, false);
      expect(engine.canManageUser(s1, s2).allowed, false);
      expect(engine.canManageUser(s1, srv1).allowed, false);
    });
    test('student targets need the Admin to switch student settings on for that family', () {
      expect(engine.canManageUser(sec1, s1).reason, 'perm.deny.studentsOff');
      fresh(studentsEnabled: true);
      expect(engine.canManageUser(sec1, s1).allowed, true);
      expect(engine.canManageUser(sec1, x1).allowed, false);
    });
    test('canManageFamily / canManageGroup', () {
      expect(engine.canManageFamily(sec1, 'F1').allowed, true);
      expect(engine.canManageFamily(sec1, 'F2').allowed, false);
      expect(engine.canManageFamily(asst1, 'F1').allowed, false);
      expect(engine.canManageFamily(admin, 'F2').allowed, true);
      expect(engine.canManageGroup(asst1, 'G1A').allowed, true);
      expect(engine.canManageGroup(asst1, 'G1B').allowed, false);
      expect(engine.canManageGroup(asst1, 'GX').allowed, false);
      expect(engine.canManageGroup(sec1, 'G1B').allowed, true);
      expect(engine.canManageGroup(srv1, 'G1A').allowed, false);
    });
    test('a lie about the role is rejected (identity comes from the directory)', () {
      final fake = u('SRV1', UserRole.admin, null);
      expect(engine.hasPermission(fake, 'gamification.view').reason, 'perm.deny.identity');
      expect(engine.canManageUser(fake, s1).allowed, false);
    });
  });

  group('delegation', () {
    setUp(fresh);
    test('a manager grants what she holds and it works at once; revoke removes it at once', () async {
      expect(engine.can(asst1, 'gamification.achievements_manage'), false);
      final r = await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow);
      expect(ok(r), true);
      expect(engine.can(asst1, 'gamification.achievements_manage'), true);
      await mgr.revoke(sec1, asst1.id, 'gamification.achievements_manage');
      expect(engine.can(asst1, 'gamification.achievements_manage'), false);
    });
    test('nobody grants what they do not hold', () async {
      final r = await mgr.grant(asst1, srv1.id, 'gamification.points_adjust', GrantEffect.allow, confirmed: true);
      expect(why(r), 'perm.deny.notHeld');
      final r2 = await mgr.grant(asst1, srv1.id, 'gamification.achievements_manage', GrantEffect.allow);
      expect(why(r2), 'perm.deny.notHeld');
    });
    test('no self-grant, no grant above or beside your level, no other family', () async {
      expect(why(await mgr.grant(sec1, sec1.id, 'gamification.view', GrantEffect.allow)), 'perm.deny.self');
      expect(why(await mgr.grant(asst1, sec1.id, 'gamification.view', GrantEffect.allow)), 'perm.deny.hierarchy');
      expect(why(await mgr.grant(asst1, asst2.id, 'gamification.view', GrantEffect.allow)), 'perm.deny.hierarchy');
      expect(why(await mgr.grant(sec1, srvX.id, 'gamification.view', GrantEffect.allow)), 'perm.deny.family');
      expect(why(await mgr.grant(sec2, srv1.id, 'gamification.view', GrantEffect.allow)), 'perm.deny.family');
    });
    test('admin-only and approval-gated permissions are not delegatable', () async {
      expect(why(await mgr.grant(sec1, asst1.id, 'gamification.cross_family_manage', GrantEffect.allow, confirmed: true)), 'perm.deny.notDelegatable');
      expect(why(await mgr.grant(sec1, asst1.id, 'permissions.delegate', GrantEffect.allow, confirmed: true)), 'perm.deny.needsApproval');
      expect(ok(await mgr.grant(admin, asst1.id, 'permissions.delegate', GrantEffect.allow, confirmed: true)), true);
    });
    test('sensitive permissions need an explicit confirmation', () async {
      expect(why(await mgr.grant(sec1, asst1.id, 'gamification.points_adjust', GrantEffect.allow)), 'perm.deny.confirm');
      expect(ok(await mgr.grant(sec1, asst1.id, 'gamification.points_adjust', GrantEffect.allow, confirmed: true)), true);
    });
    test('a delegated grant dies when the grantor loses the right', () async {
      await mgr.grant(admin, asst1.id, 'permissions.delegate', GrantEffect.allow, confirmed: true);
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow);
      expect(ok(await mgr.grant(asst1, srv1.id, 'gamification.achievements_manage', GrantEffect.allow)), true);
      expect(engine.can(srv1, 'gamification.achievements_manage'), true);
      await mgr.revoke(sec1, asst1.id, 'gamification.achievements_manage');
      expect(engine.can(srv1, 'gamification.achievements_manage'), false);
    });
    test('a lower grant never beats a higher restriction (family lock, locked entry)', () async {
      await mgr.setPolicy(admin, 'F1', const FamilyPermissionPolicy(familyId: 'F1', lockedDeny: ['gamification.challenges_create']));
      expect(engine.can(asst1, 'gamification.challenges_create'), false);
      expect(engine.can(srvX, 'gamification.view'), true);
      expect(why(await mgr.grant(sec1, srv1.id, 'gamification.challenges_create', GrantEffect.allow)), 'perm.deny.locked');
      // locked per-user restriction set by the Admin
      expect(ok(await mgr.grant(admin, srv1.id, 'gamification.points_view', GrantEffect.deny, locked: true)), true);
      expect(why(await mgr.grant(asst1, srv1.id, 'gamification.points_view', GrantEffect.allow)), 'perm.deny.higher');
      expect(why(await mgr.revoke(sec1, srv1.id, 'gamification.points_view')), 'perm.deny.higher');
      expect(why(await mgr.grant(sec1, srv1.id, 'gamification.points_view', GrantEffect.allow)), 'perm.deny.higher');
    });
    test('the family policy limits what a manager role may hand to a target role', () async {
      await mgr.setPolicy(admin, 'F1', FamilyPermissionPolicy(familyId: 'F1', delegation: {FamilyPermissionPolicy.pair('secretary', 'servant'): ['gamification.view']}));
      expect(ok(await mgr.grant(sec1, srv1.id, 'gamification.view', GrantEffect.allow)), true);
      expect(why(await mgr.grant(sec1, srv1.id, 'gamification.challenges_edit', GrantEffect.allow)), 'perm.deny.policy');
    });
    test('modules the Admin switched off for the family stay off', () async {
      await mgr.setPolicy(admin, 'F1', const FamilyPermissionPolicy(familyId: 'F1', allowedModules: ['events', 'org']));
      expect(engine.can(sec1, 'shop.products_view'), false);
      expect(engine.can(sec2, 'shop.products_view'), true);
      expect(why(await mgr.grant(sec1, srv1.id, 'shop.products_view', GrantEffect.allow)), 'perm.deny.moduleOff');
    });
    test('only the Admin writes a family policy', () async {
      expect(why(await mgr.setPolicy(sec1, 'F1', const FamilyPermissionPolicy(familyId: 'F1'))), 'perm.deny.hierarchy');
    });
    test('expired grants stop counting and the sweep logs them', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow, expiresAt: clockNow.add(const Duration(hours: 1)));
      expect(engine.can(asst1, 'gamification.achievements_manage'), true);
      clockNow = clockNow.add(const Duration(hours: 2));
      expect(engine.can(asst1, 'gamification.achievements_manage'), false);
      expect(await mgr.sweepExpired(), greaterThan(0));
      expect(authz.grants.audit.any((a) => a.action == 'expire'), true);
      expect(why(await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow, expiresAt: clockNow.subtract(const Duration(minutes: 1)))), 'perm.deny.expiry');
    });
    test('restore defaults clears direct entries only the actor may clear', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow);
      await mgr.grant(admin, asst1.id, 'gamification.points_view', GrantEffect.deny, locked: true);
      final r = await mgr.restoreDefaults(sec1, asst1.id);
      expect(ok(r), true);
      expect(engine.can(asst1, 'gamification.achievements_manage'), false);
      expect(engine.can(asst1, 'gamification.points_view'), false); // Admin restriction stays
    });
    test('audit records actor, target, previous and new value, family', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow, reason: 'trial');
      final e = authz.grants.audit.first;
      expect([e.actorId, e.target, e.action, e.permissionKey, e.previous, e.next, e.familyId, e.reason], ['SEC1', 'user:AST1', 'grant', 'gamification.achievements_manage', 'inherit', 'allow', 'F1', 'trial']);
    });
    test('grants survive a JSON round trip (backend-ready)', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow, groupIds: ['G1A'], expiresAt: clockNow.add(const Duration(days: 1)));
      await mgr.setPolicy(admin, 'F1', const FamilyPermissionPolicy(familyId: 'F1', lockedDeny: ['shop.view']));
      final back = PermissionGrants.fromJson(authz.grants.toJson());
      final mg = back.userGrant('AST1', 'gamification')!;
      expect(mg.groupIds, ['G1A']);
      expect(mg.meta['achievements_manage']!.grantedBy, 'SEC1');
      expect(back.policyOf('F1')!.lockedDeny, ['shop.view']);
    });
  });

  group('templates', () {
    setUp(fresh);
    test('default templates are seeded once and are editable', () async {
      await mgr.ensureSeeded();
      await mgr.ensureSeeded();
      expect(authz.grants.templates.length, 4);
      for (final t in authz.grants.templates) {
        for (final k in t.permissions.keys) {
          expect(PermissionCatalog.byKey(k) != null, true, reason: k);
        }
      }
      final t = authz.grants.templates.firstWhere((x) => x.id == 'tpl-servant-students');
      final saved = await mgr.saveTemplate(admin, t.copyWith(name: 'Servant — Students'));
      expect(ok(saved), true);
      expect(authz.grants.templates.firstWhere((x) => x.id == t.id).name, 'Servant — Students');
    });
    test('applying a template respects the manager\'s own rights', () async {
      await mgr.ensureSeeded();
      final r = await mgr.applyTemplate(sec1, asst1.id, 'tpl-assistant-group');
      expect(ok(r), true);
      final out = r.valueOrNull!;
      expect(out.skipped.containsKey('permissions.manage'), true); // sensitive: needs confirm
      expect(out.skipped['permissions.manage'], 'perm.deny.confirm');
      expect(out.applied.contains('gamification.challenges_create'), true);
      final r2 = await mgr.applyTemplate(sec1, asst1.id, 'tpl-assistant-group', confirmed: true);
      expect(r2.valueOrNull!.applied.contains('permissions.manage'), true);
    });
    test('a template for another role, or applied from below, is refused', () async {
      await mgr.ensureSeeded();
      expect(why(await mgr.applyTemplate(sec1, srv1.id, 'tpl-assistant-group')), 'perm.err.templateRole');
      expect(why(await mgr.applyTemplate(asst1, asst2.id, 'tpl-assistant-group')), 'perm.deny.hierarchy');
      expect(why(await mgr.applyTemplate(asst1, srvX.id, 'tpl-servant-students')), 'perm.deny.family');
    });
    test('a servant template applied by an assistant only gives what she holds', () async {
      await mgr.ensureSeeded();
      final r = await mgr.applyTemplate(asst1, srv1.id, 'tpl-servant-students', confirmed: true);
      expect(ok(r), true);
      for (final k in r.valueOrNull!.applied) {
        expect(engine.authzHolds(asst1, PermissionCatalog.byKey(k)!), true, reason: k);
      }
    });
    test('student template turns on own-account permissions (needs the family switch)', () async {
      await mgr.ensureSeeded();
      expect(why(await mgr.applyTemplate(sec1, s1.id, 'tpl-student-standard')), 'perm.deny.studentsOff');
      fresh(studentsEnabled: true);
      await mgr.ensureSeeded();
      expect(ok(await mgr.applyTemplate(sec1, s1.id, 'tpl-student-standard')), true);
    });
    test('a secretary can keep a template for her own family only', () async {
      final t = PermissionTemplate(id: '', name: 'Servants basic', role: 'servant', familyId: 'F1', permissions: {'gamification.challenges_view': GrantEffect.allow}, createdBy: '', updatedAt: clockNow);
      expect(ok(await mgr.saveTemplate(sec1, t)), true);
      final other = PermissionTemplate(id: '', name: 'x', role: 'servant', familyId: 'F2', permissions: {'gamification.challenges_view': GrantEffect.allow}, createdBy: '', updatedAt: clockNow);
      expect(why(await mgr.saveTemplate(sec1, other)), 'perm.deny.family');
      final bad = PermissionTemplate(id: '', name: 'y', role: 'servant', familyId: 'F1', permissions: {'gamification.cross_family_manage': GrantEffect.allow}, createdBy: '', updatedAt: clockNow);
      expect(why(await mgr.saveTemplate(sec1, bad)), 'perm.deny.notDelegatable');
    });
  });

  group('scope', () {
    setUp(fresh);
    test('group scope: an assistant reaches only her own groups', () {
      expect(engine.hasPermission(asst1, 'gamification.challenges_create', scope: const AccessScope.group('G1A')).allowed, true);
      expect(engine.hasPermission(asst1, 'gamification.challenges_create', scope: const AccessScope.group('G2A')).allowed, true);
      expect(engine.hasPermission(asst1, 'gamification.challenges_create', scope: const AccessScope.group('G1B')).reason, 'perm.deny.outOfScope');
      expect(engine.hasPermission(asst1, 'gamification.challenges_create', scope: const AccessScope.group('GX')).reason, 'perm.deny.family');
    });
    test('stage and family scope', () {
      expect(engine.hasPermission(asst2, 'gamification.challenges_create', scope: const AccessScope.stage('ST1')).allowed, true);
      expect(engine.hasPermission(asst2, 'gamification.challenges_create', scope: const AccessScope.stage('ST2')).allowed, false);
      expect(engine.hasPermission(sec1, 'gamification.challenges_create', scope: const AccessScope.stage('ST2')).allowed, true);
      expect(engine.hasPermission(sec1, 'gamification.challenges_create', scope: const AccessScope.family('F2')).reason, 'perm.deny.family');
      expect(engine.hasPermission(admin, 'gamification.challenges_create', scope: const AccessScope.family('F2')).allowed, true);
    });
    test('a tampered familyId is rejected: the family is re-resolved from stored relations', () {
      expect(engine.hasPermission(sec1, 'gamification.challenges_create', scope: const AccessScope.group('GX', familyId: 'F1')).reason, 'perm.deny.tampered');
      expect(engine.hasPermission(sec1, 'gamification.challenges_create', scope: const AccessScope.group('NOPE', familyId: 'F1')).reason, 'perm.deny.unknownTarget');
    });
    test('assigned students: a servant reaches only his own students', () {
      expect(engine.hasPermission(srv1, 'gamification.challenges_view', scope: const AccessScope.student('s1')).allowed, true);
      expect(engine.hasPermission(srv1, 'gamification.challenges_view', scope: const AccessScope.student('s3')).allowed, false);
      expect(engine.hasPermission(srv1, 'gamification.challenges_view', scope: const AccessScope.student('s4')).allowed, false);
      expect(engine.hasPermission(srv1, 'gamification.challenges_view', scope: const AccessScope.student('x1')).reason, 'perm.deny.family');
      expect(engine.hasPermission(asst1, 'gamification.challenges_view', scope: const AccessScope.student('s3')).allowed, true);
    });
    test('a delegated grant pinned to a group is narrower than the role', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow, groupIds: ['G1A']);
      expect(engine.hasPermission(asst1, 'gamification.achievements_manage', scope: const AccessScope.group('G1A')).allowed, true);
      expect(engine.hasPermission(asst1, 'gamification.achievements_manage', scope: const AccessScope.group('G2A')).allowed, false);
      expect(why(await mgr.grant(asst1, srv1.id, 'gamification.view', GrantEffect.allow, groupIds: ['G1B'])), 'perm.deny.outOfScope');
    });
    test('students: own account only, never management', () {
      expect(engine.hasPermission(s1, 'self.join_challenges', scope: AccessScope.own('s1')).allowed, true);
      expect(engine.hasPermission(s1, 'self.join_challenges', scope: AccessScope.own('s2')).allowed, false);
      expect(engine.hasPermission(s1, 'gamification.challenges_create').allowed, false);
      expect(engine.hasPermission(s1, 'permissions.manage').allowed, false);
    });
    test('switching account on the same device never leaks rights', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow);
      expect(engine.can(asst1, 'gamification.achievements_manage'), true);
      expect(engine.can(asst2, 'gamification.achievements_manage'), false);
      expect(engine.can(asstX, 'gamification.achievements_manage'), false);
    });
    test('two assistants can hold different permissions', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow);
      await mgr.grant(sec1, asst2.id, 'gamification.challenges_create', GrantEffect.deny);
      expect(engine.can(asst1, 'gamification.challenges_create'), true);
      expect(engine.can(asst2, 'gamification.challenges_create'), false);
      expect(engine.can(asst2, 'gamification.achievements_manage'), false);
    });
    test('student own-account permission can be taken away and restored', () async {
      fresh(studentsEnabled: true);
      expect(ok(await mgr.setStudentSelf(sec1, 's1', 'join_challenges', false)), true);
      expect(engine.hasPermission(s1, 'self.join_challenges', scope: AccessScope.own('s1')).reason, 'perm.deny.revoked');
      await mgr.setStudentSelf(sec1, 's1', 'join_challenges', true);
      expect(engine.hasPermission(s1, 'self.join_challenges', scope: AccessScope.own('s1')).allowed, true);
    });
  });

  group('challenge business rules', () {
    setUp(fresh);
    test('secretary: whole family, selected stages, cross-stage groups', () {
      expect(gami.challengeError(sec1, 'F1', const [], const []), isNull);
      expect(gami.challengeError(sec1, 'F1', const ['G1A', 'G2A'], const []), isNull);
      expect(gami.challengeError(sec1, 'F2', const ['GX'], const []), 'gami.err.family');
    });
    test('assistant: assigned groups only, one stage unless the Admin allows more', () async {
      expect(gami.challengeError(asst1, 'F1', const ['G1A'], const []), isNull);
      expect(gami.challengeError(asst1, 'F1', const ['G1A', 'G2A'], const []), 'gami.err.crossStage');
      expect(gami.challengeError(asst1, 'F1', const ['G1B'], const []), 'gami.err.scopeGroups');
      expect(gami.challengeError(asst1, 'F1', const [], const []), 'gami.err.scopeGroups');
      expect(gami.challengeError(asst1, 'F2', const ['GX'], const []), 'gami.err.family');
      await mgr.grant(admin, asst1.id, 'gamification.competitions_manage_scope', GrantEffect.allow, confirmed: true);
      expect(gami.challengeError(asst1, 'F1', const ['G1A', 'G2A'], const []), isNull);
      expect(gami.challengeError(asst1, 'F1', const [], const []), isNull);
    });
    test('servant: only his own assigned students', () {
      expect(gami.challengeError(srv1, 'F1', const ['G1A'], const ['s1', 's2']), isNull);
      expect(gami.challengeError(srv1, 'F1', const ['G1A'], const ['s3']), 'gami.err.servantStudents');
      expect(gami.challengeError(srv1, 'F1', const ['G1A'], const []), 'gami.err.servantStudents');
      expect(gami.challengeError(srv1, 'F1', const ['G1B'], const ['s4']), 'gami.err.scopeGroups');
      expect(gami.ownStudents('SRV1', const ['G1A']), ['s1', 's2']);
    });
    test('participants are students of the same family; staff and cross-family are rejected', () {
      expect(gami.challengeError(sec1, 'F1', const ['G1A'], const ['AST2']), 'gami.err.staffTarget');
      expect(gami.challengeError(sec1, 'F1', const ['G1A'], const ['x1']), 'gami.err.crossFamily');
      expect(gami.challengeError(sec1, 'F1', const ['GX'], const []), 'gami.err.crossFamily');
      expect(gami.challengeError(admin, 'F1', const ['GX'], const []), 'gami.err.crossFamily');
      expect(gami.challengeError(sec1, 'F1', const ['G1A'], const ['s4']), 'gami.err.participants');
    });
    test('students cannot create challenges', () {
      expect(gami.challengeError(s1, 'F1', const ['G1A'], const []), 'gami.err.studentCreate');
    });
    test('a revoked permission blocks the action immediately', () async {
      expect(gami.can(asst1, GamiPerm.chCreate, 'F1'), true);
      await mgr.grant(sec1, asst1.id, 'gamification.challenges_create', GrantEffect.deny);
      expect(gami.can(asst1, GamiPerm.chCreate, 'F1'), false);
      await mgr.revoke(sec1, asst1.id, 'gamification.challenges_create');
      expect(gami.can(asst1, GamiPerm.chCreate, 'F1'), true);
    });
    test('a delegated group pin narrows the gamification group scope', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.challenges_create', GrantEffect.allow, groupIds: ['G1A']);
      expect(gami.groupScope(asst1, 'F1'), {'G1A'});
      expect(gami.challengeError(asst1, 'F1', const ['G2A'], const []), 'gami.err.scopeGroups');
    });
    test('a servant can create for assigned students once the permission is given', () async {
      await mgr.grant(sec1, srv1.id, 'gamification.challenges_create', GrantEffect.allow);
      expect(gami.can(srv1, GamiPerm.chCreate, 'F1'), true);
      expect(gami.challengeError(srv1, 'F1', const ['G1A'], gami.ownStudents('SRV1', const ['G1A'])), isNull);
    });
  });

  group('UI contracts (route guard, categories, RTL/LTR names)', () {
    setUp(fresh);
    test('route guard for the management screen follows the hierarchy', () {
      expect(Rbac.canAccessPath(sec1, '/dash/access'), true);
      expect(Rbac.canAccessPath(asst1, '/staff/access'), true);
      expect(Rbac.canAccessPath(srv1, '/dash/access'), false);
      expect(Rbac.canAccessPath(s1, '/dash/access'), false);
      expect(Rbac.canAccessPath(admin, '/dash/access'), true);
    });
    test('a servant who was granted the authority reaches the screen and manages only his students', () async {
      fresh(studentsEnabled: true);
      await mgr.ensureSeeded();
      await mgr.applyTemplate(sec1, srv1.id, 'tpl-servant-permissions', confirmed: true);
      // the template carries `permissions.manage`, which a secretary may only pass with the delegate right she holds
      expect(engine.can(srv1, 'permissions.view'), true);
      expect(engine.canManageUser(srv1, s1).allowed, engine.can(srv1, 'permissions.manage'));
      expect(engine.canManageUser(srv1, s4).allowed, false);
      expect(engine.canManageUser(srv1, asst1).allowed, false);
    });
    test('every category has Arabic and English names, and they differ', () {
      for (final c in PermissionCatalog.categories) {
        expect(PermissionCatalog.ofCategory(c).isNotEmpty, true);
      }
      for (final d in PermissionCatalog.all) {
        expect(d.nameAr.isNotEmpty && d.nameEn.isNotEmpty, true, reason: d.key);
      }
      expect(PermissionCatalog.byKey('gamification.challenges_create')!.nameAr == PermissionCatalog.byKey('gamification.challenges_create')!.nameEn, false);
    });
    test('resolveAll labels inherited, direct and restricted rows', () async {
      await mgr.grant(sec1, asst1.id, 'gamification.achievements_manage', GrantEffect.allow);
      final rows = {for (final r in engine.resolveAll(asst1)) r.def.key: r};
      expect(rows['gamification.achievements_manage']!.source, 'user');
      expect(rows['gamification.achievements_manage']!.meta!.grantedBy, 'SEC1');
      expect(rows['gamification.challenges_create']!.source, 'default');
      expect(rows['gamification.challenges_create']!.allowed, true);
      expect(rows['gamification.points_adjust']!.allowed, false);
    });
  });
}
