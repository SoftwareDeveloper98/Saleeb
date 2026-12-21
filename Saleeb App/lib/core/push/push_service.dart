/// Seam for push notifications (FCM on Android/Web, APNs through FCM on iOS).
///
/// The app ships only the [NoopPushService]: no Firebase project exists yet, so
/// nothing is registered with a server. To go live add `firebase_messaging`,
/// implement this interface (request permission in context, upload the token
/// to the backend, forward `message.data['link']` to [onOpenLink]) and
/// register it in `injection_container.dart`.
abstract interface class PushService {
  /// Asks the OS for notification permission. Call it from a screen that
  /// explains why (Settings), never at first launch.
  Future<bool> requestPermission();

  /// Called with the deep link of a tapped notification (cold or warm start).
  void Function(String link)? onOpenLink;
}

class NoopPushService implements PushService {
  @override
  void Function(String link)? onOpenLink;

  @override
  Future<bool> requestPermission() async => false;
}
