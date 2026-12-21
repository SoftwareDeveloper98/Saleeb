import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Module ids of the two content features (they live in the permission catalog).
const homeModule = 'home_page';
const introModule = 'onboarding_internal';

/// Role defaults for family content. Explicit grants and denies of the admin
/// (`AuthorizationService`) override these. Add, edit, review and publish are
/// always separate actions: holding one never implies another.
abstract final class ContentPolicy {
  static const homeActions = {
    'view', 'add', 'edit', 'delete', 'manage_layout', 'reorder', 'toggle', 'manage_banners', 'publish_banners', 'manage_campaigns', 'manage_offers', 'schedule', 'preview', 'manage_verse', 'schedule_verse', 'publish_verse', 'submit', 'review', 'publish', 'view_analytics', 'view_audit', 'manage_approval', 'duplicate',
  };

  static const introActions = {
    'view', 'create', 'edit', 'delete', 'upload_assets', 'schedule', 'target_audience', 'manage_appearance', 'manage_seasonal_content', 'submit', 'review', 'publish', 'view_analytics', 'view_audit',
  };

  static const _secretaryHome = {'view', 'add', 'edit', 'delete', 'manage_layout', 'reorder', 'toggle', 'manage_banners', 'publish_banners', 'manage_campaigns', 'manage_offers', 'schedule', 'preview', 'manage_verse', 'schedule_verse', 'publish_verse', 'submit', 'review', 'publish', 'view_analytics', 'view_audit'};
  static const _assistantHome = {'view', 'add', 'edit', 'toggle', 'preview', 'manage_verse', 'submit', 'review'};
  static const _servantHome = {'view', 'add', 'preview', 'manage_verse', 'submit'};

  static const _secretaryIntro = {'view', 'create', 'edit', 'delete', 'upload_assets', 'schedule', 'target_audience', 'manage_appearance', 'manage_seasonal_content', 'submit', 'review', 'publish', 'view_analytics', 'view_audit'};
  static const _assistantIntro = {'view', 'create', 'edit', 'upload_assets', 'submit'};
  static const _servantIntro = {'view'};

  /// Whether [role] holds [action] of [module] with no explicit grant.
  static bool defaultAllows(UserRole role, String module, String action) {
    switch (role) {
      case UserRole.admin:
        return true;
      case UserRole.student:
        return false;
      case UserRole.secretary:
        return (module == homeModule ? _secretaryHome : module == introModule ? _secretaryIntro : const <String>{}).contains(action);
      case UserRole.assistantSecretary:
        return (module == homeModule ? _assistantHome : module == introModule ? _assistantIntro : const <String>{}).contains(action);
      case UserRole.servant:
        return (module == homeModule ? _servantHome : module == introModule ? _servantIntro : const <String>{}).contains(action);
    }
  }
}

/// The single place that answers "may this person do X to *this family's*
/// content?". A content-management permission never reaches another family:
/// the family of the target must be the user's own (or an extra family the
/// admin explicitly granted). The admin is global.
class FamilyContentAccess {
  FamilyContentAccess(this._authz);

  final AuthorizationService _authz;

  /// Families a user may touch: their own, plus any the admin granted them.
  Set<String> familiesOf(AppUser u, Iterable<String> allFamilyIds) {
    if (u.role == UserRole.admin) return allFamilyIds.toSet();
    if (u.role == UserRole.student) return const {};
    return {if (u.familyId != null) u.familyId!, ..._grantedFamilies(u)};
  }

  Set<String> _grantedFamilies(AppUser u) {
    final out = <String>{};
    for (final m in const [homeModule, introModule]) {
      out.addAll(_authz.grantFamilies(u, m));
    }
    return out;
  }

  bool inFamily(AppUser u, String familyId) => u.role == UserRole.admin || (u.role != UserRole.student && (u.familyId == familyId || _grantedFamilies(u).contains(familyId)));

  bool can(AppUser? u, String module, String action, String familyId) {
    if (u == null) return false;
    if (u.role == UserRole.admin) return true;
    if (u.role == UserRole.student || !inFamily(u, familyId)) return false;
    if (_authz.effectOf(u, module, 'view') == GrantEffect.deny) return false;
    final e = _authz.effectOf(u, module, action);
    if (e == GrantEffect.deny) return false;
    if (e == GrantEffect.allow) return true;
    return ContentPolicy.defaultAllows(u.role, module, action);
  }

  /// `true` when the person may do *any* of [actions].
  bool canAny(AppUser? u, String module, Iterable<String> actions, String familyId) => actions.any((a) => can(u, module, a, familyId));
}
