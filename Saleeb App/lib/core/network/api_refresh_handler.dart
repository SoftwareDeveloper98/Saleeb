import 'package:dio/dio.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/network/token_store.dart';

/// Exchanges the refresh token for a new pair (`POST auth/refresh`).
///
/// Uses its own bare [Dio] (no interceptors) so a failing refresh can never
/// trigger another refresh. The backend rotates refresh tokens: both tokens are
/// stored before the failed request is retried. Concurrent 401s share one call.
class ApiRefreshHandler implements RefreshTokenHandler {
  ApiRefreshHandler(this._tokens, {Dio? dio, this.onSessionExpired})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: AppConfig.connectTimeout,
              receiveTimeout: AppConfig.receiveTimeout,
              headers: const {'Accept': 'application/json'},
            ),
          );

  final TokenStore _tokens;
  final Dio _dio;

  /// Called when the server refuses the refresh token (session is over).
  final Future<void> Function()? onSessionExpired;

  Future<String?>? _inFlight;

  @override
  Future<String?> refresh() => _inFlight ??= _run().whenComplete(() => _inFlight = null);

  Future<String?> _run() async {
    final refreshToken = _tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = res.data;
      final access = data?['accessToken'] as String?;
      final next = data?['refreshToken'] as String?;
      if (access == null || next == null) return null;
      await _tokens.save(accessToken: access, refreshToken: next);
      return access;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // Only a definite refusal ends the session; a network error keeps tokens.
      if (status == 401 || status == 403) {
        await _tokens.clear();
        await onSessionExpired?.call();
      }
      return null;
    }
  }
}
