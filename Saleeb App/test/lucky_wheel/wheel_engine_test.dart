import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

WheelPrize p(String id, double w, {String cat = 'points', int? qty, bool enabled = true, DateTime? exp}) =>
    WheelPrize(id: id, nameAr: id, nameEn: id, category: cat, weight: w, quantity: qty, enabled: enabled, expiresAt: exp, value: 10);

LuckyWheel wheel(List<WheelPrize> prizes, {WheelRules rules = const WheelRules(), bool live = true, DateTime? start, DateTime? end}) =>
    LuckyWheel(id: 'W', nameAr: 'w', nameEn: 'w', enabled: live, published: live, prizes: prizes, rules: rules, start: start, end: end);

WheelSpin spin(DateTime at, {String user = 'U'}) =>
    WheelSpin(id: '$at', wheelId: 'W', userId: user, prizeId: 'a', prizeNameAr: 'a', prizeNameEn: 'a', category: 'points', value: 1, at: at);

void main() {
  final now = DateTime(2026, 12, 12, 14);

  group('draw', () {
    test('follows the configured weights', () {
      final w = wheel([p('a', 10), p('b', 25), p('c', 5), p('d', 20), p('none', 40, cat: 'none')]);
      final rnd = Random(42);
      final counts = <String, int>{};
      const n = 100000;
      for (var i = 0; i < n; i++) {
        final d = WheelEngine.draw(w, now, rnd.nextDouble)!;
        counts[d.prize.id] = (counts[d.prize.id] ?? 0) + 1;
      }
      expect((counts['a']! / n - 0.10).abs() < 0.01, isTrue, reason: 'a ${counts['a']}');
      expect((counts['b']! / n - 0.25).abs() < 0.01, isTrue, reason: 'b ${counts['b']}');
      expect((counts['c']! / n - 0.05).abs() < 0.01, isTrue, reason: 'c ${counts['c']}');
      expect((counts['d']! / n - 0.20).abs() < 0.01, isTrue, reason: 'd ${counts['d']}');
      expect((counts['none']! / n - 0.40).abs() < 0.01, isTrue, reason: 'none ${counts['none']}');
    });

    test('segmentIndex always points at the returned prize', () {
      final w = wheel([p('a', 1), p('b', 1), p('c', 1)]);
      final rnd = Random(1);
      for (var i = 0; i < 500; i++) {
        final d = WheelEngine.draw(w, now, rnd.nextDouble)!;
        expect(w.segments[d.segmentIndex].id, d.prize.id);
      }
    });

    test('never draws disabled, zero-weight, sold-out or expired prizes', () {
      final w = wheel([
        p('off', 50, enabled: false),
        p('zero', 0),
        p('out', 50, qty: 0),
        p('old', 50, exp: DateTime(2026, 1, 1)),
        p('ok', 1),
      ]);
      final rnd = Random(7);
      for (var i = 0; i < 1000; i++) {
        expect(WheelEngine.draw(w, now, rnd.nextDouble)!.prize.id, 'ok');
      }
    });

    test('upper edge of the random range still returns a prize', () {
      final w = wheel([p('a', 1), p('b', 1)]);
      expect(WheelEngine.draw(w, now, () => 0.9999999999999999)!.prize.id, 'b');
      expect(WheelEngine.draw(w, now, () => 0)!.prize.id, 'a');
    });

    test('falls back to try-again when nothing can be won', () {
      final w = wheel([p('out', 5, qty: 0), p('again', 0, cat: 'none')]);
      final d = WheelEngine.draw(w, now, () => 0.5)!;
      expect(d.prize.id, 'again');
      expect(d.fallback, isTrue);
    });

    test('returns null when nothing is winnable and there is no fallback', () {
      expect(WheelEngine.draw(wheel([p('out', 5, qty: 0)]), now, () => 0.5), isNull);
    });
  });

  group('validate', () {
    test('valid weights give percentages that sum to 100', () {
      final r = WheelEngine.validate(wheel([p('a', 0.10), p('b', 0.25), p('c', 0.05), p('d', 0.20), p('n', 0.40, cat: 'none')]));
      expect(r.valid, isTrue);
      expect(r.total, closeTo(1.0, 1e-9));
      expect(r.percent['b'], closeTo(25, 1e-9));
      expect(r.percent.values.fold<double>(0, (a, b) => a + b), closeTo(100, 1e-9));
    });

    test('rejects negative, non-finite, all-zero and empty configurations', () {
      expect(WheelEngine.validate(wheel([p('a', -1), p('b', 2)])).errors, contains('wheel.v.negative'));
      expect(WheelEngine.validate(wheel([p('a', double.nan)])).errors, contains('wheel.v.nonFinite'));
      expect(WheelEngine.validate(wheel([p('a', 0), p('b', 0)])).errors, contains('wheel.v.totalZero'));
      expect(WheelEngine.validate(wheel([p('a', 1, enabled: false)])).errors, contains('wheel.v.noneEnabled'));
    });

    test('warns about missing fallback and sold-out prizes', () {
      final r = WheelEngine.validate(wheel([p('a', 1), p('b', 1, qty: 0)]));
      expect(r.valid, isTrue);
      expect(r.warnings, containsAll(['wheel.v.noFallback', 'wheel.v.soldOut']));
    });
  });

  group('eligibility', () {
    const user = WheelUser(id: 'U', gradeId: 'G1', familyId: 'F1', points: 50);
    final base = [p('a', 1), p('n', 1, cat: 'none')];

    test('open wheel is allowed', () {
      expect(WheelEngine.eligibility(wheel: wheel(base), user: user, history: const [], now: now).ok, isTrue);
    });

    test('unpublished / feature off / outside dates', () {
      expect(WheelEngine.eligibility(wheel: wheel(base, live: false), user: user, history: const [], now: now).reasonKey, 'wheel.err.disabled');
      expect(WheelEngine.eligibility(wheel: wheel(base), user: user, history: const [], now: now, featureEnabled: false).reasonKey, 'wheel.err.disabled');
      expect(WheelEngine.eligibility(wheel: wheel(base, start: DateTime(2027, 1, 1)), user: user, history: const [], now: now).reasonKey, 'wheel.err.notStarted');
      expect(WheelEngine.eligibility(wheel: wheel(base, end: DateTime(2026, 12, 1)), user: user, history: const [], now: now).reasonKey, 'wheel.err.ended');
      expect(WheelEngine.eligibility(wheel: wheel(base, end: DateTime(2026, 12, 12)), user: user, history: const [], now: now).ok, isTrue);
    });

    test('grade, family, user and minimum-points rules', () {
      Eligibility e(WheelRules r) => WheelEngine.eligibility(wheel: wheel(base, rules: r), user: user, history: const [], now: now);
      expect(e(const WheelRules(gradeIds: ['G2'])).reasonKey, 'wheel.err.grade');
      expect(e(const WheelRules(gradeIds: ['G1'])).ok, isTrue);
      expect(e(const WheelRules(familyIds: ['F2'])).reasonKey, 'wheel.err.family');
      expect(e(const WheelRules(userIds: ['X'])).reasonKey, 'wheel.err.user');
      expect(e(const WheelRules(minPoints: 100)).reasonKey, 'wheel.err.minPoints');
    });

    test('total, daily, weekly limits and remaining count', () {
      Eligibility e(WheelRules r, List<WheelSpin> h) => WheelEngine.eligibility(wheel: wheel(base, rules: r), user: user, history: h, now: now);
      expect(e(const WheelRules(spinsPerStudent: 1), [spin(DateTime(2026, 1, 1))]).reasonKey, 'wheel.err.limitTotal');
      expect(e(const WheelRules(spinsPerStudent: 3), [spin(DateTime(2026, 1, 1))]).remaining, 2);
      expect(e(const WheelRules(spinsPerDay: 1), [spin(DateTime(2026, 12, 12, 8))]).reasonKey, 'wheel.err.limitDay');
      expect(e(const WheelRules(spinsPerDay: 1), [spin(DateTime(2026, 12, 11, 23))]).ok, isTrue);
      // 2026-12-12 is a Saturday; the week starts Monday 2026-12-07.
      expect(e(const WheelRules(spinsPerWeek: 1), [spin(DateTime(2026, 12, 8))]).reasonKey, 'wheel.err.limitWeek');
      expect(e(const WheelRules(spinsPerWeek: 1), [spin(DateTime(2026, 12, 6))]).ok, isTrue);
      expect(e(const WheelRules(spinsPerDay: 2, spinsPerWeek: 5), [spin(DateTime(2026, 12, 12, 1))]).remaining, 1);
    });

    test('cooldown reports when the next spin is possible', () {
      final r = WheelEngine.eligibility(
        wheel: wheel(base, rules: const WheelRules(cooldownHours: 6)),
        user: user,
        history: [spin(DateTime(2026, 12, 12, 10))],
        now: now,
      );
      expect(r.reasonKey, 'wheel.err.cooldown');
      expect(r.nextAt, DateTime(2026, 12, 12, 16));
    });

    test('other users spins do not count', () {
      expect(
        WheelEngine.eligibility(wheel: wheel(base, rules: const WheelRules(spinsPerStudent: 1)), user: user, history: [spin(DateTime(2026, 12, 12), user: 'OTHER')], now: now).ok,
        isTrue,
      );
    });

    test('a wheel with nothing winnable and no fallback is not spinnable', () {
      expect(WheelEngine.eligibility(wheel: wheel([p('out', 1, qty: 0)]), user: user, history: const [], now: now).reasonKey, 'wheel.err.noPrizes');
    });
  });

  group('animation target', () {
    test('landing angle puts the drawn segment under the pointer', () {
      for (final count in [2, 3, 5, 6, 8, 12]) {
        for (var i = 0; i < count; i++) {
          for (final jitter in [-0.3, 0.0, 0.3]) {
            final a = WheelEngine.targetAngle(index: i, count: count, rotations: 6, jitter: jitter);
            expect(WheelEngine.segmentAt(angle: a, count: count), i, reason: 'count=$count i=$i jitter=$jitter');
          }
        }
      }
    });

    test('draw and animation agree for many random draws', () {
      final w = wheel([p('a', 3), p('b', 1), p('c', 2), p('n', 4, cat: 'none'), p('e', 1)]);
      final rnd = Random(99);
      for (var k = 0; k < 2000; k++) {
        final d = WheelEngine.draw(w, now, rnd.nextDouble)!;
        final a = WheelEngine.targetAngle(index: d.segmentIndex, count: w.segments.length, rotations: 5, jitter: rnd.nextDouble() - 0.5);
        expect(w.segments[WheelEngine.segmentAt(angle: a, count: w.segments.length)].id, d.prize.id);
      }
    });
  });

  group('json', () {
    test('wheel round-trips', () {
      final w = wheel([p('a', 2, qty: 3), p('n', 1, cat: 'none')]).copyWith(style: const WheelStyle(template: 'festive', segmentColors: [0xFFAA0000], rotations: 8));
      final back = LuckyWheel.fromJson(w.toJson());
      expect(back.toJson().toString(), w.toJson().toString());
    });
  });
}
