import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';

/// "May this person do X in THIS family — and for THESE groups?"
///
/// Family rule (same as Shop): admin → global; others must belong to the
/// family (own, or one the admin granted); explicit deny → explicit allow →
/// role default. On top of it the *group scope*: servants and assistants act
/// only on their own groups, the secretary and admin on the whole family.
class GamiAccess {
  GamiAccess(this._authz, this._orgOf, [this._people]);

  final AuthorizationService _authz;
  final OrgTables Function() _orgOf;

  /// Looks a person up as `(familyId, role)`; absent in unit tests that do not need it.
  final (String, UserRole)? Function(String id)? _people;

  /// Resolved lazily: the tables exist only once the database has loaded.
  OrgTables get _org => _orgOf();

  Set<String> _granted(AppUser u) => _authz.grantFamilies(u, GamiPerm.module).toSet();

  Set<String> familiesOf(AppUser u, Iterable<String> allFamilyIds) {
    if (u.role == UserRole.admin) return allFamilyIds.toSet();
    if (u.role == UserRole.student) return const {};
    return {if (u.familyId != null && u.familyId!.isNotEmpty) u.familyId!, ..._granted(u)};
  }

  bool inFamily(AppUser u, String familyId) {
    if (familyId.isEmpty) return u.role == UserRole.admin;
    return u.role == UserRole.admin || (u.role != UserRole.student && (u.familyId == familyId || _granted(u).contains(familyId)));
  }

  bool can(AppUser? u, String action, String familyId) {
    if (u == null) return false;
    if (u.role == UserRole.admin) return true;
    if (u.role == UserRole.student || !inFamily(u, familyId)) return false;
    if (_authz.effectOf(u, GamiPerm.module, GamiPerm.view) == GrantEffect.deny) return false;
    final e = _authz.effectOf(u, GamiPerm.module, action);
    if (e == GrantEffect.deny) return false;
    if (e == GrantEffect.allow) return true;
    return GamiPerm.defaultAllows(u.role.id, action);
  }

  bool canAny(AppUser? u, Iterable<String> actions, String familyId) => actions.any((a) => can(u, a, familyId));

  /// Whole-family reach (admin, secretary, or anyone granted `manage_scope`).
  bool wholeFamily(AppUser u, String familyId) => u.role == UserRole.admin || u.role == UserRole.secretary || can(u, GamiPerm.compScope, familyId);

  /// The groups of [familyId] this person may act on. `null` = every group.
  Set<String>? groupScope(AppUser u, String familyId) {
    if (wholeFamily(u, familyId)) return null;
    final mine = <String>{
      ..._org.groupsOfServant(u.id),
      ..._org.groupsOfAssistant(u.id),
    };
    var out = {for (final g in mine) if (_org.groupById(g)?['familyId'] == familyId) g};
    // A delegated grant may be pinned to some groups / stages: it only narrows.
    final lim = _authz.limitsOf(u, GamiPerm.module);
    if (lim.groups.isNotEmpty) out = out.intersection(lim.groups.toSet());
    if (lim.stages.isNotEmpty) out = {for (final g in out) if (lim.stages.contains(_org.groupById(g)?['stageId'])) g};
    return out;
  }

  /// The stages a set of groups touches.
  Set<String> stagesOf(Iterable<String> groupIds) => {for (final g in groupIds) if (_org.groupById(g)?['stageId'] case final String s) s};

  /// Business rules for who a challenge may be aimed at. Returns the
  /// translation key of the first broken rule, or `null` when valid.
  ///
  /// * challenges are for students only, inside ONE family (never cross-family);
  /// * the creator must belong to that family and hold the scope they use;
  /// * secretary: any groups/stages of the own family (cross-stage allowed);
  /// * assistant: only the assigned groups, and inside ONE stage unless the
  ///   Admin explicitly granted `competitions_manage_scope`;
  /// * servant: only the groups they serve and only the students assigned to them.
  String? challengeError(AppUser u, String familyId, Iterable<String> groupIds, Iterable<String> studentIds) {
    if (u.role == UserRole.student) return 'gami.err.studentCreate';
    if (u.role != UserRole.admin && !inFamily(u, familyId)) return 'gami.err.family';
    final groups = groupIds.toList();
    for (final g in groups) {
      final row = _org.groupById(g);
      if (row == null) return 'gami.err.groups';
      if (row['familyId'] != familyId) return 'gami.err.crossFamily';
    }
    for (final sid in studentIds) {
      if (_people == null) break;
      final p = _org.assignmentOf(sid);
      final su = _studentFamily(sid);
      if (su == null) return 'gami.err.participants';
      if (su.$2 != UserRole.student) return 'gami.err.staffTarget';
      if (su.$1 != familyId) return 'gami.err.crossFamily';
      if (groups.isNotEmpty && (p == null || !groups.contains(p['groupId']))) return 'gami.err.participants';
    }
    if (u.role == UserRole.admin) return null;
    final whole = wholeFamily(u, familyId);
    final scope = groupScope(u, familyId);
    if (groups.isEmpty && !whole) return 'gami.err.scopeGroups';
    if (scope != null && groups.any((g) => !scope.contains(g))) return 'gami.err.scopeGroups';
    if (u.role == UserRole.assistantSecretary && !can(u, GamiPerm.compScope, familyId) && stagesOf(groups).length > 1) return 'gami.err.crossStage';
    if (u.role == UserRole.servant && !can(u, GamiPerm.compScope, familyId)) {
      final mine = _org.studentsOfServant(u.id).toSet();
      final picked = studentIds.toList();
      if (picked.isEmpty || picked.any((s) => !mine.contains(s))) return 'gami.err.servantStudents';
    }
    return null;
  }

  /// `(familyId, role)` of a person, from the directory the access was built with.
  (String, UserRole)? _studentFamily(String id) => _people?.call(id);

  /// Own students of a servant inside [groupIds] (what an empty student list means for a servant).
  List<String> ownStudents(String servantId, Iterable<String> groupIds) {
    final gs = groupIds.toSet();
    return [for (final s in _org.studentsOfServant(servantId)) if (gs.isEmpty || gs.contains(_org.assignmentOf(s)?['groupId'])) s];
  }

  bool canTargetGroups(AppUser u, String familyId, Iterable<String> groupIds) {
    final scope = groupScope(u, familyId);
    for (final g in groupIds) {
      if (_org.groupById(g)?['familyId'] != familyId) return false;
      if (scope != null && !scope.contains(g)) return false;
    }
    return true;
  }

  /// May this manager act on [studentId]'s record (review, award, view)?
  bool canActOnStudent(AppUser u, String familyId, String studentId) {
    if (!inFamily(u, familyId)) return false;
    final scope = groupScope(u, familyId);
    if (scope == null) return true;
    final g = _org.assignmentOf(studentId)?['groupId'] as String?;
    return g != null && scope.contains(g);
  }
}
