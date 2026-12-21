import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';

/// The single place that answers "may this person do X in *this family's*
/// Shop?". Order: admin (global) → must belong to the family (own, or one the
/// admin granted) → explicit deny → explicit allow → the role default.
/// Students never manage; they only shop in their own family.
class FamilyShopAccess {
  FamilyShopAccess(this._authz);

  final AuthorizationService _authz;

  Set<String> _granted(AppUser u) => _authz.grantFamilies(u, ShopPerm.module).toSet();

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
    if (_authz.effectOf(u, ShopPerm.module, ShopPerm.view) == GrantEffect.deny) return false;
    final e = _authz.effectOf(u, ShopPerm.module, action);
    if (e == GrantEffect.deny) return false;
    if (e == GrantEffect.allow) return true;
    return ShopPerm.defaultAllows(u.role.id, action);
  }

  bool canAny(AppUser? u, Iterable<String> actions, String familyId) => actions.any((a) => can(u, a, familyId));
}
