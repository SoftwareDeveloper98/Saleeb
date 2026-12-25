import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper over SharedPreferences: onboarding flag, session id and the
/// JSON blobs the mock layer persists (profile edits, registered accounts).
///
/// The session stores only a user id. A real JWT/refresh token must go to
/// secure storage once the backend exists (see `TokenStore`).
class LocalStorage {
  const LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'onboarding_seen';
  static const _sessionKey = 'session_user_id';
  static const _touchSoundsKey = 'touch_sounds_enabled';

  bool get touchSoundsEnabled => _prefs.getBool(_touchSoundsKey) ?? true;

  Future<void> setTouchSoundsEnabled(bool enabled) =>
      _prefs.setBool(_touchSoundsKey, enabled);

  static const _seasonChimeKey = 'season_chime_enabled';

  /// Soft platform chime when the active season changes (on by default).
  bool get seasonChimeEnabled => _prefs.getBool(_seasonChimeKey) ?? true;

  Future<void> setSeasonChimeEnabled(bool enabled) =>
      _prefs.setBool(_seasonChimeKey, enabled);

  bool get onboardingSeen => _prefs.getBool(_onboardingKey) ?? false;

  static const _onboardingRevKey = 'onboarding_seen_rev';

  /// The onboarding revision this device last completed (-1 = never; devices
  /// that only have the old flag count as revision 1).
  int get onboardingSeenRevision => _prefs.getInt(_onboardingRevKey) ?? (onboardingSeen ? 1 : -1);

  Future<void> setOnboardingSeen([int revision = 1]) async {
    await _prefs.setBool(_onboardingKey, true);
    await _prefs.setInt(_onboardingRevKey, revision);
  }

  String? get sessionUserId => _prefs.getString(_sessionKey);

  Future<void> saveSession(String userId) =>
      _prefs.setString(_sessionKey, userId);

  Future<void> clearSession() => _prefs.remove(_sessionKey);

  Object? readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> writeJson(String key, Object value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove(key);
}
