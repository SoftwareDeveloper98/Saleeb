/// Environment switches and timings. The app always talks to the ASP.NET Core
/// API at [apiBaseUrl]; there is no local mock mode.
abstract final class AppConfig {
  /// Base URL of the .NET API (`--dart-define=API_BASE_URL=...`, see env/README.md).
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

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
