import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';
import 'package:saleeb_app/core/push/push_service.dart';
import 'package:saleeb_app/core/push/push_token_api.dart';

/// FCM handler must be top-level and retained by tree shaking for background delivery.
@pragma('vm:entry-point')
Future<void> saleebFcmBackgroundHandler(RemoteMessage message) async {
  // Native Firebase configuration (google-services.json / GoogleService-Info.plist)
  // is supplied by the app build, not embedded in source control.
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
}

class FirebasePushService implements PushService {
  FirebasePushService(Dio dio, this._log) : _tokenApi = PushTokenApi(dio);

  final PushTokenApi _tokenApi;
  final LoggerService _log;
  Future<bool>? _initializing;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  String? _activeToken;
  bool _sessionActive = false;
  int _sessionGeneration = 0;
  final Set<Future<void>> _pendingTokenWrites = {};

  @override
  void Function(String link)? onOpenLink;

  @override
  void Function(String title, String body, String? link)? onForegroundMessage;

  bool get _supported => !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> _initialize() => _initializing ??= _initializeOnce();

  Future<bool> _initializeOnce() async {
    if (!_supported) return false;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(saleebFcmBackgroundHandler);
      // In foreground, the app renders an in-app alert to avoid duplicating the
      // system notification while still allowing badge updates.
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );
      return true;
    } on Object {
      _log.warning('Push is unavailable: Firebase app configuration could not initialize.');
      return false;
    }
  }

  @override
  Future<void> startSession(String userId) async {
    if (!_supported || !await _initialize()) return;
    _sessionActive = true;
    final generation = ++_sessionGeneration;
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _openedSubscription?.cancel();
    _tokenSubscription = null;
    _messageSubscription = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      if (_isAuthorized(settings.authorizationStatus)) {
        _listenToTokenRefresh(generation);
        await _syncCurrentToken(generation);
      } else {
        final token = _activeToken;
        _activeToken = null;
        if (token != null) await _unregisterToken(token);
      }
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _handleTap(initial);
    } on Object {
      _log.warning('Could not restore push registration for this session.');
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_supported || !await _initialize()) return false;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      final allowed = _isAuthorized(settings.authorizationStatus);
      if (allowed && _sessionActive) {
        _listenToTokenRefresh(_sessionGeneration);
        await _syncCurrentToken(_sessionGeneration);
      }
      return allowed;
    } on Object {
      _log.warning('Could not request push notification permission.');
      return false;
    }
  }

  @override
  Future<void> stopSession() async {
    _sessionActive = false;
    _sessionGeneration++;
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _openedSubscription?.cancel();
    _tokenSubscription = null;
    _messageSubscription = null;
    _openedSubscription = null;
    if (_pendingTokenWrites.isNotEmpty) {
      await Future.wait(_pendingTokenWrites.toList());
    }
    final token = _activeToken;
    _activeToken = null;
    if (token == null) return;
    try {
      await _tokenApi.unregister(token);
    } on Object {
      // Logout must continue if the device is offline; a later account's upsert
      // reassigns this installation token to its current owner on the server.
      _log.warning('Could not unregister this device from push notifications during sign-out.');
    }
  }

  void _listenToTokenRefresh(int generation) {
    if (_tokenSubscription != null) return;
    _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) => _registerToken(token, generation),
      onError: (_) => _log.warning('Push token refresh failed.'),
    );
  }

  Future<void> _syncCurrentToken(int generation) async {
    if (!_isCurrentSession(generation)) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) await _registerToken(token, generation);
    } on Object {
      _log.warning('Could not read the FCM registration token.');
    }
  }

  Future<void> _registerToken(String token, int generation) {
    if (!_isCurrentSession(generation) || token.isEmpty) return Future<void>.value();
    late final Future<void> write;
    write = _writeToken(token, generation).whenComplete(() {
      _pendingTokenWrites.remove(write);
    });
    _pendingTokenWrites.add(write);
    return write;
  }

  Future<void> _writeToken(String token, int generation) async {
    final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    try {
      await _tokenApi.register(token: token, platform: platform);
      if (!_isCurrentSession(generation)) {
        await _unregisterToken(token);
        return;
      }
      final previous = _activeToken;
      _activeToken = token;
      if (previous != null && previous != token) await _unregisterToken(previous);
    } on Object {
      // Never include the FCM token or request body in diagnostics.
      _log.warning('Could not register the device for push notifications.');
    }
  }

  Future<void> _unregisterToken(String token) async {
    try {
      await _tokenApi.unregister(token);
    } on Object {
      _log.warning('Could not unregister a device push token from the backend.');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    final arabic = AppLocales.isArabic;
    final data = message.data;
    String pick(String ar, String en) {
      final arValue = ar.trim();
      final enValue = en.trim();
      if (arabic) return arValue.isNotEmpty ? arValue : enValue;
      return enValue.isNotEmpty ? enValue : arValue;
    }

    final title = pick(
      notification?.title ?? data['title']?.toString() ?? '',
      data['titleEn']?.toString() ?? '',
    );
    final body = pick(
      notification?.body ?? data['body']?.toString() ?? '',
      data['bodyEn']?.toString() ?? '',
    );
    final link = data['link']?.toString();
    if (title.isNotEmpty || body.isNotEmpty) onForegroundMessage?.call(title, body, link);
  }

  void _handleTap(RemoteMessage message) {
    final link = message.data['link']?.toString();
    onOpenLink?.call(link ?? '');
  }

  bool _isCurrentSession(int generation) =>
      _sessionActive && generation == _sessionGeneration;

  bool _isAuthorized(AuthorizationStatus status) =>
      status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
}
