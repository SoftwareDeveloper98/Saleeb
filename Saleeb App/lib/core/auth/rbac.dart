import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Every guarded capability of the platform.
enum Permission {
  // attendance
  takeAttendance,
  editAttendance,
  viewAttendanceReports,
  // people & structure
  viewStudents,
  manageStudents,
  manageFamilies,
  manageFamilyMembers,
  manageClasses,
  manageStaff,
  // content
  createPost,
  moderateContent,
  announce,
  manageEvents,
  manageShop,
  awardPoints,
  manageCompetitions,
  uploadReel,
  // chat
  chatWithStudents,
  createGroupChat,
  // tooling
  viewAdminTools,
  manageSeasons,
  // web dashboard
  accessDashboard,
  viewAnalytics,
  manageWheel,
  manageUsers,
  manageRoles,
  manageNotifications,
  manageAppSettings,
  manageHomePage,
  manageOnboarding,
  manageInternalOnboarding,
  manageHotCampaigns,

  /// The organisational hierarchy: stages, groups and who serves where.
  manageOrg,
  manageAccounts,
  manageResets,

  /// View and delegate permissions to the people below you (never above your own).
  managePermissions,

  /// Upload / link / pick images and use the media library.
  manageMedia,
}

/// How far a permission reaches. Ordered from narrowest to widest.
enum Scope { none, self, classes, family, church, all }

/// A role created by the admin at run time. It is built on one of the
/// built-in staff roles ([baseRole]: used for routing and as the account's
/// `UserRole`) but carries its own permission/scope table.
class CustomRole {
  const CustomRole({required this.id, required this.nameAr, required this.nameEn, required this.baseRole, required this.scopes});

  final String id;
  final String nameAr;
  final String nameEn;
  final UserRole baseRole;
  final Map<Permission, Scope> scopes;

  CustomRole copyWith({String? nameAr, String? nameEn, UserRole? baseRole, Map<Permission, Scope>? scopes}) => CustomRole(
    id: id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    baseRole: baseRole ?? this.baseRole,
    scopes: scopes ?? this.scopes,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'baseRole': baseRole.id,
    'scopes': {for (final e in scopes.entries) e.key.name: e.value.name},
  };

  static CustomRole? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final base = UserRole.fromId(j['baseRole'] as String?);
    final scopes = <Permission, Scope>{};
    final raw = j['scopes'];
    if (raw is Map) {
      raw.forEach((p, sc) {
        final perm = Permission.values.where((e) => e.name == '$p');
        final scope = Scope.values.where((e) => e.name == '$sc');
        if (perm.isNotEmpty && scope.isNotEmpty) scopes[perm.first] = scope.first;
      });
    }
    return CustomRole(
      id: id,
      nameAr: (j['nameAr'] as String?) ?? id,
      nameEn: (j['nameEn'] as String?) ?? id,
      baseRole: base.isStudent || base == UserRole.admin ? UserRole.servant : base,
      scopes: scopes,
    );
  }
}

/// Centralized role + scope authorization.
///
/// Used by the repositories (so the rule holds even if a button is shown by
/// mistake) and by the route guard. NOTE: with the mock layer this runs on the
/// device and is NOT real security; the future .NET API must re-enforce every
/// rule server-side.
abstract final class Rbac {
  static final Map<UserRole, Map<Permission, Scope>> _matrix = {
    // Students do NOT publish by default. A manager switches it on per student
    // or per family (`StudentPublishGrant`, see community/domain/interaction_core.dart).
    UserRole.student: {},
    UserRole.servant: {
      Permission.uploadReel: Scope.self,
      Permission.takeAttendance: Scope.classes,
      Permission.editAttendance: Scope.classes,
      Permission.viewAttendanceReports: Scope.classes,
      Permission.viewStudents: Scope.classes,
      Permission.createPost: Scope.self,
      Permission.moderateContent: Scope.classes,
      Permission.awardPoints: Scope.classes,
      Permission.chatWithStudents: Scope.classes,
      Permission.createGroupChat: Scope.classes,
      Permission.manageMedia: Scope.classes,
      Permission.manageWheel: Scope.family,
      Permission.manageShop: Scope.family,
      Permission.manageCompetitions: Scope.classes,
      Permission.accessDashboard: Scope.classes,
      Permission.viewAnalytics: Scope.classes,
      Permission.manageAccounts: Scope.classes,
      Permission.manageResets: Scope.classes,
    },
    UserRole.assistantSecretary: {
      Permission.uploadReel: Scope.self,
      Permission.takeAttendance: Scope.classes,
      Permission.editAttendance: Scope.classes,
      Permission.viewAttendanceReports: Scope.classes,
      Permission.viewStudents: Scope.classes,
      Permission.manageStudents: Scope.classes,
      Permission.createPost: Scope.self,
      Permission.moderateContent: Scope.classes,
      Permission.announce: Scope.classes,
      Permission.awardPoints: Scope.classes,
      Permission.chatWithStudents: Scope.classes,
      Permission.createGroupChat: Scope.classes,
      Permission.viewAdminTools: Scope.classes,
      Permission.manageOrg: Scope.classes,
      Permission.manageAccounts: Scope.classes,
      Permission.manageResets: Scope.classes,
      Permission.managePermissions: Scope.classes,
      Permission.manageMedia: Scope.classes,
      Permission.manageWheel: Scope.family,
      Permission.manageShop: Scope.family,
      Permission.manageCompetitions: Scope.classes,
      Permission.accessDashboard: Scope.classes,
      Permission.viewAnalytics: Scope.classes,
    },
    UserRole.secretary: {
      Permission.uploadReel: Scope.self,
      Permission.takeAttendance: Scope.family,
      Permission.editAttendance: Scope.family,
      Permission.viewAttendanceReports: Scope.family,
      Permission.viewStudents: Scope.family,
      Permission.manageStudents: Scope.family,
      Permission.manageFamilyMembers: Scope.family,
      Permission.manageHomePage: Scope.church,
      Permission.manageOnboarding: Scope.church,
      Permission.manageInternalOnboarding: Scope.church,
      Permission.manageClasses: Scope.family,
      Permission.createPost: Scope.self,
      Permission.moderateContent: Scope.family,
      Permission.announce: Scope.family,
      Permission.manageEvents: Scope.family,
      Permission.manageShop: Scope.family,
      Permission.awardPoints: Scope.family,
      Permission.manageCompetitions: Scope.family,
      Permission.chatWithStudents: Scope.family,
      Permission.createGroupChat: Scope.family,
      Permission.viewAdminTools: Scope.family,
      Permission.manageOrg: Scope.family,
      Permission.manageAccounts: Scope.family,
      Permission.manageResets: Scope.family,
      Permission.managePermissions: Scope.family,
      Permission.manageMedia: Scope.family,
      Permission.manageWheel: Scope.family,
      Permission.accessDashboard: Scope.family,
      Permission.viewAnalytics: Scope.family,
    },
    UserRole.admin: {
      for (final p in Permission.values) p: Scope.all,
    },
  };

  /// Admin-edited changes to the matrix (role -> permission -> scope). The
  /// admin role itself can never be reduced, so nobody can lock themselves
  /// out. Persisted by [saveOverrides] and restored at start-up.
  static Map<UserRole, Map<Permission, Scope>> _overrides = {};

  static const _overridesKey = 'rbac_overrides_v1';

  static Map<UserRole, Map<Permission, Scope>> get overrides => _overrides;

  /// The shipped matrix (ignoring overrides), for the editor's "reset".
  static Scope defaultScopeOf(UserRole role, Permission permission) =>
      _matrix[role]?[permission] ?? Scope.none;

  static Scope scopeOf(UserRole role, Permission permission) {
    if (role != UserRole.admin && role != UserRole.student) {
      final o = _overrides[role]?[permission];
      if (o != null) return o;
    }
    return _matrix[role]?[permission] ?? Scope.none;
  }

  /// Restores overrides from storage JSON (`{role: {permission: scope}}`).
  static void restoreOverrides(Object? json) {
    final out = <UserRole, Map<Permission, Scope>>{};
    if (json is Map) {
      json.forEach((r, v) {
        final role = UserRole.fromId('$r');
        if (v is! Map || role == UserRole.admin || role == UserRole.student) return;
        final m = <Permission, Scope>{};
        v.forEach((p, sc) {
          final perm = Permission.values.where((e) => e.name == '$p');
          final scope = Scope.values.where((e) => e.name == '$sc');
          if (perm.isNotEmpty && scope.isNotEmpty) m[perm.first] = scope.first;
        });
        out[role] = m;
      });
    }
    _overrides = out;
  }

  static Map<String, Object?> overridesToJson() => {
    for (final e in _overrides.entries) e.key.id: {for (final p in e.value.entries) p.key.name: p.value.name},
  };

  /// Sets (or with `null`, clears) one override.
  static void setOverride(UserRole role, Permission permission, Scope? scope) {
    if (role == UserRole.admin || role == UserRole.student) return;
    final m = {...?_overrides[role]};
    if (scope == null || scope == defaultScopeOf(role, permission)) {
      m.remove(permission);
    } else {
      m[permission] = scope;
    }
    _overrides = {..._overrides, role: m};
  }

  static void clearOverrides() => _overrides = {};

  // ---- custom roles (admin-created) ------------------------------------

  static Map<String, CustomRole> _custom = {};

  /// userId -> custom role id.
  static Map<String, String> _assignments = {};

  static const _customKey = 'rbac_custom_v1';

  static String get customStorageKey => _customKey;

  static List<CustomRole> get customRoles => _custom.values.toList();

  static CustomRole? customRole(String id) => _custom[id];

  /// The custom role [userId] holds, if any (never for admin or students).
  static CustomRole? customRoleOf(String userId) {
    final id = _assignments[userId];
    return id == null ? null : _custom[id];
  }

  static int usersOfCustomRole(String roleId) => _assignments.values.where((e) => e == roleId).length;

  static void saveCustomRole(CustomRole role) => _custom = {..._custom, role.id: role};

  /// Returns `false` when users still hold the role.
  static bool deleteCustomRole(String roleId) {
    if (usersOfCustomRole(roleId) > 0) return false;
    _custom = {..._custom}..remove(roleId);
    return true;
  }

  /// Gives [userId] a custom role (`null` = back to the built-in role).
  static void assignCustomRole(String userId, String? roleId) {
    final m = {..._assignments};
    if (roleId == null || !_custom.containsKey(roleId)) {
      m.remove(userId);
    } else {
      m[userId] = roleId;
    }
    _assignments = m;
  }

  static Map<String, Object?> customToJson() => {
    'roles': [for (final r in _custom.values) r.toJson()],
    'assignments': {..._assignments},
  };

  static void restoreCustom(Object? json) {
    final roles = <String, CustomRole>{};
    final assign = <String, String>{};
    if (json is Map) {
      for (final r in (json['roles'] as List? ?? const [])) {
        final c = CustomRole.fromJson(r);
        if (c != null) roles[c.id] = c;
      }
      (json['assignments'] as Map? ?? const {}).forEach((u, r) {
        if (roles.containsKey('$r')) assign['$u'] = '$r';
      });
    }
    _custom = roles;
    _assignments = assign;
  }

  static void clearCustom() {
    _custom = {};
    _assignments = {};
  }

  /// The effective scope of [user] for [permission]: custom role first (never
  /// for admin or students), then the built-in role with its overrides.
  static Scope scopeFor(AppUser user, Permission permission) {
    final granted = grantResolver?.call(user, permission);
    if (granted != null) return granted;
    return baseScopeFor(user, permission);
  }

  /// Built-in role + overrides + custom role, *without* the admin's granular
  /// grants. The grant layer ([grantResolver]) builds on this.
  static Scope baseScopeFor(AppUser user, Permission permission) {
    if (user.role != UserRole.admin && user.role != UserRole.student) {
      final c = customRoleOf(user.id);
      if (c != null) return c.scopes[permission] ?? Scope.none;
    }
    return scopeOf(user.role, permission);
  }

  /// Set by `AuthorizationService`. Returns the scope the admin's grants
  /// decide for [permission], or `null` to inherit the base scope.
  static Scope? Function(AppUser user, Permission permission)? grantResolver;

  /// Set by `AuthorizationService`. Extra families a family-scoped grant
  /// reaches besides the user's own.
  static List<String> Function(AppUser user, Permission permission)? extraFamilies;

  static String get overridesStorageKey => _overridesKey;

  /// Does [user] hold [permission] at all (ignoring the target)?
  static bool has(AppUser? user, Permission permission) =>
      user != null && scopeFor(user, permission) != Scope.none;

  /// Does [user] hold [permission] over a specific target?
  ///
  /// Pass whatever identifies the target; unknown parts are not checked, but
  /// a scope that needs an id that was not given denies by default.
  static bool can(
    AppUser? user,
    Permission permission, {
    String? classId,
    String? familyId,
    String? churchId,
    String? ownerId,
  }) {
    if (user == null) return false;
    switch (scopeFor(user, permission)) {
      case Scope.none:
        return false;
      case Scope.all:
        return true;
      case Scope.church:
        return churchId == null || churchId == user.churchId;
      case Scope.family:
        if (familyId != null) {
          return familyId == user.familyId || (extraFamilies?.call(user, permission).contains(familyId) ?? false);
        }
        return churchId == null || churchId == user.churchId;
      case Scope.classes:
        if (classId == null) return false;
        return user.classIds.contains(classId);
      case Scope.self:
        return ownerId != null && ownerId == user.id;
    }
  }

  /// Which URL prefixes need which permission (used by the route guard).
  static const Map<String, Permission> _guardedPrefixes = {
    '/staff/families': Permission.manageFamilyMembers,
    '/staff/org': Permission.manageOrg,
    '/staff/access': Permission.managePermissions,
    '/dash/access': Permission.managePermissions,
    '/staff/media': Permission.manageMedia,
    '/dash/media': Permission.manageMedia,
    '/staff/accounts': Permission.manageAccounts,
    '/dash/accounts': Permission.manageAccounts,
    '/staff/resets': Permission.manageResets,
    '/dash/resets': Permission.manageResets,
    '/dash/org': Permission.manageOrg,
    '/staff/classes': Permission.manageClasses,
    '/staff/events': Permission.manageEvents,
    '/staff/shop': Permission.manageShop,
    '/staff/community': Permission.moderateContent,
    '/staff/profile-layout': Permission.manageHomePage,
    '/dash/profile-layout': Permission.manageHomePage,
    '/dash/community': Permission.moderateContent,
    '/staff/seasons': Permission.manageSeasons,
    '/dash/wheel': Permission.manageWheel,
    '/dash/roles': Permission.manageRoles,
    '/dash/permissions': Permission.manageRoles,
    '/dash/tours': Permission.manageInternalOnboarding,
    '/dash/hot-campaigns': Permission.manageWheel,
    '/staff/hot-campaigns': Permission.manageWheel,
    '/dash/users': Permission.viewStudents,
    '/dash/app': Permission.manageAppSettings,
    '/dash/home': Permission.manageHomePage,
    '/dash/onboarding': Permission.manageOnboarding,
    '/dash/dialogs': Permission.manageAppSettings,
    '/dash/seasons': Permission.manageSeasons,
    '/dash/shop': Permission.manageShop,
    '/dash/competitions': Permission.manageCompetitions,
    '/staff/competitions': Permission.manageCompetitions,
    '/dash/events': Permission.manageEvents,
    '/dash/moderation': Permission.moderateContent,
    '/dash/families': Permission.manageFamilyMembers,
    '/dash/classes': Permission.manageClasses,
    '/dash/analytics': Permission.viewAnalytics,
    '/dash/attendance': Permission.viewAttendanceReports,
    '/dash/notifications': Permission.manageNotifications,
    '/dash': Permission.accessDashboard,
    '/staff/students': Permission.viewStudents,
    '/staff/moderation': Permission.moderateContent,
  };

  static bool canAccessPath(AppUser user, String location) {
    for (final entry in _guardedPrefixes.entries) {
      if (location.startsWith(entry.key)) return has(user, entry.value);
    }
    return true;
  }
}
