import 'package:saleeb_app/core/auth/rbac.dart';

enum GrantEffect { allow, deny }

/// Who set one action, when, and until when (backend-ready audit of a grant).
class GrantMeta {
  const GrantMeta({required this.grantedBy, this.grantedByRole = '', required this.at, this.expiresAt, this.template = '', this.locked = false});

  final String grantedBy;

  /// `UserRole.id` of the grantor: a lower role can never change what a higher one set.
  final String grantedByRole;
  final DateTime at;
  final DateTime? expiresAt;

  /// Template id this entry came from (empty = set by hand).
  final String template;

  /// Set by the Admin as a mandatory restriction: managers cannot lift it.
  final bool locked;

  bool expiredAt(DateTime now) => expiresAt != null && !now.isBefore(expiresAt!);

  Map<String, Object?> toJson() => {
    'by': grantedBy,
    if (grantedByRole.isNotEmpty) 'role': grantedByRole,
    'at': at.toIso8601String(),
    if (expiresAt != null) 'exp': expiresAt!.toIso8601String(),
    if (template.isNotEmpty) 'tpl': template,
    if (locked) 'locked': true,
  };

  static GrantMeta? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = DateTime.tryParse('${j['at']}');
    if (at == null) return null;
    return GrantMeta(
      grantedBy: '${j['by']}',
      grantedByRole: '${j['role'] ?? ''}',
      at: at,
      expiresAt: DateTime.tryParse('${j['exp']}'),
      template: '${j['tpl'] ?? ''}',
      locked: j['locked'] == true,
    );
  }
}

/// What one role or one user may do inside one module.
///
/// An action that is absent *inherits* (falls through to the next level).
class ModuleGrant {
  const ModuleGrant({this.actions = const {}, this.scope, this.familyIds = const [], this.groupIds = const [], this.stageIds = const [], this.meta = const {}});

  final Map<String, GrantEffect> actions;

  /// Optional narrowing to concrete groups / stages (delegated grants). Empty = no extra narrowing.
  final List<String> groupIds;
  final List<String> stageIds;

  /// Who/when/until for each action (absent for grants made before delegation existed).
  final Map<String, GrantMeta> meta;

  /// Narrowest reach the grant allows. `null` = keep the role's own scope.
  /// Only `family`, `church` and `all` are meaningful here.
  final Scope? scope;

  /// With `Scope.family`: extra families besides the user's own.
  final List<String> familyIds;

  bool get isEmpty => actions.isEmpty && scope == null;

  /// The effect of [action]; an entry whose expiry has passed at [now] counts as absent.
  GrantEffect? effectOf(String action, {DateTime? now}) {
    final e = actions[action];
    if (e == null) return null;
    if (now != null && (meta[action]?.expiredAt(now) ?? false)) return null;
    return e;
  }

  ModuleGrant withAction(String action, GrantEffect? e, {GrantMeta? info}) {
    final m = {...actions};
    final mm = {...meta};
    if (e == null) {
      m.remove(action);
      mm.remove(action);
    } else {
      m[action] = e;
      if (info != null) mm[action] = info;
    }
    return ModuleGrant(actions: m, scope: scope, familyIds: familyIds, groupIds: groupIds, stageIds: stageIds, meta: mm);
  }

  ModuleGrant withScope(Scope? s, List<String> families, {List<String>? groups, List<String>? stages}) =>
      ModuleGrant(actions: actions, scope: s, familyIds: s == Scope.family ? families : const [], groupIds: groups ?? groupIds, stageIds: stages ?? stageIds, meta: meta);

  Map<String, Object?> toJson() => {
    'actions': {for (final e in actions.entries) e.key: e.value.name},
    if (scope != null) 'scope': scope!.name,
    if (familyIds.isNotEmpty) 'familyIds': familyIds,
    if (groupIds.isNotEmpty) 'groupIds': groupIds,
    if (stageIds.isNotEmpty) 'stageIds': stageIds,
    if (meta.isNotEmpty) 'meta': {for (final e in meta.entries) e.key: e.value.toJson()},
  };

  static ModuleGrant fromJson(Object? j) {
    if (j is! Map) return const ModuleGrant();
    final acts = <String, GrantEffect>{};
    final raw = j['actions'];
    if (raw is Map) {
      raw.forEach((k, v) {
        final e = GrantEffect.values.where((x) => x.name == '$v');
        if (e.isNotEmpty) acts['$k'] = e.first;
      });
    }
    final sc = Scope.values.where((x) => x.name == '${j['scope']}');
    final scope = sc.isEmpty || sc.first == Scope.none ? null : sc.first;
    final meta = <String, GrantMeta>{};
    final rm = j['meta'];
    if (rm is Map) {
      rm.forEach((k, v) {
        final m = GrantMeta.fromJson(v);
        if (m != null) meta['$k'] = m;
      });
    }
    return ModuleGrant(
      actions: acts,
      scope: scope,
      familyIds: [for (final f in (j['familyIds'] as List? ?? const [])) '$f'],
      groupIds: [for (final f in (j['groupIds'] as List? ?? const [])) '$f'],
      stageIds: [for (final f in (j['stageIds'] as List? ?? const [])) '$f'],
      meta: meta,
    );
  }
}

class AuditEntry {
  const AuditEntry({
    required this.at,
    required this.actorId,
    required this.target,
    required this.module,
    required this.summary,
    this.action = '',
    this.permissionKey = '',
    this.previous = '',
    this.next = '',
    this.familyId = '',
    this.scope = '',
    this.reason = '',
  });

  /// grant / revoke / restore / template / delegate / expire / override / policy.
  final String action;
  final String permissionKey;
  final String previous;
  final String next;
  final String familyId;
  final String scope;
  final String reason;
  final DateTime at;
  final String actorId;

  /// `role:secretary` or `user:S-001`.
  final String target;
  final String module;
  final String summary;

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'actorId': actorId,
    'target': target,
    'module': module,
    'summary': summary,
    if (action.isNotEmpty) 'action': action,
    if (permissionKey.isNotEmpty) 'key': permissionKey,
    if (previous.isNotEmpty) 'prev': previous,
    if (next.isNotEmpty) 'next': next,
    if (familyId.isNotEmpty) 'fam': familyId,
    if (scope.isNotEmpty) 'scope': scope,
    if (reason.isNotEmpty) 'reason': reason,
  };

  static AuditEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = DateTime.tryParse('${j['at']}');
    if (at == null) return null;
    String o(String k) => '${j[k] ?? ''}';
    return AuditEntry(
      at: at,
      actorId: '${j['actorId']}',
      target: '${j['target']}',
      module: '${j['module']}',
      summary: '${j['summary']}',
      action: o('action'),
      permissionKey: o('key'),
      previous: o('prev'),
      next: o('next'),
      familyId: o('fam'),
      scope: o('scope'),
      reason: o('reason'),
    );
  }
}

/// One permission set a manager can apply to a user in one go.
class PermissionTemplate {
  const PermissionTemplate({
    required this.id,
    required this.name,
    required this.role,
    this.familyId = '',
    this.permissions = const {},
    this.description = '',
    required this.createdBy,
    required this.updatedAt,
  });

  final String id;
  final String name;

  /// The role this template is meant for (`UserRole.id`).
  final String role;

  /// Empty = global (Admin only); otherwise the family that owns it.
  final String familyId;

  /// `module.action` keys (see [PermissionKey]) → effect.
  final Map<String, GrantEffect> permissions;
  final String description;
  final String createdBy;
  final DateTime updatedAt;

  PermissionTemplate copyWith({String? name, String? description, Map<String, GrantEffect>? permissions, DateTime? updatedAt}) => PermissionTemplate(
    id: id,
    name: name ?? this.name,
    role: role,
    familyId: familyId,
    permissions: permissions ?? this.permissions,
    description: description ?? this.description,
    createdBy: createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'role': role,
    if (familyId.isNotEmpty) 'familyId': familyId,
    'permissions': {for (final e in permissions.entries) e.key: e.value.name},
    if (description.isNotEmpty) 'description': description,
    'createdBy': createdBy,
    'updatedAt': updatedAt.toIso8601String(),
  };

  static PermissionTemplate? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = DateTime.tryParse('${j['updatedAt']}');
    if (at == null || '${j['id']}'.isEmpty) return null;
    final p = <String, GrantEffect>{};
    final raw = j['permissions'];
    if (raw is Map) {
      raw.forEach((k, v) {
        final e = GrantEffect.values.where((x) => x.name == '$v');
        if (e.isNotEmpty) p['$k'] = e.first;
      });
    }
    return PermissionTemplate(
      id: '${j['id']}',
      name: '${j['name']}',
      role: '${j['role']}',
      familyId: '${j['familyId'] ?? ''}',
      permissions: p,
      description: '${j['description'] ?? ''}',
      createdBy: '${j['createdBy']}',
      updatedAt: at,
    );
  }
}

/// What the Admin allows ONE family to do with permissions (the delegation
/// boundaries). `null` lists mean "no extra restriction".
class FamilyPermissionPolicy {
  const FamilyPermissionPolicy({this.familyId = '', this.allowedModules, this.delegation = const {}, this.studentPermissionsEnabled = false, this.lockedDeny = const []});

  final String familyId;

  /// Module ids this family may use at all. `null` = every module.
  final List<String>? allowedModules;

  /// `managerRole>targetRole` → permission keys the manager role may hand out
  /// in this family. A missing pair means "everything the manager holds".
  final Map<String, List<String>> delegation;

  /// May secretaries/servants configure STUDENT permissions here?
  final bool studentPermissionsEnabled;

  /// Permission keys nobody below the Admin can grant in this family (mandatory restrictions).
  final List<String> lockedDeny;

  static String pair(String manager, String target) => '$manager>$target';

  FamilyPermissionPolicy copyWith({List<String>? allowedModules, bool clearModules = false, Map<String, List<String>>? delegation, bool? studentPermissionsEnabled, List<String>? lockedDeny}) =>
      FamilyPermissionPolicy(
        familyId: familyId,
        allowedModules: clearModules ? null : (allowedModules ?? this.allowedModules),
        delegation: delegation ?? this.delegation,
        studentPermissionsEnabled: studentPermissionsEnabled ?? this.studentPermissionsEnabled,
        lockedDeny: lockedDeny ?? this.lockedDeny,
      );

  Map<String, Object?> toJson() => {
    'familyId': familyId,
    if (allowedModules != null) 'allowedModules': allowedModules,
    'delegation': delegation,
    'studentPermissionsEnabled': studentPermissionsEnabled,
    if (lockedDeny.isNotEmpty) 'lockedDeny': lockedDeny,
  };

  static FamilyPermissionPolicy fromJson(Object? j) {
    if (j is! Map) return const FamilyPermissionPolicy();
    final d = <String, List<String>>{};
    final rd = j['delegation'];
    if (rd is Map) {
      rd.forEach((k, v) {
        if (v is List) d['$k'] = [for (final e in v) '$e'];
      });
    }
    return FamilyPermissionPolicy(
      familyId: '${j['familyId'] ?? ''}',
      allowedModules: j['allowedModules'] is List ? [for (final e in j['allowedModules'] as List) '$e'] : null,
      delegation: d,
      studentPermissionsEnabled: j['studentPermissionsEnabled'] == true,
      lockedDeny: [for (final e in (j['lockedDeny'] as List? ?? const [])) '$e'],
    );
  }
}

/// Everything the admin configured: role-level and user-level grants.
class PermissionGrants {
  const PermissionGrants({this.roles = const {}, this.users = const {}, this.audit = const [], this.policies = const {}, this.templates = const [], this.templatesSeeded = false});

  /// The default templates were put into [templates] once (so deleting them sticks).
  final bool templatesSeeded;

  PermissionGrants _copy({Map<String, Map<String, ModuleGrant>>? roles, Map<String, Map<String, ModuleGrant>>? users, List<AuditEntry>? audit, Map<String, FamilyPermissionPolicy>? policies, List<PermissionTemplate>? templates, bool? templatesSeeded}) =>
      PermissionGrants(roles: roles ?? this.roles, users: users ?? this.users, audit: audit ?? this.audit, policies: policies ?? this.policies, templates: templates ?? this.templates, templatesSeeded: templatesSeeded ?? this.templatesSeeded);

  PermissionGrants withSeededTemplates(List<PermissionTemplate> t) => _copy(templates: t, templatesSeeded: true);

  /// `familyId` → what that family may delegate and use.
  final Map<String, FamilyPermissionPolicy> policies;
  final List<PermissionTemplate> templates;

  FamilyPermissionPolicy? policyOf(String? familyId) => familyId == null ? null : policies[familyId];

  PermissionGrants withPolicy(String familyId, FamilyPermissionPolicy p) =>
      _copy(policies: {...policies, familyId: p});

  PermissionGrants withTemplate(PermissionTemplate t) => _copy(templates: [for (final x in templates) if (x.id != t.id) x, t]);

  PermissionGrants withoutTemplate(String id) => _copy(templates: [for (final x in templates) if (x.id != id) x]);

  /// `roleKey` -> `moduleId` -> grant. Role keys are `UserRole.id` or `custom:<id>`.
  final Map<String, Map<String, ModuleGrant>> roles;

  /// `userId` -> `moduleId` -> grant.
  final Map<String, Map<String, ModuleGrant>> users;
  final List<AuditEntry> audit;

  static const empty = PermissionGrants();

  ModuleGrant? roleGrant(String roleKey, String module) => roles[roleKey]?[module];
  ModuleGrant? userGrant(String userId, String module) => users[userId]?[module];

  PermissionGrants withRole(String roleKey, String module, ModuleGrant? g) {
    final all = {for (final e in roles.entries) e.key: {...e.value}};
    final m = all.putIfAbsent(roleKey, () => {});
    if (g == null || g.isEmpty) {
      m.remove(module);
    } else {
      m[module] = g;
    }
    if (m.isEmpty) all.remove(roleKey);
    return _copy(roles: all);
  }

  PermissionGrants withUser(String userId, String module, ModuleGrant? g) {
    final all = {for (final e in users.entries) e.key: {...e.value}};
    final m = all.putIfAbsent(userId, () => {});
    if (g == null || g.isEmpty) {
      m.remove(module);
    } else {
      m[module] = g;
    }
    if (m.isEmpty) all.remove(userId);
    return _copy(users: all);
  }

  PermissionGrants withAudit(AuditEntry e) =>
      _copy(audit: [e, ...audit].take(500).toList());

  Map<String, Object?> toJson() => {
    'version': 1,
    'roles': {for (final r in roles.entries) r.key: {for (final m in r.value.entries) m.key: m.value.toJson()}},
    'users': {for (final u in users.entries) u.key: {for (final m in u.value.entries) m.key: m.value.toJson()}},
    'audit': [for (final a in audit) a.toJson()],
    if (policies.isNotEmpty) 'policies': {for (final e in policies.entries) e.key: e.value.toJson()},
    if (templates.isNotEmpty) 'templates': [for (final t in templates) t.toJson()],
    if (templatesSeeded) 'templatesSeeded': true,
  };

  static Map<String, Map<String, ModuleGrant>> _table(Object? raw) {
    final out = <String, Map<String, ModuleGrant>>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is! Map) return;
        final m = <String, ModuleGrant>{};
        v.forEach((mk, mv) => m['$mk'] = ModuleGrant.fromJson(mv));
        out['$k'] = m;
      });
    }
    return out;
  }

  static PermissionGrants fromJson(Object? j) {
    if (j is! Map) return empty;
    return PermissionGrants(
      roles: _table(j['roles']),
      users: _table(j['users']),
      audit: [for (final a in (j['audit'] as List? ?? const [])) ?AuditEntry.fromJson(a)],
      policies: {
        if (j['policies'] is Map) for (final e in (j['policies'] as Map).entries) '${e.key}': FamilyPermissionPolicy.fromJson(e.value),
      },
      templates: [for (final t in (j['templates'] as List? ?? const [])) ?PermissionTemplate.fromJson(t)],
      templatesSeeded: j['templatesSeeded'] == true,
    );
  }
}
