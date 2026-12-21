import 'package:flutter/foundation.dart';

/// Environment switches and timings. The app always talks to the ASP.NET Core
/// API at [apiBaseUrl]; there is no local mock mode.
abstract final class AppConfig {
  /// Base URL of the .NET API (`--dart-define=API_BASE_URL=...`, see env/README.md).
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const webBaseUrl = String.fromEnvironment('WEB_BASE_URL');
  static const webHost = String.fromEnvironment('WEB_HOST');

  /// Prevents production binaries from silently using local or example hosts.
  /// Development builds may still use emulator, LAN and localhost environment files.
  static void validateReleaseConfiguration() {
    if (!kReleaseMode) {
      return;
    }
    final api = Uri.tryParse(apiBaseUrl);
    final web = Uri.tryParse(webBaseUrl);
    if (api == null || !_isPublicHttps(api) || !api.path.endsWith('/api/v1/')) {
      throw StateError(
        'Release API_BASE_URL must be a public HTTPS URL ending in /api/v1/.',
      );
    }
    if (web == null || !_isPublicHttps(web) || web.host != webHost.toLowerCase()) {
      throw StateError('Release WEB_BASE_URL must be public HTTPS and its host must match WEB_HOST.');
    }
  }

  static bool _isPublicHttps(Uri uri) {
    final host = uri.host.toLowerCase();
    if (uri.scheme != 'https' || host.isEmpty || uri.userInfo.isNotEmpty ||
        uri.hasQuery || uri.hasFragment) {
      return false;
    }
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host.endsWith('.test') ||
        host.endsWith('.invalid') ||
        host.endsWith('.example') ||
        host == 'example.com' ||
        host.endsWith('.example.com') ||
        host.contains('yourdomain') ||
        host.contains('replace-with')) {
      return false;
    }
    final ip = Uri.tryParse('https://$host')?.host;
    if (ip != null && (ip.contains(':') || ip.split('.').length == 4)) {
      return false; // require a stable DNS name; do not embed literal IP endpoints
    }
    return true;
  }

  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 20);

  /// Console + HTTP debug logging (debug builds only; release builds stay
  /// silent). Disable with `--dart-define=ENABLE_LOGGING=false`.
  static const enableLogging = bool.fromEnvironment(
    'ENABLE_LOGGING',
    defaultValue: true,
  );

  /// Minimum time the animated splash stays on screen.
  static const splashDuration = Duration(milliseconds: 2800);

  /// Minimum password length enforced on the client and by the server
  /// (`PasswordService.Validate`: 8+ chars with at least one letter and digit).
  static const minPasswordLength = 8;

  /// Length of an automatically generated initial password.
  static const generatedPasswordLength = 10;

  /// Records above this many are confirmed before a bulk copy.
  static const bulkCopyConfirmThreshold = 20;
}
