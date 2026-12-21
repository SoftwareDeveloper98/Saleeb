import 'dart:async';

import 'package:saleeb_app/core/performance/session_scope.dart';

/// Shares one in-flight future between identical concurrent requests
/// (e.g. three widgets asking for the same profile on first build).
///
/// Only for **reads**. Mutations must never be shared or auto-retried; use
/// [IdempotencyKeys] and an explicit "submitting" state instead.
class RequestDeduper {
  RequestDeduper(this.scope) {
    scope.register('RequestDeduper', clear);
  }

  final SessionScope scope;
  final Map<String, Future<Object?>> _inFlight = {};
  int shared = 0;
  int started = 0;

  /// Runs [job] once per [key] while it is in flight. The key is prefixed with
  /// the user and session generation so users never share a request.
  Future<T> run<T>(String key, Future<T> Function() job) {
    final k = '${scope.userId}#${scope.generation}|$key';
    final existing = _inFlight[k];
    if (existing != null) {
      shared++;
      return existing.then((v) => v as T);
    }
    started++;
    final f = job();
    _inFlight[k] = f;
    f.whenComplete(() => _inFlight.remove(k));
    return f;
  }

  int get pending => _inFlight.length;

  void clear() => _inFlight.clear();
}

/// One key per user *intent* (button press), reused for the retry of that same
/// intent so a server that supports idempotency keys can drop duplicates.
class IdempotencyKeys {
  int _n = 0;
  final String _seed = DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  String next(String operation) => '$operation-$_seed-${(_n++).toRadixString(36)}';
}

/// Blocks double-submits of the same mutation while one is running.
class SubmitGuard {
  final Set<String> _busy = {};

  bool isBusy(String key) => _busy.contains(key);

  /// Runs [job] unless [key] is already running; returns `null` when ignored.
  Future<T?> run<T>(String key, Future<T> Function() job) async {
    if (!_busy.add(key)) return null;
    try {
      return await job();
    } finally {
      _busy.remove(key);
    }
  }

  void clear() => _busy.clear();
}
