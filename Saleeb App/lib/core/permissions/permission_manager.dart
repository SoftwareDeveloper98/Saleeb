import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';
import 'package:saleeb_app/core/permissions/remote_permission_repository.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Admin-only writes to the grants. Validates, persists, writes the audit
/// entry and tells [AuthorizationService] so every open screen refreshes.
class PermissionManager {
  PermissionManager(this._repo, this._authz);

  final PermissionRepository _repo;
  final AuthorizationService _authz;

  /// Roles that can receive grants. The Admin keeps everything; students only
  /// hold their own-account abilities (module [PermissionCatalog.selfModule]).
  static const grantableRoles = [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student];

  /// The modules a role (or a person of that role) can be given.
  static bool moduleFits(UserRole role, String module) =>
      role == UserRole.student ? module == PermissionCatalog.selfModule : module != PermissionCatalog.selfModule && ManagementCatalog.byId(module) != null;

  bool _isAdmin(AppUser a) => a.role == UserRole.admin;

  /// Every save sends the whole workspace, so two quick changes must not race:
  /// each write waits for the previous one and builds on what it saved.
  Future<void>? _queue;

  Future<Result<void>> _serial(Future<Result<void>> Function() body) {
    final previous = _queue;
    final run = previous == null ? body() : previous.then((_) => body());
    final done = run.then<void>((_) {}, onError: (Object _) {});
    _queue = done;
    done.whenComplete(() {
      if (identical(_queue, done)) _queue = null;
    });
    return run;
  }

  /// Reads the current workspace from the server so edits start from the
  /// latest saved state (another admin may have changed it).
  Future<Result<void>> refresh() => _serial(() async {
    final repo = _repo;
    if (repo is! RemotePermissionRepository) return const Result.ok(null);
    try {
      _authz.load(await repo.fetchWorkspace());
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  });

  Future<Result<void>> _commit(AppUser actor, PermissionGrants Function(PermissionGrants current) next, String target, String module, String summary) => _serial(() async {
    final withAudit = next(_authz.grants).withAudit(AuditEntry(at: DateTime.now(), actorId: actor.id, target: target, module: module, summary: summary));
    try {
      await _repo.save(withAudit);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
    _authz.load(_repo.load());
    return const Result.ok(null);
  });

  Future<Result<void>> setRoleGrant(AppUser actor, String roleKey, String module, ModuleGrant? grant) async {
    if (!_isAdmin(actor)) return const Result.err(UnauthorizedFailure());
    if (roleKey == UserRole.admin.id) return const Result.err(ValidationFailure('perm.err.role'));
    final role = roleKey.startsWith('custom:') ? UserRole.servant : UserRole.fromId(roleKey);
    if (!moduleFits(role, module)) return const Result.err(ValidationFailure('perm.err.module'));
    final sanitized = _sanitize(module, grant);
    return _commit(actor, (g) => g.withRole(roleKey, module, sanitized), 'role:$roleKey', module, _summary(sanitized));
  }

  Future<Result<void>> setUserGrant(AppUser actor, String userId, UserRole targetRole, String module, ModuleGrant? grant) async {
    if (!_isAdmin(actor)) return const Result.err(UnauthorizedFailure());
    if (targetRole == UserRole.admin) return const Result.err(ValidationFailure('perm.err.role'));
    if (!moduleFits(targetRole, module)) return const Result.err(ValidationFailure('perm.err.module'));
    final sanitized = _sanitize(module, grant);
    return _commit(actor, (g) => g.withUser(userId, module, sanitized), 'user:$userId', module, _summary(sanitized));
  }

  Future<Result<void>> resetAll(AppUser actor) async {
    if (!_isAdmin(actor)) return const Result.err(UnauthorizedFailure());
    return _serial(() => _reset(actor));
  }

  Future<Result<void>> _reset(AppUser actor) async {
    try {
      await _repo.reset();
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
    var after = _repo.load();
    if (after.audit.isEmpty) {
      after = after.withAudit(AuditEntry(at: DateTime.now(), actorId: actor.id, target: 'all', module: '*', summary: 'reset'));
    }
    _authz.load(after);
    return const Result.ok(null);
  }

  /// Keeps only known actions and makes any `allow` imply `view`.
  ModuleGrant? _sanitize(String module, ModuleGrant? g) {
    if (g == null) return null;
    if (module == PermissionCatalog.selfModule) {
      // Student abilities: known actions only, no `view` gate and no scope.
      var out = const ModuleGrant();
      g.actions.forEach((a, e) {
        if (PermissionCatalog.studentActions.contains(a)) out = out.withAction(a, e);
      });
      return out.isEmpty ? null : out;
    }
    final m = ManagementCatalog.byId(module)!;
    var out = const ModuleGrant();
    g.actions.forEach((a, e) {
      if (m.actions.contains(a)) out = out.withAction(a, e);
    });
    if (out.actions.values.contains(GrantEffect.allow) && out.effectOf(ManagementCatalog.view) == null) {
      out = out.withAction(ManagementCatalog.view, GrantEffect.allow);
    }
    final scope = g.scope == Scope.none || g.scope == Scope.self || g.scope == Scope.classes ? null : g.scope;
    return out.withScope(scope, g.familyIds);
  }

  String _summary(ModuleGrant? g) {
    if (g == null || g.isEmpty) return 'cleared';
    final allow = g.actions.entries.where((e) => e.value == GrantEffect.allow).map((e) => e.key).join(',');
    final deny = g.actions.entries.where((e) => e.value == GrantEffect.deny).map((e) => e.key).join(',');
    return 'allow[$allow] deny[$deny] scope=${g.scope?.name ?? 'inherit'}';
  }
}
