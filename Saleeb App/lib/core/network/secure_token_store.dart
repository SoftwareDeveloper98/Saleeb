import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:saleeb_app/core/network/token_store.dart';

/// [TokenStore] that keeps the JWT access token and refresh token in the
/// platform keystore (Android Keystore / iOS Keychain), with an in-memory copy
/// so the Dio interceptor can read them synchronously.
///
/// Call [load] once before the app starts using the API.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'auth.access_token';
  static const _refreshKey = 'auth.refresh_token';

  final FlutterSecureStorage _storage;
  String? _access;
  String? _refresh;

  Future<SecureTokenStore> load() async {
    try {
      _access = await _storage.read(key: _accessKey);
      _refresh = await _storage.read(key: _refreshKey);
    } on Object {
      // A corrupt keystore entry must never block start-up: start signed out.
      _access = null;
      _refresh = null;
    }
    return this;
  }

  @override
  String? get accessToken => _access;

  @override
  String? get refreshToken => _refresh;

  @override
  Future<void> save({required String accessToken, String? refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
    await _storage.write(key: _accessKey, value: accessToken);
    if (refreshToken == null) {
      await _storage.delete(key: _refreshKey);
    } else {
      await _storage.write(key: _refreshKey, value: refreshToken);
    }
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
