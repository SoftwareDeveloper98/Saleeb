import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';

void main() {
  // 2026-12-12 14:00 Cairo (winter time, +02:00) = 12:00 UTC.
  final now = DateTime.utc(2026, 12, 12, 12);

  group('daily free spins: calendar-day reset (Africa/Cairo)', () {
    ({int left, DateTime? nextAt}) calc(int perDay, List<DateTime> spins, [DateTime? at]) => WheelLimits.free(policy: ResetPolicy.calendarDay, perDay: perDay, freeSpinTimes: spins, now: at ?? now);

    test('a spin today uses the day; the next one is at 00:00 Cairo', () {
      final r = calc(1, [DateTime.utc(2026, 12, 12, 6)]); // 08:00 Cairo
      expect(r.left, equals(0));
      expect(r.nextAt, equals(DateTime.utc(2026, 12, 12, 22))); // 00:00 Cairo on the 13th
    });

    test('a spin before Cairo midnight does not count today', () {
      // 21:59 UTC = 23:59 Cairo on the 12th is still the 12th; 22:00 UTC is the 13th.
      expect(calc(1, [DateTime.utc(2026, 12, 11, 21, 59)]).left, equals(1)); // yesterday
      expect(calc(1, [DateTime.utc(2026, 12, 11, 22)]).left, equals(0)); // 00:00 Cairo today
    });

    test('several free spins per day', () {
      expect(calc(3, [DateTime.utc(2026, 12, 12, 5), DateTime.utc(2026, 12, 12, 6)]).left, equals(1));
      expect(calc(3, [DateTime.utc(2026, 12, 12, 5), DateTime.utc(2026, 12, 12, 6), DateTime.utc(2026, 12, 12, 7)]).left, equals(0));
    });

    test('a limit of zero means no free spins', () {
      final r = calc(0, const []);
      expect(r.left, equals(0));
      expect(r.nextAt, isNull);
    });

    test('summer time moves Cairo midnight to 21:00 UTC', () {
      final summerNow = DateTime.utc(2026, 7, 1, 12);
      final r = WheelLimits.free(policy: ResetPolicy.calendarDay, perDay: 1, freeSpinTimes: [DateTime.utc(2026, 7, 1, 5)], now: summerNow);
      expect(r.nextAt, equals(DateTime.utc(2026, 7, 1, 21)));
    });
  });

  group('daily free spins: rolling 24 hours', () {
    ({int left, DateTime? nextAt}) calc(int perDay, List<DateTime> spins) => WheelLimits.free(policy: ResetPolicy.rolling24h, perDay: perDay, freeSpinTimes: spins, now: now);

    test('a spin comes back exactly 24 hours later, not at midnight', () {
      final used = now.subtract(const Duration(hours: 2));
      final r = calc(1, [used]);
      expect(r.left, equals(0));
      expect(r.nextAt, equals(used.add(const Duration(hours: 24))));
    });

    test('a spin older than 24 hours is free again, even on the same calendar day', () {
      expect(calc(1, [now.subtract(const Duration(hours: 24, minutes: 1))]).left, equals(1));
      expect(calc(1, [now.subtract(const Duration(hours: 23, minutes: 59))]).left, equals(0));
    });

    test('with two spins per window the OLDEST one frees a slot first', () {
      final a = now.subtract(const Duration(hours: 20));
      final b = now.subtract(const Duration(hours: 1));
      final r = calc(2, [b, a]);
      expect(r.left, equals(0));
      expect(r.nextAt, equals(a.add(const Duration(hours: 24))));
    });

    test('spins in the future (clock skew) never count', () {
      expect(calc(1, [now.add(const Duration(hours: 1))]).left, equals(1));
    });
  });

  group('allowance and purchases', () {
    test('free spins are used first; bought spins add to the total', () {
      final a = WheelLimits.allowance(
        policy: ResetPolicy.calendarDay,
        freePerDay: 1,
        freeSpinTimes: [DateTime.utc(2026, 12, 12, 6)],
        purchaseTimes: [DateTime.utc(2026, 12, 12, 7)],
        unusedExtras: 1,
        now: now,
      );
      expect(a.freeLeft, equals(0));
      expect(a.extraLeft, equals(1));
      expect(a.total, equals(1));
      expect(a.canSpin, isTrue);
      expect(a.extraBoughtInWindow, equals(1));
    });

    test('nothing left: cannot spin and the next free time is known', () {
      final a = WheelLimits.allowance(policy: ResetPolicy.calendarDay, freePerDay: 1, freeSpinTimes: [DateTime.utc(2026, 12, 12, 6)], purchaseTimes: const [], unusedExtras: 0, now: now);
      expect(a.canSpin, isFalse);
      expect(a.nextFreeAt, equals(DateTime.utc(2026, 12, 12, 22)));
    });

    const rules = PointsSpinRules(enabled: true, pointsPerSpin: 10, maxExtraPerDay: 2);
    String? block({PointsSpinRules r = rules, WheelMode m = WheelMode.regular, int cost = 10, int balance = 50, int bought = 0}) =>
        WheelLimits.purchaseBlock(rules: r, mode: m, cost: cost, balance: balance, boughtInWindow: bought);

    test('validates mode, cost, daily cap and balance', () {
      expect(block(), isNull);
      expect(block(r: const PointsSpinRules()), equals('lw.err.pointsOff'));
      expect(block(r: rules.copyWith(allowHot: false), m: WheelMode.hot), equals('lw.err.pointsOff'));
      expect(block(cost: 0), equals('lw.err.badCost'));
      expect(block(bought: 2), equals('lw.err.extraCap'));
      expect(block(balance: 9), equals('lw.err.noPoints'));
      expect(block(balance: 10), isNull); // exactly enough
    });
  });

  group('extra spin records', () {
    final e = ExtraSpin(id: 'X1', key: 'k1', userId: 'STU-1', familyId: 'FAM-001', wheelId: 'W', mode: WheelMode.regular, points: 10, at: now);

    test('round-trips through JSON and is marked used exactly once', () {
      final back = ExtraSpin.fromJson(e.toJson());
      expect(back.id, equals('X1'));
      expect(back.at, equals(now));
      expect(back.unused, isTrue);
      final used = back.markUsed('SPIN-9');
      expect(used.unused, isFalse);
      expect(used.usedBySpinId, equals('SPIN-9'));
      expect(used.status, equals(ExtraStatus.used));
    });
  });

  group('prize redemption flow', () {
    test('pending → approved → redeemed, with rejection allowed before the end', () {
      expect(RedemptionFlow.canMove(RedemptionStatus.pending, RedemptionStatus.approved), isTrue);
      expect(RedemptionFlow.canMove(RedemptionStatus.approved, RedemptionStatus.redeemed), isTrue);
      expect(RedemptionFlow.canMove(RedemptionStatus.pending, RedemptionStatus.rejected), isTrue);
      expect(RedemptionFlow.canMove(RedemptionStatus.pending, RedemptionStatus.redeemed), isFalse); // must be approved first
    });

    test('final states cannot move', () {
      for (final s in [RedemptionStatus.redeemed, RedemptionStatus.rejected, RedemptionStatus.expired]) {
        expect(RedemptionFlow.isFinal(s), isTrue);
        for (final t in RedemptionStatus.values) {
          expect(RedemptionFlow.canMove(s, t), isFalse);
        }
      }
    });
  });

  group('campaign overlap and expiry', () {
    final t0 = DateTime.utc(2026, 12, 12, 12);
    bool clash({String fa = 'F1', String fb = 'F1', int pa = 0, int pb = 0, int offsetMin = 2}) => CampaignOverlap.conflict(
      familyA: fa,
      familyB: fb,
      priorityA: pa,
      priorityB: pb,
      startA: t0,
      endA: t0.add(const Duration(minutes: 3)),
      startB: t0.add(Duration(minutes: offsetMin)),
      endB: t0.add(Duration(minutes: offsetMin + 4)),
    );

    test('same family, same priority, overlapping = conflict', () => expect(clash(), isTrue));
    test('different families never conflict', () => expect(clash(fb: 'F2'), isFalse));
    test('an explicit priority difference allows the overlap', () => expect(clash(pb: 1), isFalse));
    test('back-to-back campaigns (3 and 4 minutes) do not overlap', () => expect(clash(offsetMin: 3), isFalse));

    test('a spin requested before the end is accepted, at the end it is not', () {
      final end = DateTime.utc(2026, 12, 12, 12, 3);
      expect(SpinAcceptance.accept(requestedAt: DateTime.utc(2026, 12, 12, 12, 2, 59), end: end), isTrue);
      expect(SpinAcceptance.accept(requestedAt: end, end: end), isFalse);
    });
  });

  group('family configuration', () {
    test('defaults are valid and survive JSON', () {
      const c = FamilyWheelConfig(familyId: 'FAM-001', reset: ResetPolicy.rolling24h, points: PointsSpinRules(enabled: true, pointsPerSpin: 15, maxExtraPerDay: 2, allowHot: false));
      expect(c.validate(), isNull);
      final back = FamilyWheelConfig.fromJson(c.toJson());
      expect(back.reset, equals(ResetPolicy.rolling24h));
      expect(back.points.allowHot, isFalse);
      expect(back.points.pointsPerSpin, equals(15));
      expect(back.familyId, equals('FAM-001'));
    });

    test('invalid values are named by a translation key', () {
      expect(const FamilyWheelConfig(familyId: '').validate(), equals('lw.v.family'));
      expect(const FamilyWheelConfig(familyId: 'F', points: PointsSpinRules(enabled: true, pointsPerSpin: 0)).validate(), equals('lw.v.cost'));
      expect(const FamilyWheelConfig(familyId: 'F', regular: ModeLimit(freePerDay: -1)).validate(), equals('lw.v.limit'));
    });

    test('two families keep independent settings', () {
      const a = FamilyWheelConfig(familyId: 'FAM-001');
      final b = a.copyWith(regular: const ModeLimit(freePerDay: 5));
      expect(a.regular.freePerDay, equals(1));
      expect(b.regular.freePerDay, equals(5));
    });

    test('the mode decides which limit applies', () {
      const c = FamilyWheelConfig(familyId: 'F', regular: ModeLimit(freePerDay: 1), hot: ModeLimit(freePerDay: 4));
      expect(c.limitOf(WheelMode.regular).freePerDay, equals(1));
      expect(c.limitOf(WheelMode.hot).freePerDay, equals(4));
    });
  });

  group('role defaults', () {
    test('admin and secretary hold everything; assistant, servant and student are limited', () {
      for (final a in WheelPerm.all) {
        expect(WheelPerm.defaultAllows('admin', a), isTrue);
        expect(WheelPerm.defaultAllows('secretary', a), isTrue);
        expect(WheelPerm.defaultAllows('student', a), isFalse);
      }
      expect(WheelPerm.defaultAllows('assistantSecretary', WheelPerm.createCampaign), isTrue);
      expect(WheelPerm.defaultAllows('assistantSecretary', WheelPerm.publishCampaign), isFalse);
      expect(WheelPerm.defaultAllows('assistantSecretary', WheelPerm.manageLimits), isFalse);
      expect(WheelPerm.defaultAllows('servant', WheelPerm.view), isTrue);
      expect(WheelPerm.defaultAllows('servant', WheelPerm.editPrize), isFalse);
    });

    test('Cairo time is used for the day window', () {
      expect(CairoTime.startOfDay(DateTime.utc(2026, 12, 12, 23)), equals(DateTime.utc(2026, 12, 12, 22)));
    });
  });
}
