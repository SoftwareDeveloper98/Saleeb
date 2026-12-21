import 'package:talker_flutter/talker_flutter.dart';

/// One in-memory Talker history shared by bootstrap, Dio and the diagnostics UI.
/// It deliberately stores diagnostics only for this running app session.
abstract final class TalkerService {
  TalkerService._();

  static final Talker instance = TalkerFlutter.init(
    settings: TalkerSettings(
      maxHistoryItems: 500,
      useConsoleLogs: false,
    ),
  );
}
