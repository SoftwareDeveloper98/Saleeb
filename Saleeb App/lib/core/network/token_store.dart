/// Holds the API tokens. The mock build never issues real tokens.
///
/// TODO(backend): back this with flutter_secure_storage and fill it from the
/// real login response (JWT access token + refresh token).
abstract interface class TokenStore {
  String? get accessToken;
  String? get refreshToken;
  Future<void> save({required String accessToken, String? refreshToken});
  Future<void> clear();
}

class InMemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  String? get accessToken => _access;

  @override
  String? get refreshToken => _refresh;

  @override
  Future<void> save({required String accessToken, String? refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

/// Called when the API answers 401. The real implementation will exchange the
/// refresh token for a new access token and return it (or `null` to log out).
abstract interface class RefreshTokenHandler {
  Future<String?> refresh();
}

class NoopRefreshTokenHandler implements RefreshTokenHandler {
  const NoopRefreshTokenHandler();

  @override
  Future<String?> refresh() async => null;
}
