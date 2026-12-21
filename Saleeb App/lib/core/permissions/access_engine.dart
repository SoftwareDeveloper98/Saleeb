import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/media/media_policy.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart' show ContentPolicy;
import 'package:saleeb_app/features/gamification/domain/gami_core.dart' show GamiPerm;
import 'package:saleeb_app/features/org/domain/org_access.dart' show OrgPolicy;
import 'package:saleeb_app/features/shop/domain/shop_core.dart' show ShopPerm;
import 'package:saleeb_app/features/community/domain/interaction_core.dart' show CommunityPerm;
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show ProfileLayoutPerm;

/// Where the engine reads real organisational facts from. The mock phase backs
/// it with the local database; the future API backs it with the server tables.
/// The engine NEVER trusts a role / family / group that the caller supplies:
/// it re-reads them through this interface.
abstract class PermissionDirectory {
  OrgTables get org;
  AppUser? user(String id);
  Iterable<String> get familyIds;

  /// Every person of a family (staff and students).
  Iterable<AppUser> people({String? familyId});
}

/// In-memory directory (tests and the pure harness).
class MemoryDirectory implements PermissionDirectory {
  MemoryDirectory({required Iterable<AppUser> users, required this.org, Iterable<String>? families})
    : _users = {for (final u in users) u.id: u},
      familyIds = families?.toList() ?? {for (final u in users) if (u.familyId != null && u.familyId!.isNotEmpty) u.familyId!}.toList();

  final Map<String, AppUser> _users;
  @override
  final OrgTables org;
  @override
  final List<String> familyIds;

  @override
  AppUser? user(String id) => _users[id];

  @override
  Iterable<AppUser> people({String? familyId}) => [for (final u in _users.values) if (familyId == null || u.familyId == familyId) u];
}

/// The engine's answer: always explicit, with a translation key for the reason.
class AccessDecision {
  const AccessDecision.allow([this.reason = 'perm.ok']) : allowed = true;
  const AccessDecision.deny(this.reason) : allowed = false;

  final bool allowed;
  final String reason;

  @override
  String toString() => allowed ? 'allow' : 'deny($reason)';
}

/// One row of the "effective permissions" view.
class ResolvedPermission {
  const ResolvedPermission({required this.def, required this.allowed, required this.source, this.meta, this.effect});

  final PermissionDefinition def;
  final bool allowed;

  /// `admin`, `user` (direct), `role`, `default` or `restricted`.
  final String source;
  final GrantMeta? meta;
  final GrantEffect? effect;

  bool get direct => source == 'user';
}

/// Centralised authorization: `hasPermission`, `canManageUser`,
/// `canManageGroup`, `canManageFamily` and the delegation validator.
///
/// Resolution order (first "no" wins):
///  1. identity — the user must exist in the directory with the claimed role;
///  2. definition — known and active, applicable to the role;
///  3. family / org scope — the target's family is re-resolved from stored
///     relations (a tampered `familyId` is rejected), and must be one of the
///     user's families;
///  4. role + hierarchy + inherited defaults + explicit grants/denies +
///     expiry + Admin restrictions (all inside [AuthorizationService.can]);
///  5. scope containment — the stage / group / student must be inside the
///     user's reach (own groups, own students, narrowed by grant limits).
///
/// Mock-phase note: this runs on the device, so it is NOT security. The same
/// rules must run again on the server for every request.
class AccessEngine {
  AccessEngine(this._authz, this._dir) {
    _authz.grantorHolds = (id, module, action) {
      final u = _dir.user(id);
      return u != null && _holds(u, module, action);
    };
  }

  final AuthorizationService _authz;
  final PermissionDirectory _dir;

  AuthorizationService get authz => _authz;
  PermissionDirectory get directory => _dir;
  OrgTables get _org => _dir.org;

  static int rank(UserRole r) => switch (r) {
    UserRole.student => 0,
    UserRole.servant => 1,
    UserRole.assistantSecretary => 2,
    UserRole.secretary => 3,
    UserRole.admin => 4,
  };

  // ---------------------------------------------------------------- identity

  /// The directory's record when it exists, `null` when the claim is false.
  AppUser? verified(AppUser? claimed) {
    if (claimed == null) return null;
    final real = _dir.user(claimed.id);
    if (real == null) return null;
    if (real.role != claimed.role) return null;
    return real;
  }

  String? familyOfUser(AppUser u) {
    final f = u.familyId;
    return f == null || f.isEmpty ? null : f;
  }

  /// Families a staff member works in (own + the ones the Admin added).
  Set<String> familiesOf(AppUser u) {
    if (u.role == UserRole.admin) return _dir.familyIds.toSet();
    final own = familyOfUser(u);
    return {?own, ...(_authz.grants.users[u.id]?.values.expand((g) => g.familyIds) ?? const <String>[])};
  }

  String? familyOfGroup(String id) => _org.groupById(id)?['familyId'] as String?;
  String? familyOfStage(String id) => _org.stageById(id)?['familyId'] as String?;
  String? familyOfStudent(String id) => _dir.user(id)?.familyId;

  /// Re-resolves the family of a scope from stored relations.
  String? resolveFamily(AccessScope s) => switch (s.type) {
    AccessScopeType.global => '',
    AccessScopeType.family => _dir.familyIds.contains(s.id) ? s.id : null,
    AccessScopeType.stage => familyOfStage(s.id),
    AccessScopeType.group => familyOfGroup(s.id),
    AccessScopeType.assignedStudents => familyOfStudent(s.id),
    AccessScopeType.own => _dir.user(s.id)?.familyId ?? '',
  };

  // ------------------------------------------------------------------ reach

  /// The shipped role default of one action; `null` = the module has no
  /// per-action table (the coarse gate decides).
  static bool? roleDefault(UserRole role, String module, String action) {
    switch (module) {
      case 'gamification':
        return GamiPerm.defaultAllows(role.id, action);
      case 'shop':
        return ShopPerm.defaultAllows(role.id, action);
      case 'community':
        return CommunityPerm.defaultAllows(role, action);
      case 'profile_layout':
        return ProfileLayoutPerm.defaultAllows(role, action);
      case 'org':
        return OrgPolicy.defaultAllows(role, action);
      case 'media':
        return MediaPolicy.defaultAllows(role, action);
      case 'home_page':
      case 'onboarding_internal':
        return ContentPolicy.defaultAllows(role, module, action);
    }
    return null;
  }

  bool _holds(AppUser u, String module, String action, {String? familyId}) {
    if (u.role == UserRole.admin) return true;
    if (u.role == UserRole.student) return false;
    if (module == 'permissions') return _permDefault(u, action, familyId);
    final m = ManagementCatalog.byId(module);
    if (m == null) return false;
    final e = _authz.effectOf(u, module, action);
    if (e == GrantEffect.deny || _authz.effectOf(u, module, ManagementCatalog.view) == GrantEffect.deny) return false;
    final scope = _authz.moduleScope(u, m);
    if (scope == Scope.none) return false;
    if (scope == Scope.family && familyId != null && familyId.isNotEmpty && !familiesOf(u).contains(familyId)) return false;
    if (e == GrantEffect.allow) return true;
    final d = roleDefault(u.role, module, action);
    return d ?? _authz.can(u, module, action, familyId: familyId);
  }

  /// The permission module has its own role defaults: view/manage for
  /// secretaries and assistants, `delegate` for secretaries; nothing for
  /// servants unless granted.
  bool _permDefault(AppUser u, String action, String? familyId) {
    final e = _authz.effectOf(u, 'permissions', action);
    if (e == GrantEffect.deny) return false;
    if (_authz.effectOf(u, 'permissions', 'view') == GrantEffect.deny) return false;
    if (familyId != null && familyId.isNotEmpty && !familiesOf(u).contains(familyId)) return false;
    if (e == GrantEffect.allow) return true;
    return switch (u.role) {
      UserRole.secretary => true,
      UserRole.assistantSecretary => action != 'delegate',
      _ => false,
    };
  }

  /// Groups [u] reaches in [familyId]. `null` = the whole family.
  Set<String>? groupReach(AppUser u, String familyId, {String module = ''}) {
    if (u.role == UserRole.admin || u.role == UserRole.secretary) return null;
    if (u.role == UserRole.student) return const {};
    if (module == 'gamification' && _holds(u, 'gamification', 'competitions_manage_scope', familyId: familyId)) return null;
    final mine = <String>{..._org.groupsOfServant(u.id), ..._org.groupsOfAssistant(u.id)};
    var out = {for (final g in mine) if (familyOfGroup(g) == familyId) g};
    if (module.isNotEmpty) {
      final lim = _authz.limitsOf(u, module);
      if (lim.groups.isNotEmpty) out = out.intersection(lim.groups.toSet());
      if (lim.stages.isNotEmpty) out = {for (final g in out) if (lim.stages.contains(_org.groupById(g)?['stageId'])) g};
    }
    return out;
  }

  String? groupOfStudent(String studentId) => _org.assignmentOf(studentId)?['groupId'] as String?;

  bool _inScope(AppUser u, AccessScope s, String family, String module) {
    switch (s.type) {
      case AccessScopeType.global:
        return false;
      case AccessScopeType.family:
        return true;
      case AccessScopeType.own:
        return s.id == u.id;
      case AccessScopeType.group:
        final r = groupReach(u, family, module: module);
        return r == null || r.contains(s.id);
      case AccessScopeType.stage:
        final r = groupReach(u, family, module: module);
        if (r == null) return true;
        return r.any((g) => _org.groupById(g)?['stageId'] == s.id);
      case AccessScopeType.assignedStudents:
        final g = groupOfStudent(s.id);
        if (u.role == UserRole.servant) {
          if (!_org.studentsOfServant(u.id).contains(s.id)) return false;
          final r = groupReach(u, family, module: module);
          return r == null || (g != null && r.contains(g));
        }
        final r = groupReach(u, family, module: module);
        return r == null || (g != null && r.contains(g));
    }
  }

  // ------------------------------------------------------------- hasPermission

  /// "May [user] do [key] against [scope]?" — the one entry point.
  AccessDecision hasPermission(AppUser? claimed, String key, {AccessScope? scope}) {
    final user = verified(claimed);
    if (user == null) return const AccessDecision.deny('perm.deny.identity');
    final def = PermissionCatalog.byKey(key);
    if (def == null) return const AccessDecision.deny('perm.deny.unknown');
    if (!def.active) return const AccessDecision.deny('perm.deny.inactive');
    if (user.role == UserRole.admin) return const AccessDecision.allow('perm.ok.admin');
    if (!def.appliesTo(user.role)) return const AccessDecision.deny('perm.deny.role');

    if (user.role == UserRole.student) return _student(user, def, scope);

    String? family;
    if (scope != null) {
      if (scope.type == AccessScopeType.global) return const AccessDecision.deny('perm.deny.scope');
      if (!def.scopes.contains(scope.type) && scope.type != AccessScopeType.family) return const AccessDecision.deny('perm.deny.scope');
      family = resolveFamily(scope);
      if (family == null) return const AccessDecision.deny('perm.deny.unknownTarget');
      if (scope.familyId.isNotEmpty && scope.type != AccessScopeType.family && scope.familyId != family) return const AccessDecision.deny('perm.deny.tampered');
      if (scope.type != AccessScopeType.own && !familiesOf(user).contains(family)) return const AccessDecision.deny('perm.deny.family');
    }
    if (!_holds(user, def.moduleId, def.action, familyId: family)) return const AccessDecision.deny('perm.deny.noGrant');
    if (scope != null && family != null && !_inScope(user, scope, family, def.moduleId)) return const AccessDecision.deny('perm.deny.outOfScope');
    return const AccessDecision.allow();
  }

  AccessDecision _student(AppUser u, PermissionDefinition def, AccessScope? scope) {
    if (!def.studentDefault) return const AccessDecision.deny('perm.deny.role');
    if (scope != null && (scope.type != AccessScopeType.own || scope.id != u.id)) return const AccessDecision.deny('perm.deny.outOfScope');
    final e = _authz.grants.userGrant(u.id, def.moduleId)?.effectOf(def.action, now: AuthorizationService.clock());
    return e == GrantEffect.deny ? const AccessDecision.deny('perm.deny.revoked') : const AccessDecision.allow('perm.ok.own');
  }

  bool can(AppUser? u, String key, {AccessScope? scope}) => hasPermission(u, key, scope: scope).allowed;

  // ----------------------------------------------------------------- manage

  AccessDecision canManageFamily(AppUser? claimed, String familyId) {
    final m = verified(claimed);
    if (m == null) return const AccessDecision.deny('perm.deny.identity');
    if (m.role == UserRole.admin) return _dir.familyIds.contains(familyId) ? const AccessDecision.allow('perm.ok.admin') : const AccessDecision.deny('perm.deny.unknownTarget');
    if (m.role != UserRole.secretary) return const AccessDecision.deny('perm.deny.hierarchy');
    if (!familiesOf(m).contains(familyId)) return const AccessDecision.deny('perm.deny.family');
    return hasPermission(m, 'permissions.manage', scope: AccessScope.family(familyId));
  }

  AccessDecision canManageGroup(AppUser? claimed, String groupId) {
    final m = verified(claimed);
    if (m == null) return const AccessDecision.deny('perm.deny.identity');
    final fam = familyOfGroup(groupId);
    if (fam == null) return const AccessDecision.deny('perm.deny.unknownTarget');
    if (m.role == UserRole.admin) return const AccessDecision.allow('perm.ok.admin');
    if (m.role == UserRole.student || m.role == UserRole.servant) return const AccessDecision.deny('perm.deny.hierarchy');
    if (!familiesOf(m).contains(fam)) return const AccessDecision.deny('perm.deny.family');
    final r = groupReach(m, fam);
    if (r != null && !r.contains(groupId)) return const AccessDecision.deny('perm.deny.outOfScope');
    return hasPermission(m, 'permissions.manage', scope: AccessScope.group(groupId));
  }

  /// May [manager] change the permissions of [target]?
  AccessDecision canManageUser(AppUser? claimed, AppUser? target) {
    final m = verified(claimed);
    if (m == null || target == null) return const AccessDecision.deny('perm.deny.identity');
    final t = _dir.user(target.id);
    if (t == null) return const AccessDecision.deny('perm.deny.unknownTarget');
    if (m.id == t.id) return const AccessDecision.deny('perm.deny.self');
    if (m.role == UserRole.admin) return t.role == UserRole.admin ? const AccessDecision.deny('perm.deny.admin') : const AccessDecision.allow('perm.ok.admin');
    if (m.role == UserRole.student) return const AccessDecision.deny('perm.deny.hierarchy');
    if (rank(m.role) <= rank(t.role)) return const AccessDecision.deny('perm.deny.hierarchy');
    final fam = familyOfUser(t);
    if (fam == null || !familiesOf(m).contains(fam)) return const AccessDecision.deny('perm.deny.family');
    if (t.role == UserRole.student && !(_authz.grants.policyOf(fam)?.studentPermissionsEnabled ?? false)) return const AccessDecision.deny('perm.deny.studentsOff');
    final can = hasPermission(m, 'permissions.manage', scope: AccessScope.family(fam));
    if (!can.allowed) return can;
    if (m.role == UserRole.secretary) return const AccessDecision.allow();
    // Assistant / servant: only people inside their own reach.
    final reach = groupReach(m, fam, module: 'permissions');
    if (reach == null) return const AccessDecision.allow();
    switch (t.role) {
      case UserRole.student:
        if (m.role == UserRole.servant && !_org.studentsOfServant(m.id).contains(t.id)) return const AccessDecision.deny('perm.deny.outOfScope');
        final g = groupOfStudent(t.id);
        return g != null && reach.contains(g) ? const AccessDecision.allow() : const AccessDecision.deny('perm.deny.outOfScope');
      case UserRole.servant:
        final theirs = _org.groupsOfServant(t.id);
        return theirs.any(reach.contains) ? const AccessDecision.allow() : const AccessDecision.deny('perm.deny.outOfScope');
      default:
        return const AccessDecision.deny('perm.deny.hierarchy');
    }
  }

  // --------------------------------------------------------------- delegation

  /// Keys [manager] could hand to [target] right now (for the UI list).
  List<PermissionDefinition> grantable(AppUser manager, AppUser target) {
    if (!canManageUser(manager, target).allowed) return const [];
    return [for (final d in PermissionCatalog.all) if (validateGrant(manager, target, d.key, GrantEffect.allow, confirmed: true).allowed) d];
  }

  /// Everything that must hold for [manager] to set [effect] on [target].
  AccessDecision validateGrant(
    AppUser? claimed,
    AppUser? target,
    String key,
    GrantEffect effect, {
    List<String> groupIds = const [],
    List<String> stageIds = const [],
    DateTime? expiresAt,
    bool confirmed = false,
    bool isTemplate = false,
  }) {
    final m = verified(claimed);
    if (m == null || target == null) return const AccessDecision.deny('perm.deny.identity');
    final def = PermissionCatalog.byKey(key);
    if (def == null || !def.active) return const AccessDecision.deny('perm.deny.unknown');
    final t = _dir.user(target.id);
    if (t == null) return const AccessDecision.deny('perm.deny.unknownTarget');
    final who = canManageUser(m, t);
    if (!who.allowed) return who;
    if (!def.appliesTo(t.role)) return const AccessDecision.deny('perm.deny.role');
    if (expiresAt != null && !expiresAt.isAfter(AuthorizationService.clock())) return const AccessDecision.deny('perm.deny.expiry');
    if (m.role == UserRole.admin) {
      return def.sensitive && !confirmed ? const AccessDecision.deny('perm.deny.confirm') : const AccessDecision.allow('perm.ok.admin');
    }
    final fam = familyOfUser(t)!;
    // Higher-level restrictions that a manager can never lift or work around.
    final policy = _authz.grants.policyOf(fam);
    if (policy != null) {
      if (policy.lockedDeny.contains(def.key)) return const AccessDecision.deny('perm.deny.locked');
      final mods = policy.allowedModules;
      if (mods != null && def.moduleId != 'permissions' && !mods.contains(def.moduleId)) return const AccessDecision.deny('perm.deny.moduleOff');
      final pair = policy.delegation[FamilyPermissionPolicy.pair(m.role.id, t.role.id)];
      if (pair != null && !pair.contains(def.key)) return const AccessDecision.deny('perm.deny.policy');
    }
    final existing = _authz.grants.userGrant(t.id, def.moduleId)?.meta[def.action];
    if (existing != null) {
      final r = UserRole.fromId(existing.grantedByRole);
      if (existing.locked || (existing.grantedByRole.isNotEmpty && rank(r) > rank(m.role))) return const AccessDecision.deny('perm.deny.higher');
    }
    if (effect == GrantEffect.allow) {
      if (!def.delegatable) return const AccessDecision.deny('perm.deny.notDelegatable');
      if (def.requiresApproval) return const AccessDecision.deny('perm.deny.needsApproval');
      // Nobody grants what they do not hold themselves.
      if (!_holds(m, def.moduleId, def.action, familyId: fam)) return const AccessDecision.deny('perm.deny.notHeld');
      if (def.moduleId == 'permissions' && def.action != 'view' && !_holds(m, 'permissions', 'delegate', familyId: fam)) return const AccessDecision.deny('perm.deny.noDelegate');
      if (def.moduleId == 'permissions' && t.role == UserRole.student) return const AccessDecision.deny('perm.deny.role');
    }
    if (def.sensitive && !confirmed) return const AccessDecision.deny('perm.deny.confirm');
    // Scope narrowing may only point at groups / stages the manager reaches.
    final reach = groupReach(m, fam);
    for (final g in groupIds) {
      if (familyOfGroup(g) != fam) return const AccessDecision.deny('perm.deny.family');
      if (reach != null && !reach.contains(g)) return const AccessDecision.deny('perm.deny.outOfScope');
    }
    for (final s in stageIds) {
      if (familyOfStage(s) != fam) return const AccessDecision.deny('perm.deny.family');
      if (reach != null && !reach.any((g) => _org.groupById(g)?['stageId'] == s)) return const AccessDecision.deny('perm.deny.outOfScope');
    }
    return const AccessDecision.allow();
  }

  /// Does [u] hold [d] (no scope)? Used by template validation.
  bool authzHolds(AppUser u, PermissionDefinition d) => _holds(u, d.moduleId, d.action, familyId: familyOfUser(u));

  // ----------------------------------------------------------------- explain

  /// The effective permissions of [u] with their source (inherited or direct).
  List<ResolvedPermission> resolveAll(AppUser u) {
    final out = <ResolvedPermission>[];
    for (final d in PermissionCatalog.all) {
      if (!d.appliesTo(u.role) && u.role != UserRole.admin) continue;
      if (u.role == UserRole.admin) {
        out.add(ResolvedPermission(def: d, allowed: true, source: 'admin'));
        continue;
      }
      if (u.role == UserRole.student) {
        if (!d.studentDefault) continue;
        final g = _authz.grants.userGrant(u.id, d.moduleId);
        final e = g?.effectOf(d.action, now: AuthorizationService.clock());
        out.add(ResolvedPermission(def: d, allowed: e != GrantEffect.deny, source: e == null ? 'default' : 'user', meta: g?.meta[d.action], effect: e));
        continue;
      }
      final allowed = _holds(u, d.moduleId, d.action);
      final src = _authz.sourceOf(u, d.moduleId, d.action);
      final g = _authz.grants.userGrant(u.id, d.moduleId);
      final eff = g?.effectOf(d.action, now: AuthorizationService.clock());
      out.add(ResolvedPermission(
        def: d,
        allowed: allowed,
        source: !allowed && src == 'default' ? 'restricted' : src,
        meta: g?.meta[d.action],
        effect: eff,
      ));
    }
    return out;
  }
}
