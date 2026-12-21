import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';

/// The single place that answers "may this person do X to *this family's*
/// Lucky Wheel?". A wheel permission never reaches another family: the
/// target's family must be the user's own (or one the admin explicitly
/// granted). The admin is global; a student never manages.
class FamilyWheelAccess {
  FamilyWheelAccess(this._authz);

  final AuthorizationService _authz;

  Set<String> _granted(AppUser u) => _authz.grantFamilies(u, WheelPerm.module).toSet();

  /// Families the user may open in the Lucky Wheel area.
  Set<String> familiesOf(AppUser u, Iterable<String> allFamilyIds) {
    if (u.role == UserRole.admin) return allFamilyIds.toSet();
    if (u.role == UserRole.student) return const {};
    return {if (u.familyId != null && u.familyId!.isNotEmpty) u.familyId!, ..._granted(u)};
  }

  bool inFamily(AppUser u, String familyId) {
    if (familyId.isEmpty) return u.role == UserRole.admin; // unassigned: admin only
    return u.role == UserRole.admin || (u.role != UserRole.student && (u.familyId == familyId || _granted(u).contains(familyId)));
  }

  bool can(AppUser? u, String action, String familyId) {
    if (u == null) return false;
    if (u.role == UserRole.admin) return true;
    if (u.role == UserRole.student || !inFamily(u, familyId)) return false;
    if (_authz.effectOf(u, WheelPerm.module, WheelPerm.view) == GrantEffect.deny) return false;
    final e = _authz.effectOf(u, WheelPerm.module, action);
    if (e == GrantEffect.deny) return false;
    if (e == GrantEffect.allow) return true;
    return WheelPerm.defaultAllows(u.role.id, action);
  }

  bool canAny(AppUser? u, Iterable<String> actions, String familyId) => actions.any((a) => can(u, a, familyId));
}
