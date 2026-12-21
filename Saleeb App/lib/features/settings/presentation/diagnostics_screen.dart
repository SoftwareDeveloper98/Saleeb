import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:talker_flutter/talker_flutter.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/logging/talker_service.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';

/// Debug-only, in-memory searchable diagnostic history with Talker's share UI.
class DiagnosticsScreen extends StatelessWidget {
  const DiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode || !AppConfig.enableLogging) {
      return const Scaffold(
        body: Center(child: Text('Diagnostics are available in debug builds only.')),
      );
    }

    return TalkerScreen(
      talker: TalkerService.instance,
      appBarTitle: context.t('settings.diagnostics.title'),
      isLogsExpanded: true,
      isLogOrderReversed: true,
    );
  }
}
