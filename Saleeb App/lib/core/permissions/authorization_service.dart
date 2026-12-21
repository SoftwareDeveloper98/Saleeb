import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// The one place that answers "may this user do this in that module?".
///
/// Precedence, strongest first (the first level that has an opinion wins):
///   1. Admin: always allowed, nothing can reduce it.
///   2. Students: never get management access.
///   3. The module's `view` gate: an explicit `deny` (user, then role) closes
///      the whole module no matter what else is allowed.
///   4. User grant for the action (`deny` or `allow`).
///   5. Role grant for the action (custom role key first, then built-in role).
///   6. The shipped role defaults ([Rbac.baseScopeFor]): a role that already
///      holds the module's gate permission may do every action, as before.
/// Scope: the user grant's scope, else the role grant's, else the base
/// scope, else `church` for a role that was *given* access. A family scope
/// reaches the user's own family plus the grant's `familyIds`.
///
/// This runs on the device in the mock phase, so it is NOT security: the
/// future backend must re-run the same rules for every request.
class AuthorizationService extends ChangeNotifier {
  AuthorizationService() {
    _instance = this;
    Rbac.grantResolver = _resolveGate;
    Rbac.extraFamilies = _extraFamilies;
  }

  static AuthorizationService? _instance;

  /// Created on demand so repositories also work in unit tests.
  static AuthorizationService get instance => _instance ??= AuthorizationService();

  PermissionGrants _grants = PermissionGrants.empty;
  int _revision = 0;

  PermissionGrants get grants => _grants;

  /// Bumps on every change; widgets and the router listen to refresh.
  int get revision => _revision;

  void load(PermissionGrants g) {
    _grants = g;
    _revision++;
    notifyListeners();
  }

  // ------------------------------------------------------------ evaluation

  List<String> _roleKeys(AppUser u) {
    final c = Rbac.customRoleOf(u.id);
    return [if (c != null) 'custom:${c.id}', u.role.id];
  }

  /// Extra families the admin granted this user in [module] (a family-scope grant).
  List<String> grantFamilies(AppUser user, String module) => _scopeGrant(user, module)?.familyIds ?? const [];

  /// Clock used for expiry (tests replace it).
  static DateTime Function() clock = DateTime.now;

  /// Set by `AccessEngine`: does the grantor still hold the permission they
  /// delegated? A delegated grant dies with the grantor's own right.
  bool Function(String grantorId, String module, String action)? grantorHolds;

  int _depth = 0;

  /// Does the family policy (Admin boundaries) switch this action off?
  bool _policyBlocks(AppUser user, String module, String action) {
    final p = _grants.policyOf(user.familyId);
    if (p == null) return false;
    final mods = p.allowedModules;
    if (mods != null && module != 'permissions' && !mods.contains(module)) return true;
    return p.lockedDeny.contains('$module.$action');
  }

  /// `allow` / `deny` / `null` (inherit) for one action.
  ///
  /// A lower-level grant never beats a higher-level restriction: the family
  /// policy (module off / locked key), an Admin role-level `deny`, and a
  /// grantor who lost the right all win over a delegated user grant.
  GrantEffect? effectOf(AppUser user, String module, String action) {
    if (user.role != UserRole.admin && _policyBlocks(user, module, action)) return GrantEffect.deny;
    final now = clock();
    final ugm = _grants.userGrant(user.id, module);
    var ug = ugm?.effectOf(action, now: now);
    final meta = ugm?.meta[action];
    final delegated = meta != null && meta.grantedByRole.isNotEmpty && meta.grantedByRole != UserRole.admin.id;
    if (ug == GrantEffect.allow && delegated && grantorHolds != null) {
      if (_depth > 4) {
        ug = null;
      } else {
        _depth++;
        try {
          if (!grantorHolds!(meta.grantedBy, module, action)) ug = null;
        } finally {
          _depth--;
        }
      }
    }
    GrantEffect? role;
    for (final k in _roleKeys(user)) {
      final rg = _grants.roleGrant(k, module)?.effectOf(action, now: now);
      if (rg != null) {
        role = rg;
        break;
      }
    }
    if (ug != null) {
      if (ug == GrantEffect.allow && delegated && role == GrantEffect.deny) return GrantEffect.deny;
      return ug;
    }
    return role;
  }

  /// Where the current answer for [action] comes from (for the "inherited vs
  /// direct" view): `user`, `role`, `default` or `none`.
  String sourceOf(AppUser user, String module, String action) {
    final now = clock();
    if (_grants.userGrant(user.id, module)?.effectOf(action, now: now) != null) return 'user';
    for (final k in _roleKeys(user)) {
      if (_grants.roleGrant(k, module)?.effectOf(action, now: now) != null) return 'role';
    }
    return 'default';
  }

  /// Concrete groups / stages a delegated grant is limited to (empty = no extra limit).
  ({List<String> groups, List<String> stages}) limitsOf(AppUser user, String module) {
    final g = _grants.userGrant(user.id, module);
    return (groups: g?.groupIds ?? const [], stages: g?.stageIds ?? const []);
  }

  ModuleGrant? _scopeGrant(AppUser user, String module) {
    final ug = _grants.userGrant(user.id, module);
    if (ug?.scope != null) return ug;
    for (final k in _roleKeys(user)) {
      final rg = _grants.roleGrant(k, module);
      if (rg?.scope != null) return rg;
    }
    return null;
  }

  bool _hasAnyGrant(AppUser user, String module) =>
      _grants.userGrant(user.id, module) != null || _roleKeys(user).any((k) => _grants.roleGrant(k, module) != null);

  /// Scope the user holds in [module] (`none` = no access at all).
  Scope moduleScope(AppUser user, ManagementModule m) {
    if (user.role == UserRole.admin) return Scope.all;
    if (user.role == UserRole.student) return Scope.none;
    final view = effectOf(user, m.id, ManagementCatalog.view);
    if (view == GrantEffect.deny) return Scope.none;
    final base = Rbac.baseScopeFor(user, m.gate);
    final sg = _scopeGrant(user, m.id);
    if (view == GrantEffect.allow || base != Scope.none) {
      if (sg?.scope != null) {
        // A grant may only narrow a role that already reaches further.
        final narrower = base == Scope.none || sg!.scope!.index <= base.index || sg.scope == Scope.family;
        return narrower ? sg!.scope! : base;
      }
      return base != Scope.none ? base : Scope.church;
    }
    return Scope.none;
  }

  /// Does the user hold [action] of [module]? Pass [familyId] to check a
  /// concrete target against a family scope.
  bool can(AppUser? user, String module, String action, {String? familyId}) {
    if (user == null) return false;
    if (user.role == UserRole.admin) return true;
    if (user.role == UserRole.student) return false;
    final m = ManagementCatalog.byId(module);
    if (m == null) return false;
    final scope = moduleScope(user, m);
    if (scope == Scope.none) return false;
    final e = effectOf(user, module, action);
    if (e == GrantEffect.deny) return false;
    if (e == null && action != ManagementCatalog.view) {
      // Nothing explicit: only a role that has the gate by default gets it.
      if (Rbac.baseScopeFor(user, m.gate) == Scope.none) return false;
    }
    if (scope == Scope.family && familyId != null) {
      return familyId == user.familyId || (_scopeGrant(user, module)?.familyIds.contains(familyId) ?? false);
    }
    return true;
  }

  /// Student own-account abilities (`self.*`, see [PermissionCatalog.studentActions]).
  /// On unless the Admin switched them off: a per-student grant wins, then the
  /// rule for all students (role key `student`). Staff are never limited here.
  /// Mirrors the server's `AccessService`.
  bool canSelf(AppUser? user, String action) {
    if (user == null) return false;
    if (user.role != UserRole.student) return true;
    final now = clock();
    final own = _grants.userGrant(user.id, PermissionCatalog.selfModule)?.effectOf(action, now: now);
    if (own != null) return own == GrantEffect.allow;
    return _grants.roleGrant(UserRole.student.id, PermissionCatalog.selfModule)?.effectOf(action, now: now) != GrantEffect.deny;
  }

  /// `null` when allowed, otherwise the failure to return from a repository.
  Failure? deny(AppUser? user, String module, String action, {String? familyId}) =>
      can(user, module, action, familyId: familyId) ? null : const UnauthorizedFailure();

  bool canView(AppUser? user, String module) => can(user, module, ManagementCatalog.view);

  /// Every action of [module] the user holds (for the UI and for docs).
  List<String> actionsOf(AppUser user, ManagementModule m) => [for (final a in m.actions) if (can(user, m.id, a)) a];

  // ---------------------------------------------------- Rbac integration

  Scope? _resolveGate(AppUser user, Permission p) {
    if (user.role == UserRole.admin || user.role == UserRole.student) return null;
    final b = ManagementCatalog.bindingOf(p);
    if (b == null) return null;
    final (m, action) = b;
    if (!_hasAnyGrant(user, m.id)) return null;
    final e = effectOf(user, m.id, action);
    final view = effectOf(user, m.id, ManagementCatalog.view);
    if (view == GrantEffect.deny || e == GrantEffect.deny) return Scope.none;
    if (e == GrantEffect.allow && (view == GrantEffect.allow || Rbac.baseScopeFor(user, m.gate) != Scope.none)) {
      return moduleScope(user, m);
    }
    if (e == null && view == GrantEffect.allow && action == ManagementCatalog.view) return moduleScope(user, m);
    if (e == null && Rbac.baseScopeFor(user, p) != Scope.none) return moduleScope(user, m);
    return null;
  }

  List<String> _extraFamilies(AppUser user, Permission p) {
    final b = ManagementCatalog.bindingOf(p);
    if (b == null) return const [];
    return _scopeGrant(user, b.$1.id)?.familyIds ?? const [];
  }
}
