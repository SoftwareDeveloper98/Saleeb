/// The app's only build flavor: production (the former testing flavor was
/// removed). The demo accounts and demo rows live in the backend seed, not in
/// the app, so the same build works against a seeded or an empty database.
///
/// Console/HTTP debug logging is enabled in debug builds only (see
/// `AppConfig.enableLogging` and `LoggerService`); release and profile builds
/// stay silent.
///
/// Start it with `flutter run -t lib/main_production.dart` (or `lib/main.dart`)
/// plus `--dart-define-from-file=env/<file>` for the API address.
enum AppFlavor {
  production('production');

  const AppFlavor(this.id);

  final String id;

  /// Set once by `bootstrap()` before anything else reads it.
  static AppFlavor current = AppFlavor.production;
}
