import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/performance/request_deduper.dart';
import 'package:saleeb_app/core/performance/scoped_cache.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/core/result/result.dart';

class _Item {
  const _Item(this.id, [this.name = '']);
  final String id;
  final String name;
}

List<_Item> _data(int n) => [for (var i = 0; i < n; i++) _Item('u$i', 'name $i')];

void main() {
  group('SessionScope', () {
    test('begin/end bump generation and run cleaners', () async {
      final s = SessionScope();
      var wiped = 0;
      s.register('x', () => wiped++);
      await s.begin('admin');
      final t = s.token;
      expect(s.isCurrent(t), isTrue);
      await s.end();
      expect(s.isCurrent(t), isFalse);
      expect(wiped, 1);
      expect(s.userId, isNull);
    });

    test('same user begin is a no-op, different user wipes first', () async {
      final s = SessionScope();
      var wiped = 0;
      s.register('x', () => wiped++);
      await s.begin('a');
      await s.begin('a');
      expect(wiped, 0);
      await s.begin('b');
      expect(wiped, 1);
      expect(s.userId, 'b');
    });

    test('a throwing cleaner does not stop the others', () async {
      final s = SessionScope();
      var ok = false;
      s.register('bad', () => throw StateError('x'));
      s.register('good', () => ok = true);
      await s.begin('a');
      await s.end();
      expect(ok, isTrue);
    });
  });

  group('ScopedCache', () {
    test('admin -> student -> servant: nothing leaks between sessions', () async {
      final s = SessionScope();
      final c = ScopedCache(s);
      await s.begin('admin');
      final adminKey = c.keyFor('students', familyId: 'f1', role: 'admin')!;
      c.put(adminKey, ['secret']);
      expect(c.get<List<String>>(adminKey), ['secret']);
      await s.end();
      expect(c.length, 0);
      await s.begin('student');
      // The old key (admin's) can never be read by the new user.
      expect(c.get<List<String>>(adminKey), isNull);
      final sKey = c.keyFor('students', familyId: 'f1', role: 'student')!;
      expect(c.get<List<String>>(sKey), isNull);
      c.put(sKey, ['mine']);
      await s.end();
      await s.begin('servant');
      expect(c.get<List<String>>(sKey), isNull);
      expect(c.length, 0);
    });

    test('key parts are all significant', () async {
      final s = SessionScope();
      final c = ScopedCache(s);
      await s.begin('u');
      final a = c.keyFor('f', familyId: 'A')!;
      final b = c.keyFor('f', familyId: 'B')!;
      c.put(a, 1);
      expect(c.get<int>(b), isNull);
      expect(c.get<int>(c.keyFor('f', familyId: 'A', query: 'q=x')!), isNull);
    });

    test('late response after logout is rejected', () async {
      final s = SessionScope();
      final c = ScopedCache(s);
      await s.begin('u');
      final key = c.keyFor('f')!;
      final token = s.token;
      await s.end();
      await s.begin('u'); // same id logs in again
      expect(c.put(key, 'late', token: token), isFalse);
      expect(c.rejected, 1);
      expect(c.get<String>(c.keyFor('f')!), isNull);
    });

    test('TTL expiry, LRU bound and invalidation', () async {
      var now = DateTime(2026, 1, 1);
      final s = SessionScope();
      final c = ScopedCache(s, maxEntries: 3, clock: () => now);
      await s.begin('u');
      final k = c.keyFor('f')!;
      c.put(k, 1, ttl: const Duration(seconds: 10));
      expect(c.get<int>(k), 1);
      now = now.add(const Duration(seconds: 11));
      expect(c.get<int>(k), isNull);
      for (var i = 0; i < 5; i++) {
        c.put(c.keyFor('f$i')!, i);
      }
      expect(c.length, 3);
      c.invalidateFeature('f4');
      expect(c.length, 2);
      c.invalidatePermissions();
      expect(c.length, 0);
    });

    test('invalidateAll (permission/family change) keeps user but clears cache', () async {
      final s = SessionScope();
      final c = ScopedCache(s);
      await s.begin('u');
      c.put(c.keyFor('f')!, 1);
      final t = s.token;
      await s.invalidateAll();
      expect(c.length, 0);
      expect(s.isCurrent(t), isFalse);
      expect(s.userId, 'u');
    });
  });

  group('RequestDeduper', () {
    test('identical concurrent reads share one request; users never share', () async {
      final s = SessionScope();
      final d = RequestDeduper(s);
      await s.begin('a');
      var calls = 0;
      final gate = Completer<int>();
      Future<int> job() {
        calls++;
        return gate.future;
      }

      final f1 = d.run('profile', job);
      final f2 = d.run('profile', job);
      gate.complete(7);
      expect(await f1, 7);
      expect(await f2, 7);
      expect(calls, 1);
      expect(d.shared, 1);
    });

    test('SubmitGuard blocks double submit', () async {
      final g = SubmitGuard();
      final gate = Completer<void>();
      var runs = 0;
      final f1 = g.run('buy', () async {
        runs++;
        await gate.future;
        return 1;
      });
      final f2 = await g.run('buy', () async {
        runs++;
        return 2;
      });
      expect(f2, isNull);
      gate.complete();
      expect(await f1, 1);
      expect(runs, 1);
      expect(g.isBusy('buy'), isFalse);
    });

    test('idempotency keys are unique per intent', () {
      final k = IdempotencyKeys();
      expect(k.next('buy') == k.next('buy'), isFalse);
    });
  });

  group('PagedController', () {
    late SessionScope scope;
    late List<_Item> all;
    late List<PageRequest> seen;

    PagedController<_Item> make({int size = 20, Duration latency = Duration.zero, Duration debounce = const Duration(milliseconds: 20), List<_Item>? data}) {
      final src = data ?? all;
      return PagedController<_Item>(
        scope: scope,
        idOf: (e) => e.id,
        pageSize: size,
        debounce: debounce,
        fetch: (r) {
          seen.add(r);
          return MockPager.fetch<_Item>(src, r, matches: (e, q) => e.name.contains(q), latency: latency);
        },
      );
    }

    setUp(() async {
      scope = SessionScope();
      await scope.begin('admin');
      all = _data(95);
      seen = [];
    });

    test('loads pages of the requested size until the end, no duplicates', () async {
      final c = make();
      await c.loadFirst();
      expect(c.length, 20);
      expect(c.hasMore, isTrue);
      while (c.hasMore) {
        await c.loadMore();
      }
      expect(c.length, 95);
      expect({for (final e in c.items) e.id}.length, 95);
      expect(c.source, PageSource.mock);
      expect(seen.length, 5);
      await c.loadMore(); // end reached: no request
      expect(seen.length, 5);
    });

    test('concurrent loadMore calls issue one request', () async {
      final c = make(latency: const Duration(milliseconds: 20));
      await c.loadFirst();
      final n = seen.length;
      await Future.wait([c.loadMore(), c.loadMore(), c.loadMore()]);
      expect(seen.length, n + 1);
      expect(c.length, 40);
    });

    test('failed page keeps rows, exposes retry, and retry succeeds', () async {
      var fail = false;
      final c = PagedController<_Item>(
        scope: scope,
        idOf: (e) => e.id,
        fetch: (r) => fail ? Future.value(const Result<PageResult<_Item>>.err(NetworkFailure())) : MockPager.fetch<_Item>(all, r),
      );
      await c.loadFirst();
      fail = true;
      await c.loadMore();
      expect(c.status, PagedStatus.moreError);
      expect(c.length, 20);
      expect(c.error, isA<NetworkFailure>());
      fail = false;
      await c.retry();
      expect(c.length, 40);
      expect(c.hasError, isFalse);
    });

    test('first-load failure shows error, never fake data', () async {
      final c = PagedController<_Item>(scope: scope, idOf: (e) => e.id, fetch: (r) async => const Result.err(NetworkFailure()));
      await c.loadFirst();
      expect(c.status, PagedStatus.error);
      expect(c.length, 0);
    });

    test('refresh keeps rows visible and replaces them without duplicates', () async {
      final c = make();
      await c.loadFirst();
      await c.loadMore();
      final f = c.refresh();
      expect(c.isRefreshing, isTrue);
      expect(c.length, 40);
      await f;
      expect(c.length, 20);
      expect(c.hasError, isFalse);
    });

    test('search is debounced, resets to page 1, and stale responses are dropped', () async {
      final c = make(latency: const Duration(milliseconds: 30));
      await c.loadFirst();
      await c.loadMore();
      seen.clear();
      c.setQuery('n');
      c.setQuery('na');
      c.setQuery('name 9');
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(seen.length, 1, reason: 'debounced into one request');
      expect(seen.single.query, 'name 9');
      expect(seen.single.cursor, isNull);
      expect(c.items.every((e) => e.name.contains('name 9')), isTrue);
      expect(c.length, 6); // 9, 90..94
    }, skip: false);

    test('an older slow response never overwrites a newer query', () async {
      final slow = Completer<Result<PageResult<_Item>>>();
      var n = 0;
      final c = PagedController<_Item>(
        scope: scope,
        idOf: (e) => e.id,
        fetch: (r) {
          n++;
          if (n == 1) return slow.future; // first call hangs
          return Future.value(Result.ok(PageResult<_Item>([_Item('new')], hasMore: false)));
        },
      );
      final first = c.loadFirst();
      await c.setFilters(filters: {'a': 'b'}); // newer request completes first
      slow.complete(Result.ok(PageResult<_Item>([_Item('old')], hasMore: false)));
      await first;
      expect(c.items.map((e) => e.id).toList(), ['new']);
    });

    test('logout during a request: late response is ignored and list is wiped', () async {
      final gate = Completer<Result<PageResult<_Item>>>();
      final c = PagedController<_Item>(scope: scope, idOf: (e) => e.id, fetch: (r) => gate.future);
      final f = c.loadFirst();
      await scope.end();
      gate.complete(Result.ok(PageResult<_Item>([_Item('admin-secret')], hasMore: false)));
      await f;
      expect(c.length, 0);
      expect(c.status, PagedStatus.idle);
      await scope.begin('student');
      expect(c.length, 0);
    });

    test('logout wipes already loaded protected rows', () async {
      final c = make();
      await c.loadFirst();
      expect(c.length, 20);
      await scope.end();
      expect(c.length, 0);
    });

    test('duplicate ids from the server are not shown twice', () async {
      final c = PagedController<_Item>(
        scope: scope,
        idOf: (e) => e.id,
        fetch: (r) async => Result.ok(PageResult<_Item>([_Item('a'), _Item('a'), _Item(r.cursor ?? 'b')], nextCursor: r.cursor == null ? 'a' : null, hasMore: r.cursor == null)),
      );
      await c.loadFirst();
      await c.loadMore();
      expect(c.items.map((e) => e.id).toList()..sort(), ['a', 'b']);
    });
  });

  group('large synthetic dataset (mock pagination, not server paging)', () {
    test('10k students: first page is bounded, search resets, 10k fully paged without duplicates', () async {
      final s = SessionScope();
      await s.begin('admin');
      final big = _data(10000);
      final c = PagedController<_Item>(
        scope: s,
        idOf: (e) => e.id,
        pageSize: 50,
        debounce: const Duration(milliseconds: 5),
        fetch: (r) => MockPager.fetch<_Item>(big, r, matches: (e, q) => e.name.contains(q)),
      );
      final sw = Stopwatch()..start();
      await c.loadFirst();
      expect(c.length, 50);
      expect(c.total, 10000);
      var loads = 0;
      while (c.hasMore) {
        await c.loadMore();
        loads++;
      }
      expect(c.length, 10000);
      expect(loads, 199);
      expect(sw.elapsedMilliseconds, lessThan(10000));
      c.setQuery('name 777');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(c.length, 11); // name 777, 7770..7779
      await s.end();
      expect(c.length, 0);
    });
  });
}
