import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/management_navigation.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_manager.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_access.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';

class _MemRepo implements PermissionRepository {
  PermissionGrants stored = PermissionGrants.empty;

  @override
  PermissionGrants load() => stored;

  @override
  Future<void> save(PermissionGrants grants) async => stored = grants;

  @override
  Future<void> reset() async => stored = PermissionGrants.empty;
}

AppUser u(String id, UserRole role, {String? family}) =>
    AppUser(id: id, role: role, fullName: id, displayName: id, phone: '0100', familyId: family, churchId: 'CH-001');

void main() {
  late AuthorizationService authz;
  late PermissionManager mgr;
  late _MemRepo repo;
  final admin = u('ADM', UserRole.admin);
  final secretary = u('SEC', UserRole.secretary, family: 'FAM-001');
  final assistant = u('AST', UserRole.assistantSecretary, family: 'FAM-001');
  final servant = u('SRV', UserRole.servant, family: 'FAM-001');
  final student = u('STU', UserRole.student, family: 'FAM-001');

  void fresh() {
    repo = _MemRepo();
    authz = AuthorizationService();
    authz.load(PermissionGrants.empty);
    mgr = PermissionManager(repo, authz);
  }

  test('admin always holds everything, students never', () {
    fresh();
    expect(authz.can(admin, 'events', 'delete'), isTrue);
    expect(authz.can(admin, 'lucky_wheel', 'edit_probabilities'), isTrue);
    expect(authz.can(student, 'events', 'view'), isFalse);
    expect(Rbac.has(student, Permission.manageEvents), isFalse);
  });

  test('shipped defaults are unchanged without grants', () {
    fresh();
    expect(authz.can(secretary, 'events', 'create'), isTrue);
    expect(authz.can(servant, 'events', 'view'), isFalse);
    // The family wheel is open to family staff by default (own family only).
    expect(authz.can(assistant, 'lucky_wheel', 'view'), isTrue);
    expect(authz.can(student, 'lucky_wheel', 'view'), isFalse);
    expect(Rbac.has(secretary, Permission.manageEvents), isTrue);
  });

  test('scenario A: the secretary manages the wheel of her own family only', () async {
    fresh();
    final wheel = FamilyWheelAccess(authz);
    expect(Rbac.has(secretary, Permission.manageWheel), isTrue);
    expect(wheel.can(secretary, WheelPerm.editProbabilities, 'FAM-001'), isTrue);
    // Another family is out of reach, whatever the role default says.
    expect(wheel.can(secretary, WheelPerm.editProbabilities, 'FAM-002'), isFalse);
    expect(wheel.can(admin, WheelPerm.editProbabilities, 'FAM-002'), isTrue);
    // The admin denies ONE action: everything else stays.
    final r = await mgr.setRoleGrant(
      admin,
      UserRole.secretary.id,
      'lucky_wheel',
      const ModuleGrant(actions: {'delete_prize': GrantEffect.deny}),
    );
    expect(r.isOk, isTrue);
    expect(wheel.can(secretary, WheelPerm.deletePrize, 'FAM-001'), isFalse);
    expect(wheel.can(secretary, WheelPerm.addPrize, 'FAM-001'), isTrue);
    expect(ManagementNavigationBuilder(authz).build(secretary).any((t) => t.id == 'lucky_wheel'), isTrue);
  });

  test('wheel permissions are granular: create campaign never implies publish', () async {
    fresh();
    final wheel = FamilyWheelAccess(authz);
    // Defaults: the assistant can create / edit campaigns, not publish or schedule.
    expect(wheel.can(assistant, WheelPerm.createCampaign, 'FAM-001'), isTrue);
    expect(wheel.can(assistant, WheelPerm.publishCampaign, 'FAM-001'), isFalse);
    expect(wheel.can(assistant, WheelPerm.scheduleCampaign, 'FAM-001'), isFalse);
    expect(wheel.can(assistant, WheelPerm.manageLimits, 'FAM-001'), isFalse);
    expect(wheel.can(servant, WheelPerm.view, 'FAM-001'), isTrue);
    expect(wheel.can(servant, WheelPerm.createCampaign, 'FAM-001'), isFalse);
    expect(wheel.can(student, WheelPerm.view, 'FAM-001'), isFalse);
    await mgr.setRoleGrant(admin, UserRole.assistantSecretary.id, 'lucky_wheel', const ModuleGrant(actions: {'publish_campaign': GrantEffect.allow}));
    expect(wheel.can(assistant, WheelPerm.publishCampaign, 'FAM-001'), isTrue);
    expect(wheel.can(assistant, WheelPerm.publishCampaign, 'FAM-002'), isFalse);
    // Students are never managers, whatever is granted.
    await mgr.setRoleGrant(admin, UserRole.student.id, 'lucky_wheel', const ModuleGrant(actions: {'view': GrantEffect.allow}));
    expect(wheel.can(student, WheelPerm.view, 'FAM-001'), isFalse);
  });

  test('scenario B: assistant secretary gets seasonal themes, then loses them', () async {
    fresh();
    await mgr.setRoleGrant(admin, UserRole.assistantSecretary.id, 'seasonal_theme', const ModuleGrant(actions: {'view': GrantEffect.allow, 'edit_themes': GrantEffect.allow}));
    final nav = ManagementNavigationBuilder(authz);
    expect(nav.build(assistant).any((t) => t.id == 'seasonal_theme'), isTrue);
    await mgr.setRoleGrant(admin, UserRole.assistantSecretary.id, 'seasonal_theme', null);
    expect(nav.build(assistant).any((t) => t.id == 'seasonal_theme'), isFalse);
    expect(Rbac.has(assistant, Permission.manageSeasons), isFalse);
  });

  test('scenario C: a servant manages events only in their family', () async {
    fresh();
    await mgr.setUserGrant(
      admin,
      servant.id,
      servant.role,
      'events',
      const ModuleGrant(actions: {'view': GrantEffect.allow, 'create': GrantEffect.allow, 'edit': GrantEffect.allow}, scope: Scope.family),
    );
    expect(authz.can(servant, 'events', 'create', familyId: 'FAM-001'), isTrue);
    expect(authz.can(servant, 'events', 'create', familyId: 'FAM-002'), isFalse);
    expect(authz.can(servant, 'events', 'delete'), isFalse);
    expect(Rbac.can(servant, Permission.manageEvents, familyId: 'FAM-001', churchId: 'CH-001'), isTrue);
    expect(Rbac.can(servant, Permission.manageEvents, familyId: 'FAM-002', churchId: 'CH-001'), isFalse);
  });

  test('extra families widen a family scope', () async {
    fresh();
    await mgr.setUserGrant(admin, servant.id, servant.role, 'events', const ModuleGrant(actions: {'view': GrantEffect.allow}, scope: Scope.family, familyIds: ['FAM-002']));
    expect(authz.can(servant, 'events', 'view', familyId: 'FAM-002'), isTrue);
    expect(Rbac.can(servant, Permission.manageEvents, familyId: 'FAM-002'), isTrue);
    expect(Rbac.can(servant, Permission.manageEvents, familyId: 'FAM-003'), isFalse);
  });

  test('explicit deny beats the role default and a role allow', () async {
    fresh();
    await mgr.setUserGrant(admin, secretary.id, secretary.role, 'events', const ModuleGrant(actions: {'delete': GrantEffect.deny}));
    expect(authz.can(secretary, 'events', 'delete'), isFalse);
    expect(authz.can(secretary, 'events', 'create'), isTrue);
    // A view deny closes the whole module and the coarse route permission.
    await mgr.setUserGrant(admin, secretary.id, secretary.role, 'events', const ModuleGrant(actions: {'view': GrantEffect.deny, 'create': GrantEffect.allow}));
    expect(authz.can(secretary, 'events', 'create'), isFalse);
    expect(Rbac.has(secretary, Permission.manageEvents), isFalse);
  });

  test('a user override refines a role deny', () async {
    fresh();
    await mgr.setRoleGrant(admin, UserRole.servant.id, 'events', const ModuleGrant(actions: {'view': GrantEffect.deny}));
    await mgr.setUserGrant(admin, servant.id, servant.role, 'events', const ModuleGrant(actions: {'view': GrantEffect.allow, 'edit': GrantEffect.allow}));
    expect(authz.can(servant, 'events', 'edit'), isTrue);
    expect(authz.can(u('SRV2', UserRole.servant), 'events', 'view'), isFalse);
  });

  test('only the admin can change grants; allow implies view; audit is kept', () async {
    fresh();
    final denied = await mgr.setRoleGrant(secretary, UserRole.servant.id, 'events', const ModuleGrant(actions: {'view': GrantEffect.allow}));
    expect(denied.failureOrNull is UnauthorizedFailure, isTrue);
    expect(authz.can(servant, 'events', 'view'), isFalse);

    await mgr.setRoleGrant(admin, UserRole.servant.id, 'events', const ModuleGrant(actions: {'edit': GrantEffect.allow}));
    expect(repo.stored.roleGrant('servant', 'events')!.effectOf('view'), GrantEffect.allow);
    expect(repo.stored.audit.length, 1);
    expect((await mgr.setUserGrant(admin, admin.id, admin.role, 'events', const ModuleGrant())).isErr, isTrue);
    expect((await mgr.setRoleGrant(admin, UserRole.student.id, 'events', const ModuleGrant())).isErr, isTrue);
  });

  test('changes notify listeners so open screens refresh', () async {
    fresh();
    var n = 0;
    authz.addListener(() => n++);
    await mgr.setRoleGrant(admin, UserRole.servant.id, 'events', const ModuleGrant(actions: {'view': GrantEffect.allow}));
    expect(n, 1);
    await mgr.resetAll(admin);
    expect(n, 2);
    expect(authz.can(servant, 'events', 'view'), isFalse);
  });

  test('grants survive a JSON round trip', () async {
    fresh();
    await mgr.setUserGrant(admin, servant.id, servant.role, 'events', const ModuleGrant(actions: {'view': GrantEffect.allow, 'delete': GrantEffect.deny}, scope: Scope.family, familyIds: ['FAM-002']));
    final back = PermissionGrants.fromJson(repo.stored.toJson());
    final g = back.userGrant(servant.id, 'events')!;
    expect(g.effectOf('delete'), GrantEffect.deny);
    expect(g.scope, Scope.family);
    expect(g.familyIds, ['FAM-002']);
  });
}
