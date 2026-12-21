import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// What happened when a template was applied.
class TemplateOutcome {
  const TemplateOutcome(this.applied, this.skipped);

  final List<String> applied;

  /// key → reason key of the rule that stopped it.
  final Map<String, String> skipped;
}

/// The shipped starting templates. They are copied into storage once
/// ([PermissionGrants.templatesSeeded]) and from then on are ordinary,
/// editable templates; nothing reads this list at decision time.
abstract final class DefaultTemplates {
  static const _gamiAssistant = [
    'gamification.view', 'gamification.competitions_view', 'gamification.competitions_create', 'gamification.competitions_edit', 'gamification.competitions_publish',
    'gamification.challenges_view', 'gamification.challenges_create', 'gamification.challenges_edit', 'gamification.challenges_review_submissions', 'gamification.challenges_approve',
    'gamification.challenges_reject', 'gamification.achievements_view', 'gamification.leaderboards_view_group', 'gamification.points_view',
  ];

  static List<PermissionTemplate> build(DateTime at) => [
    PermissionTemplate(
      id: 'tpl-assistant-group',
      name: 'Assistant Secretary — Full Group Management',
      role: UserRole.assistantSecretary.id,
      description: 'Run the assigned groups: competitions, challenges, servants and students.',
      permissions: {
        for (final k in [..._gamiAssistant, 'org.view', 'org.assign_servants', 'org.assign_students', 'accounts.view', 'permissions.view', 'permissions.manage']) k: GrantEffect.allow,
      },
      createdBy: 'system',
      updatedAt: at,
    ),
    PermissionTemplate(
      id: 'tpl-servant-students',
      name: 'Servant — Student and Attendance Management',
      role: UserRole.servant.id,
      description: 'Look after their own students: challenges, review and student records.',
      permissions: {
        for (final k in ['gamification.view', 'gamification.challenges_view', 'gamification.challenges_create', 'gamification.challenges_edit', 'gamification.challenges_review_submissions', 'gamification.challenges_approve', 'gamification.leaderboards_view_group', 'gamification.points_view', 'org.view', 'accounts.view']) k: GrantEffect.allow,
      },
      createdBy: 'system',
      updatedAt: at,
    ),
    PermissionTemplate(
      id: 'tpl-servant-permissions',
      name: 'Servant — Student Permission Manager',
      role: UserRole.servant.id,
      description: 'A servant who may also set permissions for their own students.',
      permissions: {for (final k in ['permissions.view', 'permissions.manage']) k: GrantEffect.allow},
      createdBy: 'system',
      updatedAt: at,
    ),
    PermissionTemplate(
      id: 'tpl-student-standard',
      name: 'Student — Standard Access',
      role: UserRole.student.id,
      description: 'Own profile, challenges, evidence and the leaderboards of their scope.',
      permissions: {for (final a in PermissionCatalog.studentActions) PermissionCatalog.keyOf(PermissionCatalog.selfModule, a): GrantEffect.allow},
      createdBy: 'system',
      updatedAt: at,
    ),
  ];
}

/// Every write that changes who may do what — below the Admin.
///
/// Each method re-checks the whole rule set through [AccessEngine] (identity,
/// hierarchy, family, scope, "you cannot give what you do not hold", the
/// family policy, locked Admin restrictions), writes an audit entry with the
/// previous and new value, persists, and reloads [AuthorizationService] so
/// every open screen and every repository sees the change immediately.
class DelegationManager {
  DelegationManager(this._repo, this._authz, this._engine);

  final PermissionRepository _repo;
  final AuthorizationService _authz;
  final AccessEngine _engine;

  DateTime _now() => AuthorizationService.clock();

  Result<T> _no<T>(String reason) => Result.err(ValidationFailure(reason));

  Future<void> _commit(PermissionGrants next) async {
    await _repo.save(next);
    _authz.load(_repo.load());
  }

  AuditEntry _entry(AppUser actor, AppUser? target, String action, String key, String prev, String next, {String family = '', String scope = '', String reason = '', String summary = ''}) => AuditEntry(
    at: _now(),
    actorId: actor.id,
    target: target == null ? '' : 'user:${target.id}',
    module: key.contains('.') ? key.split('.').first : '*',
    summary: summary.isEmpty ? '$action $key' : summary,
    action: action,
    permissionKey: key,
    previous: prev,
    next: next,
    familyId: family,
    scope: scope,
    reason: reason,
  );

  String _effectName(GrantEffect? e) => e?.name ?? 'inherit';

  String _scopeName(List<String> groups, List<String> stages) {
    if (groups.isEmpty && stages.isEmpty) return 'family';
    return [if (stages.isNotEmpty) 'stages:${stages.join('|')}', if (groups.isNotEmpty) 'groups:${groups.join('|')}'].join(';');
  }

  /// Applies one entry to [g]; returns the new grants.
  PermissionGrants _write(PermissionGrants g, AppUser actor, AppUser target, PermissionDefinition d, GrantEffect effect, {List<String> groups = const [], List<String> stages = const [], DateTime? expires, String template = '', bool locked = false}) {
    final m = ManagementCatalog.byId(d.moduleId);
    var mg = g.userGrant(target.id, d.moduleId) ?? const ModuleGrant();
    final info = GrantMeta(grantedBy: actor.id, grantedByRole: actor.role.id, at: _now(), expiresAt: expires, template: template, locked: locked);
    mg = mg.withAction(d.action, effect, info: info);
    if (effect == GrantEffect.allow && d.action != ManagementCatalog.view && mg.effectOf(ManagementCatalog.view) == null) {
      mg = mg.withAction(ManagementCatalog.view, GrantEffect.allow, info: GrantMeta(grantedBy: actor.id, grantedByRole: actor.role.id, at: _now(), expiresAt: expires, template: '_auto'));
    }
    // A servant has no shipped reach in most modules: a delegated grant is pinned to the family.
    if (m != null && mg.scope == null && Rbac.baseScopeFor(target, m.gate) == Scope.none) mg = mg.withScope(Scope.family, const []);
    if (groups.isNotEmpty || stages.isNotEmpty) mg = mg.withScope(mg.scope, mg.familyIds, groups: groups, stages: stages);
    return g.withUser(target.id, d.moduleId, mg);
  }

  /// Grants or denies one permission to [targetId].
  Future<Result<void>> grant(
    AppUser actor,
    String targetId,
    String key,
    GrantEffect effect, {
    List<String> groupIds = const [],
    List<String> stageIds = const [],
    DateTime? expiresAt,
    String reason = '',
    bool confirmed = false,
    bool locked = false,
  }) async {
    final target = _engine.directory.user(targetId);
    final d = PermissionCatalog.byKey(key);
    if (target == null || d == null) return _no('perm.deny.unknown');
    if (locked && actor.role != UserRole.admin) return _no('perm.deny.locked');
    final v = _engine.validateGrant(actor, target, d.key, effect, groupIds: groupIds, stageIds: stageIds, expiresAt: expiresAt, confirmed: confirmed);
    if (!v.allowed) return _no(v.reason);
    final before = _authz.grants.userGrant(target.id, d.moduleId)?.effectOf(d.action);
    var next = _write(_authz.grants, actor, target, d, effect, groups: groupIds, stages: stageIds, expires: expiresAt, locked: locked);
    next = next.withAudit(_entry(actor, target, locked ? 'override' : (effect == GrantEffect.allow ? 'grant' : 'deny'), d.key, _effectName(before), effect.name, family: target.familyId ?? '', scope: _scopeName(groupIds, stageIds), reason: reason));
    await _commit(next);
    return const Result.ok(null);
  }

  /// Removes one explicit entry (the person falls back to inherited rights).
  Future<Result<void>> revoke(AppUser actor, String targetId, String key, {String reason = '', bool confirmed = false}) async {
    final target = _engine.directory.user(targetId);
    final d = PermissionCatalog.byKey(key);
    if (target == null || d == null) return _no('perm.deny.unknown');
    final who = _engine.canManageUser(actor, target);
    if (!who.allowed) return _no(who.reason);
    final mg = _authz.grants.userGrant(target.id, d.moduleId);
    final cur = mg?.actions[d.action];
    if (cur == null) return const Result.ok(null);
    final meta = mg!.meta[d.action];
    if (actor.role != UserRole.admin && meta != null && (meta.locked || AccessEngine.rank(UserRole.fromId(meta.grantedByRole)) > AccessEngine.rank(actor.role))) return _no('perm.deny.higher');
    if (d.sensitive && !confirmed) return _no('perm.deny.confirm');
    var next = _drop(_authz.grants, target.id, d);
    next = next.withAudit(_entry(actor, target, 'revoke', d.key, cur.name, 'inherit', family: target.familyId ?? '', reason: reason));
    await _commit(next);
    return const Result.ok(null);
  }

  PermissionGrants _drop(PermissionGrants g, String userId, PermissionDefinition d) {
    var mg = g.userGrant(userId, d.moduleId);
    if (mg == null) return g;
    mg = mg.withAction(d.action, null);
    final stillAllows = mg.actions.entries.any((e) => e.value == GrantEffect.allow && e.key != ManagementCatalog.view);
    if (!stillAllows && mg.meta[ManagementCatalog.view]?.template == '_auto') mg = mg.withAction(ManagementCatalog.view, null);
    return g.withUser(userId, d.moduleId, mg);
  }

  /// Puts [targetId] back to the inherited defaults (only entries the actor may touch).
  Future<Result<int>> restoreDefaults(AppUser actor, String targetId, {String reason = ''}) async {
    final target = _engine.directory.user(targetId);
    if (target == null) return _no('perm.deny.unknown');
    final who = _engine.canManageUser(actor, target);
    if (!who.allowed) return _no(who.reason);
    var g = _authz.grants;
    var n = 0;
    final mods = g.users[target.id];
    if (mods != null) {
      for (final me in mods.entries.toList()) {
        for (final ae in me.value.actions.entries.toList()) {
          final meta = me.value.meta[ae.key];
          if (actor.role != UserRole.admin && meta != null && (meta.locked || AccessEngine.rank(UserRole.fromId(meta.grantedByRole)) > AccessEngine.rank(actor.role))) continue;
          final d = PermissionCatalog.byKey('${me.key}.${ae.key}');
          if (d == null) continue;
          g = _drop(g, target.id, d);
          n++;
        }
      }
    }
    g = g.withAudit(_entry(actor, target, 'restore', '*', '$n entries', 'defaults', family: target.familyId ?? '', reason: reason, summary: 'restore defaults'));
    await _commit(g);
    return Result.ok(n);
  }

  // --------------------------------------------------------------- templates

  /// Copies the shipped templates into storage on first use.
  Future<void> ensureSeeded() async {
    if (_authz.grants.templatesSeeded) return;
    await _commit(_authz.grants.withSeededTemplates([..._authz.grants.templates, ...DefaultTemplates.build(_now())]));
  }

  /// Templates [manager] may use: global ones and their own family's.
  List<PermissionTemplate> templatesFor(AppUser manager, {UserRole? role}) {
    final fam = manager.familyId ?? '';
    return [
      for (final t in _authz.grants.templates)
        if ((manager.role == UserRole.admin || t.familyId.isEmpty || t.familyId == fam) && (role == null || t.role == role.id) && AccessEngine.rank(UserRole.fromId(t.role)) < AccessEngine.rank(manager.role) + (manager.role == UserRole.admin ? 1 : 0)) t,
    ];
  }

  Future<Result<TemplateOutcome>> applyTemplate(AppUser actor, String targetId, String templateId, {bool confirmed = false, String reason = ''}) async {
    final target = _engine.directory.user(targetId);
    if (target == null) return _no('perm.deny.unknown');
    final who = _engine.canManageUser(actor, target);
    if (!who.allowed) return _no(who.reason);
    PermissionTemplate? t;
    for (final x in _authz.grants.templates) {
      if (x.id == templateId) t = x;
    }
    if (t == null) return _no('perm.err.template');
    if (t.role != target.role.id) return _no('perm.err.templateRole');
    if (t.familyId.isNotEmpty && t.familyId != target.familyId) return _no('perm.deny.family');
    var g = _authz.grants;
    final applied = <String>[];
    final skipped = <String, String>{};
    for (final e in t.permissions.entries) {
      final d = PermissionCatalog.byKey(e.key);
      if (d == null) {
        skipped[e.key] = 'perm.deny.unknown';
        continue;
      }
      if (target.role == UserRole.student) {
        if (!d.studentDefault) {
          skipped[e.key] = 'perm.deny.role';
          continue;
        }
        g = _writeSelf(g, actor, target, d, e.value, t.id);
        applied.add(d.key);
        continue;
      }
      final v = _engine.validateGrant(actor, target, d.key, e.value, confirmed: confirmed, isTemplate: true);
      if (!v.allowed) {
        skipped[d.key] = v.reason;
        continue;
      }
      g = _write(g, actor, target, d, e.value, template: t.id);
      applied.add(d.key);
    }
    g = g.withAudit(_entry(actor, target, 'template', t.id, '', '${applied.length} applied, ${skipped.length} skipped', family: target.familyId ?? '', reason: reason, summary: 'template ${t.name}'));
    await _commit(g);
    return Result.ok(TemplateOutcome(applied, skipped));
  }

  PermissionGrants _writeSelf(PermissionGrants g, AppUser actor, AppUser target, PermissionDefinition d, GrantEffect e, String tpl) {
    final mg = (g.userGrant(target.id, d.moduleId) ?? const ModuleGrant()).withAction(d.action, e, info: GrantMeta(grantedBy: actor.id, grantedByRole: actor.role.id, at: _now(), template: tpl));
    return g.withUser(target.id, d.moduleId, mg);
  }

  /// Student own-account permission on/off (only when the Admin enabled student settings for the family).
  Future<Result<void>> setStudentSelf(AppUser actor, String studentId, String action, bool allowed, {String reason = ''}) async {
    final target = _engine.directory.user(studentId);
    final d = PermissionCatalog.byKey(PermissionCatalog.keyOf(PermissionCatalog.selfModule, action));
    if (target == null || d == null || target.role != UserRole.student) return _no('perm.deny.unknown');
    final who = _engine.canManageUser(actor, target);
    if (!who.allowed) return _no(who.reason);
    final before = _authz.grants.userGrant(target.id, d.moduleId)?.effectOf(d.action);
    var g = allowed ? _drop(_authz.grants, target.id, d) : _writeSelf(_authz.grants, actor, target, d, GrantEffect.deny, '');
    g = g.withAudit(_entry(actor, target, allowed ? 'restore' : 'revoke', d.key, _effectName(before), allowed ? 'inherit' : 'deny', family: target.familyId ?? '', reason: reason));
    await _commit(g);
    return const Result.ok(null);
  }

  /// Creates or edits a template. Admin: any (global or family). Others: their own family,
  /// for a lower role, and only keys they hold and may delegate.
  Future<Result<PermissionTemplate>> saveTemplate(AppUser actor, PermissionTemplate t) async {
    final real = _engine.verified(actor);
    if (real == null) return _no('perm.deny.identity');
    if (t.name.trim().isEmpty || t.name.length > 80) return _no('perm.err.name');
    final role = UserRole.fromId(t.role);
    if (role == UserRole.admin) return _no('perm.deny.admin');
    PermissionTemplate? old;
    for (final x in _authz.grants.templates) {
      if (x.id == t.id) old = x;
    }
    if (old != null && old.familyId != t.familyId) return _no('perm.deny.family');
    if (real.role != UserRole.admin) {
      final fam = real.familyId ?? '';
      if (t.familyId != fam || fam.isEmpty) return _no('perm.deny.family');
      if (AccessEngine.rank(role) >= AccessEngine.rank(real.role)) return _no('perm.deny.hierarchy');
      if (old != null && old.createdBy != real.id && AccessEngine.rank(UserRole.fromId(old.createdBy.isEmpty ? 'servant' : _engine.directory.user(old.createdBy)?.role.id ?? 'student')) > AccessEngine.rank(real.role)) return _no('perm.deny.higher');
    }
    for (final e in t.permissions.entries) {
      final d = PermissionCatalog.byKey(e.key);
      if (d == null) return _no('perm.deny.unknown');
      if (!d.appliesTo(role)) return _no('perm.deny.role');
      if (real.role != UserRole.admin && e.value == GrantEffect.allow) {
        if (!d.delegatable || d.requiresApproval) return _no('perm.deny.notDelegatable');
        if (!_engine.authzHolds(real, d)) return _no('perm.deny.notHeld');
      }
    }
    final stored = PermissionTemplate(
      id: t.id.isEmpty ? 'tpl-${_now().microsecondsSinceEpoch}' : t.id,
      name: t.name.trim(),
      role: t.role,
      familyId: t.familyId,
      permissions: {for (final e in t.permissions.entries) PermissionCatalog.normalize(e.key): e.value},
      description: t.description.trim(),
      createdBy: old?.createdBy ?? real.id,
      updatedAt: _now(),
    );
    final g = _authz.grants.withTemplate(stored).withAudit(_entry(real, null, 'template', stored.id, old == null ? '' : '${old.permissions.length} keys', '${stored.permissions.length} keys', family: stored.familyId, summary: 'save template ${stored.name}'));
    await _commit(g);
    return Result.ok(stored);
  }

  Future<Result<void>> deleteTemplate(AppUser actor, String id) async {
    final real = _engine.verified(actor);
    if (real == null) return _no('perm.deny.identity');
    PermissionTemplate? old;
    for (final x in _authz.grants.templates) {
      if (x.id == id) old = x;
    }
    if (old == null) return const Result.ok(null);
    if (real.role != UserRole.admin && (old.familyId != real.familyId || AccessEngine.rank(UserRole.fromId(old.role)) >= AccessEngine.rank(real.role))) return _no('perm.deny.hierarchy');
    final g = _authz.grants.withoutTemplate(id).withAudit(_entry(real, null, 'template', id, old.name, 'deleted', family: old.familyId, summary: 'delete template ${old.name}'));
    await _commit(g);
    return const Result.ok(null);
  }

  // ------------------------------------------------------------------ policy

  /// Admin only: what ONE family may use and delegate, and the locked restrictions.
  Future<Result<void>> setPolicy(AppUser actor, String familyId, FamilyPermissionPolicy policy, {String reason = ''}) async {
    if (actor.role != UserRole.admin || _engine.verified(actor) == null) return _no('perm.deny.hierarchy');
    if (!_engine.directory.familyIds.contains(familyId)) return _no('perm.deny.unknownTarget');
    final mods = policy.allowedModules;
    if (mods != null && mods.any((m) => ManagementCatalog.byId(m) == null)) return _no('perm.err.module');
    for (final k in [...policy.lockedDeny, for (final v in policy.delegation.values) ...v]) {
      if (PermissionCatalog.byKey(k) == null) return _no('perm.deny.unknown');
    }
    final prev = _authz.grants.policyOf(familyId);
    final next = FamilyPermissionPolicy(
      familyId: familyId,
      allowedModules: mods,
      delegation: policy.delegation,
      studentPermissionsEnabled: policy.studentPermissionsEnabled,
      lockedDeny: [for (final k in policy.lockedDeny) PermissionCatalog.normalize(k)],
    );
    final g = _authz.grants.withPolicy(familyId, next).withAudit(_entry(actor, null, 'policy', '*', prev == null ? 'none' : 'set', 'set', family: familyId, reason: reason, summary: 'family policy'));
    await _commit(g);
    return const Result.ok(null);
  }

  // ------------------------------------------------------------------ expiry

  /// Removes grants whose expiry has passed and logs each one (call on app
  /// start and whenever the permission screen opens). Decisions are already
  /// correct without it: an expired entry never counts.
  Future<int> sweepExpired() async {
    final now = _now();
    var g = _authz.grants;
    var n = 0;
    for (final ue in g.users.entries.toList()) {
      for (final me in ue.value.entries.toList()) {
        for (final ae in me.value.actions.keys.toList()) {
          final meta = me.value.meta[ae];
          if (meta == null || !meta.expiredAt(now)) continue;
          final d = PermissionCatalog.byKey('${me.key}.$ae');
          if (d == null) continue;
          final who = _engine.directory.user(ue.key);
          g = _drop(g, ue.key, d).withAudit(AuditEntry(at: now, actorId: 'system', target: 'user:${ue.key}', module: me.key, summary: 'expired ${d.key}', action: 'expire', permissionKey: d.key, previous: me.value.actions[ae]?.name ?? '', next: 'inherit', familyId: who?.familyId ?? ''));
          n++;
        }
      }
    }
    if (n > 0) await _commit(g);
    return n;
  }
}
