import 'package:saleeb_app/core/permissions/permission_grants.dart';

/// Where the admin's grants live. The mock keeps them in local storage; the
/// API implementation will `GET/PUT /permissions` (see docs/permissions).
abstract interface class PermissionRepository {
  PermissionGrants load();

  Future<void> save(PermissionGrants grants);

  /// Drops every grant (back to the shipped role defaults).
  Future<void> reset();
}
