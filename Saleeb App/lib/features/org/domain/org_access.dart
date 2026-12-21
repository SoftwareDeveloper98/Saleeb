import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// What part of the hierarchy a user can see and manage.
///
/// Computed from the relation tables, never from the role label alone:
///
/// | Effective scope | Reach |
/// |---|---|
/// | `all` / `church` | every family |
/// | `family` | the user's family (+ extra families granted to them) |
/// | `classes` | assistant: groups they assist · servant: groups they serve and *only their own students* |
/// | `self` / `none` | nothing |
///
/// The scope comes from `Rbac.scopeFor` so the admin's overrides, custom roles
/// and granular grants all apply. Two scopes are asked: one for *reading*
/// (`viewStudents`) and one for *managing* (`manageOrg`).
class OrgAccess {
  OrgAccess._(this.user, this.t, this.readScope, this.manageScope, this._extraFamilies, this._allFamilyIds);

  factory OrgAccess.of(
    AppUser user,
    OrgTables t, {
    required Iterable<String> allFamilyIds,
    List<String> Function(AppUser user, Permission p)? extraFamilies,
    Scope? readScope,
    Scope? manageScope,
  }) => OrgAccess._(
    user,
    t,
    readScope ?? (user.role == UserRole.admin ? Scope.all : Rbac.scopeFor(user, Permission.viewStudents)),
    manageScope ?? (user.role == UserRole.admin ? Scope.all : Rbac.scopeFor(user, Permission.manageOrg)),
    extraFamilies,
    allFamilyIds.toSet(),
  );

  final AppUser user;
  final OrgTables t;
  final Scope readScope;
  final Scope manageScope;
  final List<String> Function(AppUser, Permission)? _extraFamilies;
  final Set<String> _allFamilyIds;

  bool get isAdmin => user.role == UserRole.admin;

  Set<String> _families(Scope scope, Permission p) {
    switch (scope) {
      case Scope.all:
      case Scope.church:
        return _allFamilyIds;
      case Scope.family:
        return {if (user.familyId != null) user.familyId!, ...?_extraFamilies?.call(user, p)};
      case Scope.classes:
        return {if (user.familyId != null) user.familyId!};
      case Scope.self:
      case Scope.none:
        return const {};
    }
  }

  /// Families that appear in the user's tree.
  Set<String> get familyIds => _families(readScope, Permission.viewStudents).union(_families(manageScope, Permission.manageOrg));

  bool _wholeFamily(Scope scope) => scope == Scope.all || scope == Scope.church || scope == Scope.family;

  Set<String> _groupsFor(Scope scope, Permission p) {
    if (scope == Scope.none || scope == Scope.self) return const {};
    if (_wholeFamily(scope)) {
      final fams = _families(scope, p);
      return {for (final g in t.groups) if (fams.contains(g['familyId'])) g['id'] as String};
    }
    // classes: the groups the person is placed in (assistants assist, servants serve).
    return {...t.groupsOfAssistant(user.id), ...t.groupsOfServant(user.id)};
  }

  /// Active groups the user can see (inactive ones are managed, not browsed).
  Set<String> get groupIds => _groupsFor(readScope, Permission.viewStudents).union(_groupsFor(manageScope, Permission.manageOrg));

  /// Groups the user may change (assign people, rename...).
  Set<String> get manageableGroupIds => _groupsFor(manageScope, Permission.manageOrg);

  bool canManageGroup(String groupId) => manageableGroupIds.contains(groupId);

  bool canManageFamily(String familyId) => _wholeFamily(manageScope) && _families(manageScope, Permission.manageOrg).contains(familyId);

  /// May the user create stages / groups in [familyId]?
  bool canStructure(String familyId) => canManageFamily(familyId);

  /// Students the user can see.
  ///
  /// Whole-family scopes see every student of the family (placed or not). An
  /// assistant sees the students of their groups. A servant sees only the
  /// students assigned to them (never the rest of the group) unless the admin
  /// widened their scope.
  Set<String> studentIds(Iterable<Map<String, dynamic>> studentProfiles) {
    final out = <String>{};
    void addScoped(Scope scope, Permission p) {
      if (_wholeFamily(scope)) {
        final fams = _families(scope, p);
        for (final s in studentProfiles) {
          if (fams.contains(s['familyId'])) out.add(s['id'] as String);
        }
        return;
      }
      if (scope != Scope.classes) return;
      if (user.role == UserRole.servant) {
        for (final g in t.groupsOfServant(user.id)) {
          out.addAll(t.studentsOfServant(user.id, groupId: g));
        }
      } else {
        for (final g in t.groupsOfAssistant(user.id)) {
          out.addAll(t.studentsOfGroup(g));
        }
      }
    }

    addScoped(readScope, Permission.viewStudents);
    return out;
  }

  bool canSeeStudent(String studentId, Iterable<Map<String, dynamic>> studentProfiles) => studentIds(studentProfiles).contains(studentId);
}

/// Does [user] reach one student under permission [p]? This is the single
/// student-level rule every feature uses (lists, details, points, reports):
///
/// * `all`/`church`: every student; `family`: students of the user's family (or extra families).
/// * `classes`: a **servant** reaches only the students assigned to them; an
///   assistant (or any other staff on `classes`) reaches the students of the groups they are in.
/// * `self`/`none`: nobody.
bool studentInScope(AppUser? user, OrgTables t, Permission p, Map<String, dynamic> student) {
  if (user == null) return false;
  final scope = Rbac.scopeFor(user, p);
  final id = student['id'] as String;
  switch (scope) {
    case Scope.all:
    case Scope.church:
      return true;
    case Scope.family:
      final f = student['familyId'];
      return f != null && (f == user.familyId || (Rbac.extraFamilies?.call(user, p).contains(f) ?? false));
    case Scope.classes:
      final a = t.assignmentOf(id);
      final group = (a?['groupId'] ?? student['classId']) as String?;
      if (group == null) return false;
      if (user.role == UserRole.servant) return a != null && a['servantId'] == user.id;
      return user.classIds.contains(group) || t.groupsOfAssistant(user.id).contains(group);
    case Scope.self:
    case Scope.none:
      return false;
  }
}

/// Which `org.*` actions each role holds *by default*; the admin's granular
/// grants and denies (`AuthorizationService`) override this.
abstract final class OrgPolicy {
  /// Does [user] hold `org.<action>`? Explicit grants/denies of the admin win;
  /// otherwise the role default applies. (Structure checks are separate: see [OrgAccess].)
  static bool holds(AuthorizationService authz, AppUser user, String action) {
    if (user.role == UserRole.admin) return true;
    if (user.role == UserRole.student) return false;
    final e = authz.effectOf(user, 'org', action);
    if (e == GrantEffect.deny) return false;
    if (e == null && !defaultAllows(user.role, action)) return false;
    return authz.can(user, 'org', action);
  }

  static const secretaryActions = {'view', 'manage_stages', 'manage_groups', 'assign_assistants', 'assign_servants', 'assign_students', 'view_audit'};
  static const assistantActions = {'view', 'assign_servants', 'assign_students'};

  static bool defaultAllows(UserRole role, String action) => switch (role) {
    UserRole.admin => true,
    UserRole.secretary => secretaryActions.contains(action),
    UserRole.assistantSecretary => assistantActions.contains(action),
    UserRole.servant || UserRole.student => false,
  };
}
