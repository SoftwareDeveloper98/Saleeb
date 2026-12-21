import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/perf_log.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/core/result/result.dart';

/// What the server is asked for. A real endpoint maps this 1:1 to query
/// parameters (`limit`, `cursor`/`page`, `q`, filters, `sort`, `familyId`).
@immutable
class PageRequest {
  const PageRequest({
    this.size = 20,
    this.cursor,
    this.page = 1,
    this.query = '',
    this.filters = const {},
    this.sort = '',
    this.familyId,
    this.from,
    this.to,
  });

  final int size;

  /// Opaque server cursor (feeds). `null` = first page.
  final String? cursor;

  /// 1-based page number (admin tables that use page/offset paging).
  final int page;
  final String query;
  final Map<String, String> filters;
  final String sort;

  /// Advisory only. The server must derive and validate the scope itself.
  final String? familyId;
  final DateTime? from;
  final DateTime? to;

  PageRequest copyWith({int? size, String? cursor, int? page, String? query, Map<String, String>? filters, String? sort}) => PageRequest(
        size: size ?? this.size,
        cursor: cursor ?? this.cursor,
        page: page ?? this.page,
        query: query ?? this.query,
        filters: filters ?? this.filters,
        sort: sort ?? this.sort,
        familyId: familyId,
        from: from,
        to: to,
      );

  /// Canonical text of everything except the position, used as a cache key.
  String get signature {
    final f = filters.keys.toList()..sort();
    return 'q=$query;sort=$sort;fam=${familyId ?? ''};'
        '${[for (final k in f) '$k=${filters[k]}'].join(',')};'
        '${from?.millisecondsSinceEpoch ?? ''}-${to?.millisecondsSinceEpoch ?? ''}';
  }
}

enum PageSource {
  /// Real server-side pagination.
  server,

  /// Local mock data sliced in Dart. Only for development; never counts as
  /// pagination done at the data source.
  mock,
}

class PageResult<T> {
  const PageResult(this.items, {this.nextCursor, this.hasMore = false, this.total, this.source = PageSource.server});

  final List<T> items;
  final String? nextCursor;
  final bool hasMore;
  final int? total;
  final PageSource source;
}

typedef PageFetcher<T> = Future<Result<PageResult<T>>> Function(PageRequest request);

/// Slices an in-memory list as a stand-in for a paginated endpoint.
///
/// **This is mock pagination.** It still has the whole list in memory; it only
/// lets the UI, the controller and the tests behave exactly as they will
/// against a real endpoint. Results are flagged [PageSource.mock].
class MockPager {
  const MockPager._();

  static Future<Result<PageResult<T>>> fetch<T>(
    List<T> all,
    PageRequest r, {
    bool Function(T item, String query)? matches,
    bool Function(T item, Map<String, String> filters)? passes,
    int Function(T a, T b)? compare,
    Duration latency = Duration.zero,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    var list = all;
    final q = r.query.trim().toLowerCase();
    if (q.isNotEmpty && matches != null) list = list.where((e) => matches(e, q)).toList();
    if (r.filters.isNotEmpty && passes != null) list = list.where((e) => passes(e, r.filters)).toList();
    if (compare != null) list = ([...list]..sort(compare));
    final start = r.cursor != null ? int.tryParse(r.cursor!) ?? 0 : (r.page - 1) * r.size;
    if (start >= list.length) return Result.ok(PageResult<T>(const [], hasMore: false, total: list.length, source: PageSource.mock));
    final end = (start + r.size).clamp(0, list.length);
    return Result.ok(PageResult<T>(list.sublist(start, end), nextCursor: end < list.length ? '$end' : null, hasMore: end < list.length, total: list.length, source: PageSource.mock));
  }
}

/// Wraps a "give me the whole list" loader as a pageable source for the mocks.
///
/// The first page (no cursor/page 1) reloads the list; later pages slice the
/// copy held from that load. **Mock only**: a real endpoint filters and limits
/// in the database and this class disappears.
class MockListSource<T> {
  MockListSource(this.load, {this.matches, this.passes, this.compare});

  final Future<Result<List<T>>> Function() load;
  final bool Function(T item, String query)? matches;
  final bool Function(T item, Map<String, String> filters)? passes;
  final int Function(T a, T b)? compare;
  List<T>? _all;

  Future<Result<PageResult<T>>> page(PageRequest r) async {
    if (_all == null || (r.cursor == null && r.page <= 1)) {
      final res = await load();
      final v = res.valueOrNull;
      if (v == null) return Result.err(res.failureOrNull!);
      _all = v;
    }
    return MockPager.fetch<T>(_all!, r, matches: matches, passes: passes, compare: compare);
  }
}

enum PagedStatus { idle, loadingFirst, ready, loadingMore, refreshing, error, moreError }

/// Drives one paginated list: first page, load-more, refresh, retry and
/// debounced search, with
///
/// * **no duplicate requests** (a second `loadMore` while one runs is ignored),
/// * **no duplicate records** (items are keyed by [idOf]),
/// * **stale-response protection** (a response from an older query/refresh, or
///   from before a logout, is dropped),
/// * **reset on query/filter change** (cursor and items start over).
///
/// Failed page loads keep the items already shown and expose [error] so the UI
/// can offer a retry; a failed mutation is never faked as success here.
class PagedController<T> extends ChangeNotifier {
  PagedController({
    required this.fetch,
    required this.idOf,
    required this.scope,
    this.pageSize = 20,
    this.debounce = const Duration(milliseconds: 350),
    PageRequest base = const PageRequest(),
    this.name = 'paged',
  }) : _request = base.copyWith(size: pageSize) {
    scope.register('Paged:$name:${identityHashCode(this)}', _wipe);
  }

  final PageFetcher<T> fetch;
  final String Function(T item) idOf;
  final SessionScope scope;
  final int pageSize;
  final Duration debounce;
  final String name;

  PageRequest _request;
  final List<T> _items = [];
  final Set<String> _ids = {};
  PagedStatus _status = PagedStatus.idle;
  Failure? _error;
  String? _nextCursor;
  int _nextPage = 2;
  bool _hasMore = true;
  int? _total;
  PageSource? _source;
  int _epoch = 0; // bumped by every reset; older responses are ignored
  Timer? _timer;
  bool _disposed = false;
  DateTime? _loadedAt;

  List<T> get items => List.unmodifiable(_items);
  int get length => _items.length;
  T itemAt(int i) => _items[i];
  PagedStatus get status => _status;
  Failure? get error => _error;
  bool get hasMore => _hasMore;
  int? get total => _total;
  PageSource? get source => _source;
  PageRequest get request => _request;
  DateTime? get loadedAt => _loadedAt;
  bool get isEmpty => _items.isEmpty && (_status == PagedStatus.ready);
  bool get isFirstLoading => _status == PagedStatus.loadingFirst;
  bool get isLoadingMore => _status == PagedStatus.loadingMore;
  bool get isRefreshing => _status == PagedStatus.refreshing;
  bool get hasError => _status == PagedStatus.error || _status == PagedStatus.moreError;
  bool get isBusy => isFirstLoading || isLoadingMore || isRefreshing;

  /// How many requests actually went out (for tests and diagnostics).
  int requests = 0;

  Future<void> loadFirst() => _reset(keepItems: false);

  /// Pull-to-refresh: keeps the current rows visible while fetching.
  Future<void> refresh() => _reset(keepItems: true);

  Future<void> retry() => _items.isEmpty || _status == PagedStatus.error ? _reset(keepItems: false) : loadMore();

  /// Called when the user nears the end of the list.
  Future<void> loadMore() async {
    if (_disposed || !_hasMore || isBusy || _status == PagedStatus.idle) return;
    final epoch = _epoch;
    final token = scope.token;
    _status = PagedStatus.loadingMore;
    _error = null;
    _notify();
    final req = _request.copyWith(cursor: _nextCursor, page: _nextPage);
    final r = await _run(req);
    if (_stale(epoch, token)) return;
    r.fold(
      onFailure: (f) {
        _error = f;
        _status = PagedStatus.moreError;
      },
      onSuccess: (p) {
        _append(p);
        _nextPage++;
        _status = PagedStatus.ready;
      },
    );
    _notify();
  }

  /// Debounced server-side search. Changing the query restarts from page 1.
  void setQuery(String q) {
    if (q == _request.query) return;
    _request = _request.copyWith(query: q);
    _epoch++; // anything in flight for the old query is now stale
    _timer?.cancel();
    _timer = Timer(debounce, () {
      if (!_disposed) loadFirst();
    });
  }

  /// Replaces filters/sort and restarts from page 1 immediately.
  Future<void> setFilters({Map<String, String>? filters, String? sort}) {
    _request = _request.copyWith(filters: filters, sort: sort);
    return loadFirst();
  }

  Future<void> clearFilters() {
    _request = _request.copyWith(filters: const {}, query: '');
    return loadFirst();
  }

  /// After a confirmed mutation: refetch from the server (never patch locally
  /// and pretend the server agreed).
  Future<void> invalidate() => refresh();

  Future<void> _reset({required bool keepItems}) async {
    if (_disposed) return;
    _timer?.cancel();
    final epoch = ++_epoch;
    final token = scope.token;
    if (!keepItems) {
      _items.clear();
      _ids.clear();
    }
    _status = keepItems && _items.isNotEmpty ? PagedStatus.refreshing : PagedStatus.loadingFirst;
    _error = null;
    _nextCursor = null;
    _nextPage = 2;
    _hasMore = true;
    _notify();
    final r = await _run(_request.copyWith(cursor: null, page: 1));
    if (_stale(epoch, token)) return;
    r.fold(
      onFailure: (f) {
        _error = f;
        _status = PagedStatus.error; // old rows (if refreshing) stay visible
      },
      onSuccess: (p) {
        _items.clear();
        _ids.clear();
        _append(p);
        _loadedAt = DateTime.now();
        _status = PagedStatus.ready;
      },
    );
    _notify();
  }

  Future<Result<PageResult<T>>> _run(PageRequest req) async {
    requests++;
    try {
      return await PerfLog.measure('page.$name', () => fetch(req));
    } catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  void _append(PageResult<T> p) {
    for (final it in p.items) {
      if (_ids.add(idOf(it))) _items.add(it);
    }
    _nextCursor = p.nextCursor;
    _hasMore = p.hasMore && p.items.isNotEmpty;
    _total = p.total;
    _source = p.source;
  }

  bool _stale(int epoch, SessionToken token) => _disposed || epoch != _epoch || !scope.isCurrent(token);

  /// Logout/account switch: drop everything and ignore whatever is in flight.
  void _wipe() {
    _epoch++;
    _timer?.cancel();
    _items.clear();
    _ids.clear();
    _status = PagedStatus.idle;
    _error = null;
    _nextCursor = null;
    _nextPage = 2;
    _hasMore = true;
    _total = null;
    _loadedAt = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    scope.unregister('Paged:$name:${identityHashCode(this)}');
    super.dispose();
  }
}
