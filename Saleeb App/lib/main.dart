import 'package:saleeb_app/bootstrap.dart';
import 'package:saleeb_app/core/config/app_flavor.dart';

/// Default entry point (used by a plain `flutter run`): the production flavor,
/// identical to `main_production.dart`. Pass the API address with
/// `--dart-define-from-file=env/<file>` (see env/README.md).
Future<void> main() => bootstrap(AppFlavor.production);
