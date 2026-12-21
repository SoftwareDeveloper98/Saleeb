import 'package:dio/dio.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';

/// Permissions on the live API.
///
/// Authority lives on the server: every request is checked there against the
/// role defaults and the per-user grants, and the app's permission workspace
/// (role/user grants, audit log, family policies, delegation templates) and
/// custom staff roles are stored server-side under `permissions/workspace` and
/// `permissions/custom-roles`.
///
/// [load] returns the last workspace read from or written to the server (an
/// empty workspace until the first sync); [save] and [reset] call the API and
/// cache the normalized document the server returns.
class RemotePermissionRepository implements PermissionRepository {
  RemotePermissionRepository(this._dio);

  final Dio _dio;
  PermissionGrants _last = PermissionGrants.empty;

  @override
  PermissionGrants load() => _last;

  @override
  Future<void> save(PermissionGrants grants) async {
    final res = await _dio.put<Map<String, dynamic>>('permissions/workspace', data: grants.toJson());
    _last = PermissionGrants.fromJson(res.data);
  }

  @override
  Future<void> reset() async {
    final res = await _dio.post<Map<String, dynamic>>('permissions/workspace/reset');
    _last = PermissionGrants.fromJson(res.data);
  }

  /// Reads the server workspace (seeding the default templates on first read).
  Future<PermissionGrants> fetchWorkspace() async {
    final res = await _dio.get<Map<String, dynamic>>('permissions/workspace');
    _last = PermissionGrants.fromJson(res.data);
    return _last;
  }

  /// Custom staff roles and their account assignments (`{roles, assignments}`).
  Future<Map<String, dynamic>> customRoles() async => ((await _dio.get<Map<String, dynamic>>('permissions/custom-roles')).data ?? const <String, dynamic>{});

  /// Admin only: replaces the custom roles and assignments.
  Future<Map<String, dynamic>> saveCustomRoles(Map<String, Object?> roles) async => ((await _dio.put<Map<String, dynamic>>('permissions/custom-roles', data: roles)).data ?? const <String, dynamic>{});

  /// Admin only: gives one staff account a custom role (`null` clears it).
  Future<Map<String, dynamic>> assignCustomRole(String userId, String? customRoleId) async =>
      ((await _dio.put<Map<String, dynamic>>('permissions/users/$userId/custom-role', data: {'customRoleId': customRoleId})).data ?? const <String, dynamic>{});

  Future<List<Map<String, dynamic>>> catalog() async => [for (final e in (await _dio.get<List<dynamic>>('permissions/catalog')).data!) (e as Map).cast<String, dynamic>()];

  /// Keys the signed-in user may use (optionally inside one family).
  Future<Set<String>> mine({String? familyId}) async => {for (final e in (await _dio.get<List<dynamic>>('permissions/me', queryParameters: {'familyId': ?familyId})).data!) '$e'};

  Future<List<Map<String, dynamic>>> userGrants(String userId) async => [for (final e in (await _dio.get<List<dynamic>>('permissions/users/$userId')).data!) (e as Map).cast<String, dynamic>()];

  Future<List<Map<String, dynamic>>> setUserGrants(String userId, {String? familyId, required List<({String key, String effect, DateTime? expiresAt})> grants}) async {
    final res = await _dio.put<List<dynamic>>('permissions/users/$userId', data: {
      'familyId': familyId,
      'grants': [for (final g in grants) {'key': g.key, 'effect': g.effect, 'expiresAt': g.expiresAt?.toUtc().toIso8601String()}],
    });
    return [for (final e in res.data!) (e as Map).cast<String, dynamic>()];
  }
}
