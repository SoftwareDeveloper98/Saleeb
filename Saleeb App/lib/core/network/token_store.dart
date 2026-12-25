/// Holds the API tokens. Production persists them through
/// `SecureTokenStore`; tests use [InMemoryTokenStore].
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

/// Called when the API answers 401. Exchanges the refresh token for a new
/// access token and returns it (or `null` to log out).
abstract interface class RefreshTokenHandler {
  Future<String?> refresh();
}

class NoopRefreshTokenHandler implements RefreshTokenHandler {
  const NoopRefreshTokenHandler();

  @override
  Future<String?> refresh() async => null;
}
