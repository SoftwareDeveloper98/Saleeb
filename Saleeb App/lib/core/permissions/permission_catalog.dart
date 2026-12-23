import 'package:saleeb_app/core/l10n/translations_ar.dart' show arStrings;
import 'package:saleeb_app/core/l10n/translations_en.dart' show enStrings;
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// How far one permission is evaluated. A grant is always checked together with
/// one of these (see `AccessEngine.hasPermission`).
enum AccessScopeType {
  global,
  family,
  stage,
  group,
  assignedStudents,
  own;

  /// Wider scopes have lower indexes.
  bool covers(AccessScopeType o) => index <= o.index;
}

/// Where a request is aimed. Always derived from stored org relations on the
/// server side: the UI only *proposes* an id, the engine re-resolves the family.
class AccessScope {
  const AccessScope.global() : type = AccessScopeType.global, id = '', familyId = '';
  const AccessScope.family(this.familyId) : type = AccessScopeType.family, id = familyId;
  const AccessScope.stage(this.id, {this.familyId = ''}) : type = AccessScopeType.stage;
  const AccessScope.group(this.id, {this.familyId = ''}) : type = AccessScopeType.group;
  const AccessScope.student(this.id, {this.familyId = ''}) : type = AccessScopeType.assignedStudents;
  const AccessScope.own(this.id) : type = AccessScopeType.own, familyId = '';

  final AccessScopeType type;
  final String id;
  final String familyId;

  @override
  String toString() => '${type.name}:$id';
}

/// The permission categories shown in the management UI, in display order.
abstract final class PermCategory {
  static const users = 'users';
  static const family = 'family';
  static const stages = 'stages';
  static const groups = 'groups';
  static const competitions = 'competitions';
  static const challenges = 'challenges';
  static const achievements = 'achievements';
  static const leaderboards = 'leaderboards';
  static const points = 'points';
  static const shop = 'shop';
  static const homePage = 'home_page';
  static const events = 'events';
  static const community = 'community';
  static const media = 'media';
  static const notifications = 'notifications';
  static const reports = 'reports';
  static const permissions = 'permissions';
  static const others = 'others';

  static const all = [users, family, stages, groups, competitions, challenges, achievements, leaderboards, points, shop, homePage, events, community, media, notifications, reports, permissions, others];

  static String labelKey(String c) => 'perm.cat.$c';
}

/// One permission with its metadata. The [key] is stable (`<module>.<action>`)
/// and is what the API, the grants JSON and the audit log carry.
class PermissionDefinition {
  const PermissionDefinition({
    required this.key,
    required this.moduleId,
    required this.action,
    required this.category,
    this.applicableRoles = _staff,
    this.scopes = _defaultScopes,
    this.delegatable = true,
    this.requiresApproval = false,
    this.sensitive = false,
    this.active = true,
    this.studentDefault = false,
    this.aliases = const [],
  });

  static const _staff = {UserRole.secretary, UserRole.assistantSecretary, UserRole.servant};
  static const _defaultScopes = {AccessScopeType.family, AccessScopeType.stage, AccessScopeType.group, AccessScopeType.assignedStudents};

  final String key;
  final String moduleId;
  final String action;
  final String category;

  /// Roles that can ever hold it (Admin holds everything and is not listed).
  final Set<UserRole> applicableRoles;
  final Set<AccessScopeType> scopes;

  /// May a manager pass it on? `false` = the Admin alone grants it.
  final bool delegatable;

  /// Only the Admin may grant it (a real approval workflow is backend work).
  final bool requiresApproval;

  /// The UI asks for an explicit confirmation before it is granted or removed.
  final bool sensitive;
  final bool active;

  /// Students hold it by default (own-account actions).
  final bool studentDefault;

  /// Spec-style names (`challenges.create`) that resolve to this key.
  final List<String> aliases;

  String get labelKey => ManagementModule.actionLabelKey(moduleId, action);
  String get nameEn => enStrings[labelKey] ?? action;
  String get nameAr => arStrings[labelKey] ?? action;
  String get descriptionKey => 'perm.d.$key';

  String get descriptionEn => enStrings[descriptionKey] ?? '${enStrings['perm.m.$moduleId'] ?? moduleId}: $nameEn';
  String get descriptionAr => arStrings[descriptionKey] ?? '${arStrings['perm.m.$moduleId'] ?? moduleId}: $nameAr';

  bool appliesTo(UserRole r) => r == UserRole.admin || applicableRoles.contains(r) || (r == UserRole.student && studentDefault);
}

/// The single list of every permission. Built from [ManagementCatalog] (so a
/// new module needs no second registration) plus the metadata overrides below.
abstract final class PermissionCatalog {
  static const view = 'view';

  /// Only the Admin hands these out; they are not delegatable.
  static const _adminOnly = {
    'gamification.cross_family_manage',
    'org.change_secretary',
    'accounts.create_secretary',
    'accounts.export_real_data',
    'families.delete',
    'shop.currency_manage_settings',
    'gamification.settings_manage',
    'media.manage_shared_assets',
  };

  /// Needs an explicit confirmation in the UI.
  static const _sensitive = {
    'accounts.edit_sensitive',
    'accounts.view_national_id',
    'accounts.export_sensitive',
    'accounts.bulk_copy',
    'accounts.bulk_status',
    'accounts.set_status',
    'password_resets.set_password',
    'password_resets.generate_temporary',
    'org.change_secretary',
    'families.delete',
    'gamification.points_adjust',
    'gamification.challenges_override',
    'gamification.cross_family_manage',
    'gamification.settings_manage',
    'gamification.competitions_manage_scope',
    'shop.currency_manage_settings',
    'shop.currency_distribute',
    'lucky_wheel.edit_probabilities',
    'permissions.manage',
    'permissions.delegate',
    'media.delete',
    'media.manage_shared_assets',
  };

  static const _approval = {
    'gamification.cross_family_manage',
    'org.change_secretary',
    'accounts.export_sensitive',
    'shop.currency_manage_settings',
    'permissions.delegate',
  };

  static const _aliases = <String, String>{
    'challenges.create': 'gamification.challenges_create',
    'challenges.edit': 'gamification.challenges_edit',
    'challenges.approve': 'gamification.challenges_approve',
    'competitions.create': 'gamification.competitions_create',
    'competitions.manage_scope': 'gamification.competitions_manage_scope',
    'achievements.manage': 'gamification.achievements_manage',
    'leaderboards.view_group': 'gamification.leaderboards_view_group',
    'leaderboards.view_family': 'gamification.leaderboards_view_family',
    'points.distribute': 'gamification.points_distribute',
    'users.create_student': 'accounts.create_student',
    'groups.assign_servant': 'org.assign_servants',
    'groups.assign_assistant_secretary': 'org.assign_assistants',
    'stages.manage': 'org.manage_stages',
    'groups.manage': 'org.manage_groups',
    'shop.distribute_currency': 'shop.currency_distribute',
    'home_page.manage': 'home_page.edit',
    'notifications.send': 'announcements.create',
  };

  static String categoryOf(String moduleId, String action) {
    switch (moduleId) {
      case 'accounts':
      case 'password_resets':
        return PermCategory.users;
      case 'families':
        return PermCategory.family;
      case 'org':
        if (action.contains('stage')) return PermCategory.stages;
        return PermCategory.groups;
      case 'gamification':
        if (action.startsWith('competitions_')) return PermCategory.competitions;
        if (action.startsWith('challenges_')) return PermCategory.challenges;
        if (action.startsWith('achievements_')) return PermCategory.achievements;
        if (action.startsWith('leaderboards_')) return PermCategory.leaderboards;
        if (action.startsWith('points_')) return PermCategory.points;
        if (action == 'analytics_view') return PermCategory.reports;
        return action == 'view' ? PermCategory.competitions : PermCategory.others;
      case 'shop':
        return PermCategory.shop;
      case 'home_page':
        return PermCategory.homePage;
      case 'events':
        return PermCategory.events;
      case 'reports':
        return PermCategory.community;
      case 'announcements':
        return PermCategory.notifications;
      case 'permissions':
        return PermCategory.permissions;
      default:
        return PermCategory.others;
    }
  }

  static List<PermissionDefinition>? _all;
  static Map<String, PermissionDefinition>? _byKey;

  static List<PermissionDefinition> get all => _all ??= _build();

  static Map<String, PermissionDefinition> get _index => _byKey ??= {for (final d in all) d.key: d};

  static PermissionDefinition? byKey(String key) => _index[_aliases[key] ?? key];

  static String normalize(String key) => _aliases[key] ?? key;

  static List<PermissionDefinition> ofModule(String moduleId) => [for (final d in all) if (d.moduleId == moduleId) d];

  static List<PermissionDefinition> ofCategory(String c) => [for (final d in all) if (d.category == c) d];

  static List<String> get categories => [for (final c in PermCategory.all) if (ofCategory(c).isNotEmpty) c];

  static String keyOf(String module, String action) => '$module.$action';

  static List<PermissionDefinition> _build() {
    final out = <PermissionDefinition>[];
    for (final m in ManagementCatalog.modules) {
      for (final a in m.actions) {
        final key = keyOf(m.id, a);
        final adminOnly = _adminOnly.contains(key);
        final isPerm = m.id == 'permissions';
        out.add(PermissionDefinition(
          key: key,
          moduleId: m.id,
          action: a,
          category: categoryOf(m.id, a),
          delegatable: !adminOnly,
          sensitive: _sensitive.contains(key),
          requiresApproval: _approval.contains(key),
          scopes: adminOnly ? const {AccessScopeType.global} : (isPerm ? const {AccessScopeType.family, AccessScopeType.stage, AccessScopeType.group, AccessScopeType.assignedStudents} : PermissionDefinition._defaultScopes),
          aliases: [for (final e in _aliases.entries) if (e.value == key) e.key],
        ));
      }
    }
    for (final a in studentActions) {
      out.add(PermissionDefinition(
        key: keyOf(selfModule, a),
        moduleId: selfModule,
        action: a,
        category: PermCategory.others,
        applicableRoles: a == 'edit_profile' ? const {} : const {UserRole.student},
        scopes: const {AccessScopeType.own},
        delegatable: a != 'edit_profile',
        studentDefault: a != 'edit_profile',
      ));
    }
    return List.unmodifiable(out);
  }

  /// Student-facing own-account permissions (held by default, can be taken away).
  static const selfModule = 'self';
  static const studentActions = ['edit_profile', 'view_challenges', 'join_challenges', 'submit_evidence', 'view_leaderboards', 'view_achievements'];

  /// Consistency check used by the tests: unique keys, existing modules,
  /// translated names in both languages, every alias resolves.
  static List<String> validate() {
    final problems = <String>[];
    final seen = <String>{};
    for (final d in all) {
      if (!seen.add(d.key)) problems.add('duplicate ${d.key}');
      if (d.moduleId != selfModule && ManagementCatalog.byId(d.moduleId) == null) problems.add('module ${d.moduleId}');
      if (!enStrings.containsKey(d.labelKey)) problems.add('en name ${d.key}');
      if (!arStrings.containsKey(d.labelKey)) problems.add('ar name ${d.key}');
      if (!PermCategory.all.contains(d.category)) problems.add('category ${d.key}');
    }
    for (final e in _aliases.entries) {
      if (!seen.contains(e.value)) problems.add('alias ${e.key} -> ${e.value}');
    }
    return problems;
  }
}
