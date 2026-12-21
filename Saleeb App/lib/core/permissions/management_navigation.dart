import 'package:flutter/material.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// One entry of the management navigation (dashboard sidebar or the phone's
/// management tools). Never hand-listed per role: see [ManagementNavigationBuilder].
class ManagementTool {
  const ManagementTool({required this.module, required this.actions});

  final ManagementModule module;

  /// The granular actions the user holds here.
  final List<String> actions;

  String get id => module.id;
  IconData get icon => module.icon;
  String get labelKey => module.labelKey;
}

/// Builds the management navigation from the user's *effective* permissions,
/// so granting or revoking a permission adds or removes the entry.
class ManagementNavigationBuilder {
  const ManagementNavigationBuilder(this._authz);

  final AuthorizationService _authz;

  List<ManagementTool> build(AppUser? user) {
    if (user == null || !user.isStaff) return const [];
    return [
      for (final m in ManagementCatalog.modules)
        if (Rbac.has(user, m.gate) && _authz.canView(user, m.id)) ManagementTool(module: m, actions: _authz.actionsOf(user, m)),
    ];
  }
}
