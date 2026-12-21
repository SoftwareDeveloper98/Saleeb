import 'package:saleeb_app/core/performance/session_scope.dart';

/// Where a cache entry belongs. Every part is compared, so one account,
/// family, role, feature or query can never read another's entry.
class CacheKey {
  const CacheKey({
    required this.userId,
    required this.feature,
    this.familyId,
    this.role,
    this.query = '',
  });

  final String userId;
  final String feature;
  final String? familyId;
  final String? role;

  /// Canonical text of filters/search/sort/page (see [PageRequest.signature]).
  final String query;

  String get id => '$userId|${familyId ?? '-'}|${role ?? '-'}|$feature|$query';

  @override
  bool operator ==(Object other) => other is CacheKey && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class _Entry {
  _Entry(this.key, this.value, this.expires, this.at);
  final CacheKey key;
  final Object? value;
  final DateTime expires;
  final DateTime at;
}

/// A small, bounded, user-scoped memory cache with TTL and explicit
/// invalidation. Memory only: nothing here is written to disk, and tokens or
/// passwords must never be put in it.
///
/// The server stays the source of truth. A hit is only ever a convenience;
/// callers revalidate on pull-to-refresh and after mutations.
class ScopedCache {
  ScopedCache(
    this.scope, {
    this.maxEntries = 120,
    this.defaultTtl = const Duration(minutes: 2),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    scope.register('ScopedCache', clear);
  }

  final SessionScope scope;
  final int maxEntries;
  final Duration defaultTtl;
  final DateTime Function() _clock;
  final Map<String, _Entry> _map = {}; // insertion ordered = LRU order

  int hits = 0;
  int misses = 0;
  int rejected = 0;

  int get length => _map.length;

  /// A key for the signed-in user, or `null` when nobody is signed in.
  CacheKey? keyFor(String feature, {String? familyId, String? role, String query = ''}) {
    final u = scope.userId;
    if (u == null) return null;
    return CacheKey(userId: u, feature: feature, familyId: familyId, role: role, query: query);
  }

  /// The cached value, or `null` (never for another user, never expired).
  T? get<T>(CacheKey key) {
    if (key.userId != scope.userId) {
      misses++;
      return null;
    }
    final e = _map.remove(key.id);
    if (e == null || !e.expires.isAfter(_clock())) {
      misses++;
      return null;
    }
    _map[key.id] = e; // touch
    final v = e.value;
    if (v is! T) {
      misses++;
      return null;
    }
    hits++;
    return v;
  }

  /// When the entry was stored (to show freshness), or `null`.
  DateTime? storedAt(CacheKey key) => key.userId == scope.userId ? _map[key.id]?.at : null;

  /// Stores [value]. [token] (taken *before* the request started) makes a late
  /// response after logout or account switch be dropped instead of cached.
  bool put<T>(CacheKey key, T value, {Duration? ttl, SessionToken? token}) {
    if (key.userId != scope.userId || (token != null && !scope.isCurrent(token))) {
      rejected++;
      return false;
    }
    final now = _clock();
    _map.remove(key.id);
    _map[key.id] = _Entry(key, value, now.add(ttl ?? defaultTtl), now);
    while (_map.length > maxEntries) {
      _map.remove(_map.keys.first);
    }
    return true;
  }

  void invalidate(CacheKey key) => _map.remove(key.id);

  /// After a mutation: drop every entry of [feature] (all queries/pages).
  void invalidateFeature(String feature) => _map.removeWhere((_, e) => e.key.feature == feature || e.key.feature.startsWith('$feature.'));

  /// Family membership/assignment changed.
  void invalidateFamily(String familyId) => _map.removeWhere((_, e) => e.key.familyId == familyId);

  /// Permissions changed for the current user.
  void invalidatePermissions() => clear();

  void clear() {
    _map.clear();
  }

  double get hitRate => hits + misses == 0 ? 0 : hits / (hits + misses);
}
