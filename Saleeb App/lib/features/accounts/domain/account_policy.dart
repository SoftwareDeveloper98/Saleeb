import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Who may create which account. This matrix is the hierarchy itself and is
/// **not** overridable by grants: a grant can only narrow it.
///
/// Admin → Secretary, Assistant Secretary, Servant, Student
/// Secretary → Assistant Secretary, Servant, Student
/// Assistant Secretary → Servant (Students only with an explicit Admin grant of
///   `accounts.create_student`)
/// Servant → Student
/// Student → nothing
abstract final class AccountPolicy {
  static const creatable = <UserRole, List<UserRole>>{
    UserRole.admin: [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student],
    UserRole.secretary: [UserRole.assistantSecretary, UserRole.servant, UserRole.student],
    UserRole.assistantSecretary: [UserRole.servant],
    UserRole.servant: [UserRole.student],
    UserRole.student: [],
  };

  static List<UserRole> creatableBy(UserRole actor) => creatable[actor] ?? const [];

  static bool canCreate(UserRole actor, UserRole target) => creatableBy(actor).contains(target);

  /// Rank used for "only manage accounts below you".
  static int rank(UserRole r) => switch (r) {
    UserRole.student => 0,
    UserRole.servant => 1,
    UserRole.assistantSecretary => 2,
    UserRole.secretary => 3,
    UserRole.admin => 4,
  };

  static String createAction(UserRole target) => switch (target) {
    UserRole.secretary => 'create_secretary',
    UserRole.assistantSecretary => 'create_assistant',
    UserRole.servant => 'create_servant',
    UserRole.student => 'create_student',
    UserRole.admin => 'create_admin', // never granted: nobody can create an admin
  };

  /// Account-level actions (credentials, status, assignments) and the personal
  /// data actions share the `accounts` module but are separate permissions.
  static const secretaryActions = {'view', 'create_assistant', 'create_servant', 'create_student', 'edit', 'edit_profile', 'set_status', 'view_history', 'copy', 'bulk_copy', 'bulk_status', 'bulk_assign'};
  static const assistantActions = {'view', 'create_servant', 'edit', 'edit_profile', 'set_status', 'copy', 'bulk_copy', 'bulk_status', 'bulk_assign'};
  static const servantActions = {'view', 'create_student', 'edit', 'edit_profile', 'copy', 'bulk_copy'};

  /// Never granted by default to anyone but the Admin: national ID and notes
  /// (view / edit / include in a copy). A grant is explicit.
  static const sensitiveActions = {'view_national_id', 'edit_sensitive', 'export_sensitive'};

  static bool defaultAllows(UserRole role, String action) => switch (role) {
    UserRole.admin => true,
    UserRole.secretary => secretaryActions.contains(action),
    UserRole.assistantSecretary => assistantActions.contains(action),
    UserRole.servant => servantActions.contains(action),
    UserRole.student => false,
  };

  /// Role default + admin grants/denies (an explicit deny always wins).
  static bool holds(AuthorizationService authz, AppUser user, String action) {
    if (user.role == UserRole.admin) return true;
    if (user.role == UserRole.student) return false;
    final e = authz.effectOf(user, 'accounts', action);
    if (e == GrantEffect.deny) return false;
    if (e == null && !defaultAllows(user.role, action)) return false;
    return authz.can(user, 'accounts', action);
  }

  /// Roles [actor] may offer in a create form: the matrix, plus Students for an
  /// Assistant Secretary the Admin explicitly allowed, and only where the
  /// permission is held.
  static List<UserRole> creatableWith(AuthorizationService authz, AppUser actor) => [
    for (final r in UserRole.values)
      if (mayCreate(authz, actor, r)) r,
  ];

  /// `true` when [actor] may create [target]: hierarchy **and** permission.
  static bool mayCreate(AuthorizationService authz, AppUser actor, UserRole target) {
    final inMatrix = canCreate(actor.role, target);
    final byGrant = actor.role == UserRole.assistantSecretary && target == UserRole.student && authz.effectOf(actor, 'accounts', 'create_student') == GrantEffect.allow;
    return (inMatrix || byGrant) && holds(authz, actor, createAction(target));
  }
}

/// Permission defaults of the password reset module.
abstract final class ResetPolicy {
  static const handlerActions = {'view', 'start_review', 'approve', 'reject', 'set_password', 'generate_temporary', 'add_note', 'view_history'};

  static bool defaultAllows(UserRole role, String action) => switch (role) {
    UserRole.admin => true,
    UserRole.secretary || UserRole.assistantSecretary || UserRole.servant => handlerActions.contains(action),
    UserRole.student => false,
  };

  static bool holds(AuthorizationService authz, AppUser user, String action) {
    if (user.role == UserRole.admin) return true;
    if (user.role == UserRole.student) return false;
    final e = authz.effectOf(user, 'password_resets', action);
    if (e == GrantEffect.deny) return false;
    if (e == null && !defaultAllows(user.role, action)) return false;
    return authz.can(user, 'password_resets', action);
  }
}
