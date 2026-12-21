import 'dart:async';

import 'package:flutter/foundation.dart';

/// Identifies "this exact sign-in". Work started under one token must be
/// discarded when the scope moves on (logout, account switch), so a late
/// network response can never repopulate the previous user's state.
@immutable
class SessionToken {
  const SessionToken(this.generation, this.userId);

  final int generation;
  final String? userId;

  @override
  String toString() => 'SessionToken($generation)';
}

typedef SessionCleaner = FutureOr<void> Function();

/// The single owner of "who is signed in" for everything that caches or
/// paginates protected data.
///
/// * [begin] is called when a user becomes the active one. A different user
///   (or any change of account) first wipes everything that belonged to the
///   previous session.
/// * [end] is called on logout. It bumps [generation] *first* so in-flight
///   work becomes stale immediately, then runs every registered cleaner.
/// * Caches, paged controllers and stores register a cleaner once and never
///   need to know about [AuthBloc].
///
/// It stores no credentials; tokens live in the secure token store only.
class SessionScope extends ChangeNotifier {
  String? _userId;
  int _generation = 0;
  final Map<String, SessionCleaner> _cleaners = {};

  String? get userId => _userId;
  int get generation => _generation;
  bool get isActive => _userId != null;
  SessionToken get token => SessionToken(_generation, _userId);

  /// True while [t] still describes the live session.
  bool isCurrent(SessionToken t) => t.generation == _generation && t.userId == _userId && _userId != null;

  /// Registers (or replaces) a cleaner by [name]. Cleaners must be idempotent.
  void register(String name, SessionCleaner cleaner) => _cleaners[name] = cleaner;

  void unregister(String name) => _cleaners.remove(name);

  /// Makes [userId] the active user. Re-entering with the same id is a no-op
  /// (session restore / profile refresh must not wipe warm caches).
  Future<void> begin(String userId) async {
    if (_userId == userId) return;
    if (_userId != null) await end();
    _generation++;
    _userId = userId;
    notifyListeners();
  }

  /// Ends the session: invalidates in-flight work, then wipes protected state.
  Future<void> end() async {
    final had = _userId != null;
    _generation++;
    _userId = null;
    await _runCleaners();
    if (had) notifyListeners();
  }

  /// Wipes protected state while keeping the same user signed in
  /// (permission or family-membership change).
  Future<void> invalidateAll() async {
    if (_userId == null) return;
    _generation++;
    await _runCleaners();
    notifyListeners();
  }

  Future<void> _runCleaners() async {
    for (final e in _cleaners.entries.toList()) {
      try {
        await e.value();
      } catch (_) {
        // A failing cleaner must never stop the others: security first.
      }
    }
  }
}
