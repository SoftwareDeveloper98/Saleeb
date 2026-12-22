import 'dart:async';

/// App-scoped push integration. Permission is requested only from an explicit
/// user action; token and message streams follow the authenticated session.
abstract interface class PushService {
  void Function(String link)? onOpenLink;
  void Function(String title, String body, String? link)? onForegroundMessage;

  Future<void> startSession(String userId);
  Future<void> stopSession();
  Future<bool> requestPermission();
}
