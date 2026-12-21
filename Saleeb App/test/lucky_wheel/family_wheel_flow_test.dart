import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/lucky_wheel/data/remote_wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_redemption.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';

import '../helpers/test_harness.dart';

const _prize = WheelPrize(
  id: 'p1',
  nameAr: 'هدية',
  nameEn: 'Gift',
  category: 'gift',
  value: 1,
  quantity: 5,
  weight: 3,
);

const _wheel = LuckyWheel(
  id: 'w1',
  familyId: 'fam-1',
  nameAr: 'عجلة',
  nameEn: 'Wheel',
  published: true,
  prizes: [_prize],
);

final _spin = WheelSpin(
  id: 'sp1',
  wheelId: 'w1',
  userId: 'u-1',
  prizeId: 'p1',
  prizeNameAr: 'هدية',
  prizeNameEn: 'Gift',
  category: 'gift',
  value: 1,
  at: DateTime.utc(2026, 12, 19, 9),
  familyId: 'fam-1',
  campaignId: 'camp-1',
  spinType: 'free',
);

final _redemption = PrizeRedemption(
  id: 'r1',
  spinId: 'sp1',
  userId: 'u-1',
  familyId: 'fam-1',
  wheelId: 'w1',
  prizeId: 'p1',
  prizeNameAr: 'هدية',
  prizeNameEn: 'Gift',
  createdAt: DateTime.utc(2026, 12, 19, 10),
  status: RedemptionStatus.pending,
  expiresAt: DateTime.utc(2026, 12, 26, 10),
);

final _extra = ExtraSpin(
  id: 'ex1',
  key: 'k-1',
  userId: 'u-1',
  familyId: 'fam-1',
  wheelId: 'w1',
  mode: WheelMode.regular,
  points: 50,
  at: _at,
);
final _at = DateTime.utc(2026, 12, 19, 11);

Map<String, Object?> _statusJson({
  bool eligible = true,
  Map<String, Object?>? eligibility,
  Map<String, Object?>? allowance,
  Map<String, Object?>? config,
}) => {
  'wheel': _wheel.toJson(),
  'eligibility': eligibility ?? (eligible ? {'ok': true, 'remaining': 2} : {'ok': false, 'reasonKey': 'lw.err.noSpins', 'args': {'days': 1}, 'nextAt': '2026-12-21T00:00:00Z'}),
  'history': [_spin.toJson()],
  'report': {
    'total': 4.0,
    'percent': {'p1': 75.0, 'p2': 25.0},
    'errors': [],
    'warnings': ['wheel.w.lowStock'],
  },
  'config': config ?? const FamilyWheelConfig(
    familyId: 'fam-1',
    enabled: true,
    regular: ModeLimit(freePerDay: 2),
    hot: ModeLimit(enabled: false, freePerDay: 0),
    reset: ResetPolicy.rolling24h,
    points: PointsSpinRules(enabled: true, pointsPerSpin: 50, maxExtraPerDay: 2),
    lowStockThreshold: 4,
    titleEn: 'Family wheel',
  ).toJson(),
  'allowance': allowance ?? {
    'freeTotal': 2,
    'freeLeft': 1,
    'extraLeft': 3,
    'nextFreeAt': '2026-12-21T00:00:00Z',
    'extraBoughtInWindow': 1,
  },
  'extraCost': 50,
  'balance': 120,
  'buyBlock': null,
};

void main() {
  late FakeApi fake;
  late RemoteWheelRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteWheelRepository(testDio(fake));
  });

  group('settings and listings', () {
    test('settings read and write the global wheel switches', () async {
      fake.json('GET', 'wheel/settings', {'enabled': false, 'skinOverrideSeasonId': 'season-1'});

      final settings = (await repo.settings()).valueOrNull!;
      expect(settings.enabled, isFalse);
      expect(settings.skinOverrideSeasonId, 'season-1');

      fake.noContent('PUT', 'wheel/settings');
      expect((await repo.saveSettings(adminUser, const WheelSettings(enabled: true))).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'wheel/settings')), {'enabled': true, 'skinOverrideSeasonId': null});
    });

    test('all, live and family wheels map their payloads and paths', () async {
      fake.json('GET', 'wheel/wheels', [_wheel.toJson()]);
      fake.json('GET', 'wheel/live', [_wheel.toJson()]);
      fake.json('GET', 'wheel/families/fam-1/wheels', [_wheel.toJson()]);

      final all = (await repo.allWheels(staffUser)).valueOrNull!;
      final live = (await repo.liveWheels(studentUser)).valueOrNull!;
      final family = (await repo.familyWheels(staffUser, 'fam-1')).valueOrNull!;

      for (final list in [all, live, family]) {
        expect(list, hasLength(1));
        expect(list.single.id, 'w1');
        expect(list.single.familyId, 'fam-1');
        expect(list.single.prizes.single.nameEn, 'Gift');
        expect(list.single.prizes.single.category, 'gift');
        expect(list.single.prizes.single.quantity, 5);
        expect(list.single.prizes.single.weight, 3);
        expect(list.single.isLive, isTrue);
      }
      expect(fake.sent('GET', 'wheel/wheels'), hasLength(1));
      expect(fake.sent('GET', 'wheel/live'), hasLength(1));
      expect(fake.sent('GET', 'wheel/families/fam-1/wheels'), hasLength(1));
    });

    test('listings tolerate a null payload and map failures', () async {
      fake.on('GET', 'wheel/wheels', (_) => FakeApi.jsonBody(null));
      expect((await repo.allWheels(staffUser)).valueOrNull, isEmpty);

      fake.problem('GET', 'wheel/live', 403, 'forbidden');
      expect((await repo.liveWheels(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('GET', 'wheel/families/fam-1/wheels', 404, 'not_found');
      expect((await repo.familyWheels(staffUser, 'fam-1')).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('status', () {
    test('maps an eligible wheel with config, allowance, report and history', () async {
      fake.json('GET', 'wheel/wheels/w1/status', _statusJson());

      final status = (await repo.status(studentUser, 'w1')).valueOrNull!;

      expect(status.wheel.id, 'w1');
      expect(status.eligibility.ok, isTrue);
      expect(status.eligibility.remaining, 2);
      expect(status.eligibility.reasonKey, isNull);
      expect(status.history.single.id, 'sp1');
      expect(status.history.single.campaignId, 'camp-1');
      expect(status.report.total, 4.0);
      expect(status.report.percent, {'p1': 75.0, 'p2': 25.0});
      expect(status.report.errors, isEmpty);
      expect(status.report.warnings, ['wheel.w.lowStock']);
      expect(status.report.valid, isTrue);
      expect(status.config!.familyId, 'fam-1');
      expect(status.config!.regular.freePerDay, 2);
      expect(status.config!.hot.enabled, isFalse);
      expect(status.config!.reset, ResetPolicy.rolling24h);
      expect(status.config!.points.enabled, isTrue);
      expect(status.config!.points.pointsPerSpin, 50);
      expect(status.allowance!.freeTotal, 2);
      expect(status.allowance!.freeLeft, 1);
      expect(status.allowance!.extraLeft, 3);
      expect(status.allowance!.extraBoughtInWindow, 1);
      expect(status.allowance!.nextFreeAt, DateTime.utc(2026, 12, 21));
      expect(status.allowance!.total, 4);
      expect(status.allowance!.canSpin, isTrue);
      expect(status.extraCost, 50);
      expect(status.balance, 120);
      expect(status.buyBlock, isNull);
    });

    test('maps ineligible reasons with args and nextAt and handles missing optional blocks', () async {
      final json = Map<String, Object?>.from(_statusJson(eligible: false))..remove('config');
      // Remove allowance too so both optional blocks are null.
      fake.json('GET', 'wheel/wheels/w1/status', {...json, 'allowance': null});

      final status = (await repo.status(studentUser, 'w1')).valueOrNull!;

      expect(status.eligibility.ok, isFalse);
      expect(status.eligibility.remaining, 0);
      expect(status.eligibility.reasonKey, 'lw.err.noSpins');
      expect(status.eligibility.args, {'days': 1});
      expect(status.eligibility.nextAt, DateTime.utc(2026, 12, 21));
      expect(status.config, isNull);
      expect(status.allowance, isNull);
      expect(status.report.total, 4.0);
      expect(status.report.warnings, ['wheel.w.lowStock']);
      expect(status.extraCost, 50);
      expect(status.balance, 120);
    });

    test('hotWheel reads the hot:{campaignId} status and returns its wheel', () async {
      fake.json('GET', 'wheel/wheels/hot:camp-1/status', _statusJson());

      final wheel = (await repo.hotWheel(studentUser, 'camp-1')).valueOrNull!;

      expect(wheel.id, 'w1');
      expect(wheel.prizes.single.id, 'p1');
      expect(fake.last('GET', 'wheel/wheels/hot:camp-1/status').path, 'wheel/wheels/hot:camp-1/status');
    });

    test('status maps errors', () async {
      fake.problem('GET', 'wheel/wheels/w1/status', 404, 'not_found');
      expect((await repo.status(studentUser, 'w1')).failureOrNull, isA<NotFoundFailure>());

      fake.problem('GET', 'wheel/wheels/hot:camp-1/status', 403, 'forbidden');
      expect((await repo.hotWheel(studentUser, 'camp-1')).failureOrNull, isA<UnauthorizedFailure>());
    });
  });

  group('spinning', () {
    test('spin posts the idempotency key and maps the outcome', () async {
      fake.json('POST', 'wheel/wheels/w1/spin', {
        'spin': _spin.toJson(),
        'prize': _prize.toJson(),
        'segmentIndex': 2,
        'remaining': 1,
        'fallback': false,
      });

      final outcome = (await repo.spin(studentUser, 'w1', 'key-123')).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'wheel/wheels/w1/spin')), {'key': 'key-123'});
      expect(outcome.spin.id, 'sp1');
      expect(outcome.prize.id, 'p1');
      expect(outcome.segmentIndex, 2);
      expect(outcome.remaining, 1);
      expect(outcome.fallback, isFalse);
    });

    test('spin defaults remaining and fallback when the server omits them', () async {
      fake.json('POST', 'wheel/wheels/w1/spin', {
        'spin': _spin.toJson(),
        'prize': _prize.toJson(),
        'segmentIndex': 0,
        'fallback': true,
      });

      final outcome = (await repo.spin(studentUser, 'w1', 'k')).valueOrNull!;

      expect(outcome.remaining, isNull);
      expect(outcome.fallback, isTrue);
    });

    test('buyExtraSpin posts the key and maps the extra spin', () async {
      fake.json('POST', 'wheel/wheels/w1/extra-spins', _extra.toJson());

      final extra = (await repo.buyExtraSpin(studentUser, 'w1', 'buy-1')).valueOrNull!;

      expect(FakeApi.bodyOf(fake.last('POST', 'wheel/wheels/w1/extra-spins')), {'key': 'buy-1'});
      expect(extra.id, 'ex1');
      expect(extra.key, 'k-1');
      expect(extra.points, 50);
      expect(extra.mode, WheelMode.regular);
      expect(extra.status, ExtraStatus.granted);
      expect(extra.unused, isTrue);
      expect(extra.at, DateTime.utc(2026, 12, 19, 11));
    });

    test('collect posts to the spin collect endpoint', () async {
      fake.noContent('POST', 'wheel/spins/sp1/collect');
      expect((await repo.collect(studentUser, 'sp1')).isOk, isTrue);
      expect(fake.sent('POST', 'wheel/spins/sp1/collect'), hasLength(1));
    });

    test('spin errors map per status code', () async {
      fake.problem('POST', 'wheel/wheels/w1/spin', 409, 'conflict');
      expect((await repo.spin(studentUser, 'w1', 'k')).failureOrNull, isA<ValidationFailure>());

      fake.problem('POST', 'wheel/wheels/w1/extra-spins', 400, 'insufficient_points', detail: 'Not enough points');
      expect((await repo.buyExtraSpin(studentUser, 'w1', 'k')).failureOrNull, isA<ValidationFailure>());

      fake.problem('POST', 'wheel/spins/sp1/collect', 404, 'not_found');
      expect((await repo.collect(studentUser, 'sp1')).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('wheel edits and history', () {
    test('saveWheel, archiveWheel and deleteWheel call their endpoints', () async {
      fake.noContent('PUT', 'wheel/wheels/w1');
      fake.noContent('POST', 'wheel/wheels/w1/archive');
      fake.noContent('DELETE', 'wheel/wheels/w1');

      expect((await repo.saveWheel(adminUser, _wheel)).isOk, isTrue);
      final saved = FakeApi.bodyOf(fake.last('PUT', 'wheel/wheels/w1'));
      expect(saved['id'], 'w1');
      expect((saved['prizes'] as List).single['id'], 'p1');

      expect((await repo.archiveWheel(adminUser, 'w1', archived: false)).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'wheel/wheels/w1/archive')), {'archived': false});

      expect((await repo.deleteWheel(adminUser, 'w1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'wheel/wheels/w1'), hasLength(1));
    });

    test('history sends only set filters as yyyy-MM-dd dates and maps spins', () async {
      fake.json('GET', 'wheel/history', [_spin.toJson()]);

      final spins = (await repo.history(
        adminUser,
        SpinFilter(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 19),
          prizeId: 'p1',
          userId: 'u-1',
          gradeId: 'g-1',
          familyId: 'fam-1',
          wheelId: 'w1',
        ),
      )).valueOrNull!;

      expect(spins.single.id, 'sp1');
      expect(fake.last('GET', 'wheel/history').queryParameters, {
        'from': '2026-12-01',
        'to': '2026-12-19',
        'prizeId': 'p1',
        'userId': 'u-1',
        'gradeId': 'g-1',
        'familyId': 'fam-1',
        'wheelId': 'w1',
      });

      fake.routes.clear();
      fake.json('GET', 'wheel/history', const []);
      await repo.history(adminUser, const SpinFilter());
      expect(fake.last('GET', 'wheel/history').queryParameters, isEmpty);
    });

    test('history single digit month and day are zero padded', () async {
      fake.json('GET', 'wheel/history', const []);
      await repo.history(adminUser, SpinFilter(from: DateTime(2026, 1, 5)));
      expect(fake.last('GET', 'wheel/history').queryParameters, {'from': '2026-01-05'});
    });

    test('myHistory maps spin, wheel and campaign names and optional redemption', () async {
      fake.json('GET', 'wheel/me/history', [
        {
          'spin': _spin.toJson(),
          'wheelNameAr': 'عجلة',
          'wheelNameEn': 'Wheel',
          'campaignNameAr': 'حملة',
          'campaignNameEn': 'Campaign',
          'redemption': _redemption.toJson(),
        },
        {
          'spin': _spin.toJson(),
          'wheelNameAr': 'عجلة',
          'wheelNameEn': 'Wheel',
          'redemption': null,
        },
      ]);

      final history = (await repo.myHistory(studentUser)).valueOrNull!;

      expect(history, hasLength(2));
      expect(history.first.spin.id, 'sp1');
      expect(history.first.wheelNameEn, 'Wheel');
      expect(history.first.campaignNameEn, 'Campaign');
      expect(history.first.redemption!.id, 'r1');
      expect(history.first.redemption!.status, RedemptionStatus.pending);
      expect(history.first.redemption!.expiresAt, DateTime.utc(2026, 12, 26, 10));
      expect(history.last.campaignNameEn, isNull);
      expect(history.last.redemption, isNull);
    });
  });

  group('family configuration, redemptions and analytics', () {
    test('familyConfig reads and saveFamilyConfig writes the family scope', () async {
      const config = FamilyWheelConfig(
        familyId: 'fam-1',
        regular: ModeLimit(freePerDay: 3),
        points: PointsSpinRules(enabled: true, pointsPerSpin: 20),
      );
      fake.json('GET', 'wheel/families/fam-1/config', config.toJson());
      fake.noContent('PUT', 'wheel/families/fam-1/config');

      final read = (await repo.familyConfig(staffUser, 'fam-1')).valueOrNull!;
      expect(read.familyId, 'fam-1');
      expect(read.regular.freePerDay, 3);
      expect(read.points.pointsPerSpin, 20);

      expect((await repo.saveFamilyConfig(staffUser, config)).isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'wheel/families/fam-1/config'));
      expect(body['familyId'], 'fam-1');
      expect((body['regular'] as Map)['freePerDay'], 3);
      expect((body['points'] as Map)['pointsPerSpin'], 20);
    });

    test('redemptions list and setRedemption sends the status and note', () async {
      fake.json('GET', 'wheel/families/fam-1/redemptions', [_redemption.toJson()]);
      fake.noContent('PUT', 'wheel/redemptions/r1/status');

      final list = (await repo.redemptions(staffUser, 'fam-1')).valueOrNull!;
      expect(list.single.id, 'r1');
      expect(list.single.prizeNameEn, 'Gift');

      expect((await repo.setRedemption(staffUser, 'r1', RedemptionStatus.approved, note: 'come tomorrow')).isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'wheel/redemptions/r1/status')), {'status': 'approved', 'note': 'come tomorrow'});
    });

    test('familyStats maps counters, maps and ignores unknown redemption keys', () async {
      fake.json('GET', 'wheel/families/fam-1/stats', {
        'totalSpins': 10,
        'uniqueParticipants': 4,
        'freeSpins': 7,
        'pointsSpins': 3,
        'pointsSpent': 150,
        'byPrize': {'p1': 6, 'p2': 4},
        'byCampaign': {'camp-1': 4},
        'redemptions': {'pending': 2, 'redeemed': 1, 'mystery': 9},
        'lowStock': {'w1/p1': 1},
        'inventory': {'w1/p1': 4, 'w1/p2': 20},
      });

      final stats = (await repo.familyStats(staffUser, 'fam-1')).valueOrNull!;

      expect(stats.familyId, 'fam-1');
      expect(stats.totalSpins, 10);
      expect(stats.uniqueParticipants, 4);
      expect(stats.freeSpins, 7);
      expect(stats.pointsSpins, 3);
      expect(stats.pointsSpent, 150);
      expect(stats.byPrize, {'p1': 6, 'p2': 4});
      expect(stats.byCampaign, {'camp-1': 4});
      expect(stats.redemptions, {RedemptionStatus.pending: 2, RedemptionStatus.redeemed: 1});
      expect(stats.redemptions.containsKey(null), isFalse);
      expect(stats.lowStock, {'w1/p1': 1});
      expect(stats.inventory, {'w1/p1': 4, 'w1/p2': 20});
    });

    test('audit and pointsTransactions map their lists', () async {
      fake.json('GET', 'wheel/families/fam-1/audit', [
        {
          'id': 'a1',
          'at': '2026-12-19T09:00:00Z',
          'actorId': 'admin-1',
          'familyId': 'fam-1',
          'action': 'wheel.update',
          'target': 'w1',
          'detail': 'renamed',
        },
      ]);
      fake.json('GET', 'wheel/families/fam-1/points-transactions', [_extra.toJson()]);

      final audit = (await repo.audit(staffUser, 'fam-1')).valueOrNull!;
      expect(audit.single.id, 'a1');
      expect(audit.single.action, 'wheel.update');
      expect(audit.single.target, 'w1');
      expect(audit.single.detail, 'renamed');
      expect(audit.single.at, DateTime.utc(2026, 12, 19, 9));

      final tx = (await repo.pointsTransactions(staffUser, 'fam-1')).valueOrNull!;
      expect(tx.single.id, 'ex1');
      expect(tx.single.points, 50);
    });

    test('family endpoints map server errors', () async {
      fake.problem('GET', 'wheel/families/fam-1/config', 403, 'forbidden');
      expect((await repo.familyConfig(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('PUT', 'wheel/redemptions/r1/status', 400, 'validation_failed');
      expect((await repo.setRedemption(staffUser, 'r1', RedemptionStatus.rejected)).failureOrNull, isA<ValidationFailure>());

      fake.problem('GET', 'wheel/families/fam-1/stats', 404, 'not_found');
      expect((await repo.familyStats(staffUser, 'fam-1')).failureOrNull, isA<NotFoundFailure>());
    });
  });
}
