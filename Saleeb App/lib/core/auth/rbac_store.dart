import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/remote_permission_repository.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';

/// Persists the admin-editable authorization data (coarse role overrides,
/// custom roles and their assignments) and mirrors it with the API.
///
/// The coarse role overrides stay a local preference (`rbac_overrides_v1`);
/// custom roles and the permission workspace live on the server
/// (`permissions/custom-roles`, `permissions/workspace`) and are cached here
/// so the app still starts offline.
class RbacStore {
  RbacStore(this._storage, {this._remote, this._authz});

  final LocalStorage _storage;
  final RemotePermissionRepository? _remote;
  final AuthorizationService? _authz;

  void restore() {
    Rbac.restoreOverrides(_storage.readJson(Rbac.overridesStorageKey));
    Rbac.restoreCustom(_storage.readJson(Rbac.customStorageKey));
  }

  /// Pulls the server workspace and custom roles into the app. Best-effort:
  /// when offline the cached local copy stays in place.
  Future<void> syncFromServer() async {
    final remote = _remote;
    if (remote == null) return;
    try {
      final custom = await remote.customRoles();
      Rbac.restoreCustom(custom);
      await _storage.writeJson(Rbac.customStorageKey, Rbac.customToJson());
    } on Object {
      // Offline / server unavailable: keep the cached custom roles.
    }
    try {
      final ws = await remote.fetchWorkspace();
      _authz?.load(ws);
    } on Object {
      // Offline / server unavailable: keep the last loaded workspace.
    }
  }

  Future<void> save() async {
    await _storage.writeJson(Rbac.overridesStorageKey, Rbac.overridesToJson());
    await _storage.writeJson(Rbac.customStorageKey, Rbac.customToJson());
    final remote = _remote;
    if (remote == null) return;
    try {
      final saved = await remote.saveCustomRoles(Rbac.customToJson());
      Rbac.restoreCustom(saved);
      await _storage.writeJson(Rbac.customStorageKey, Rbac.customToJson());
    } on Object {
      // Not an admin or offline: the local copy is still saved; the server
      // stays authoritative and will be re-read on the next sync.
    }
  }
}
