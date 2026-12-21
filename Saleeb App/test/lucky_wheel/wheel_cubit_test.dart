import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_cubit.dart';

import '../helpers/test_harness.dart';

class _MockWheelRepository extends Mock implements WheelRepository {}

LuckyWheel _wheel(
  String id, {
  bool archived = false,
  bool published = true,
  String familyId = 'fam-1',
}) => LuckyWheel(
  id: id,
  familyId: familyId,
  nameAr: 'عجلة',
  nameEn: 'Wheel $id',
  published: published,
  archived: archived,
);

WheelStatus _status(LuckyWheel wheel, {int remaining = 2}) => WheelStatus(
  wheel: wheel,
  eligibility: Eligibility.ok(remaining: remaining),
  history: const [],
  report: const WeightReport(total: 1, percent: {}, errors: [], warnings: []),
);

void main() {
  late _MockWheelRepository repo;

  setUpAll(() => registerFallbackValue(studentUser));

  setUp(() {
    repo = _MockWheelRepository();
  });

  WheelCubit build({bool manager = false}) =>
      WheelCubit(repo, studentUser, manager: manager);

  test('starts loading with default manager flag', () {
    final cubit = build();
    addTearDown(cubit.close);
    expect(cubit.state.manager, isFalse);
    expect(cubit.state.load, WheelLoad.loading);
    expect(cubit.state.wheels, isEmpty);
    expect(cubit.state.selectedId, isNull);
    expect(cubit.state.status, isNull);
    expect(cubit.state.settings, const WheelSettings());
    expect(cubit.repo, same(repo));
  });

  test('manager flag is kept in the state', () {
    final cubit = build(manager: true);
    addTearDown(cubit.close);
    expect(cubit.state.manager, isTrue);
  });

  test('load fetches settings, live wheels and the selected wheel status', () async {
    final w1 = _wheel('w-1');
    final w2 = _wheel('w-2');
    final status = _status(w1);
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings(enabled: false)),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer(
      (_) async => Ok([w1, w2]),
    );
    when(() => repo.status(studentUser, 'w-1')).thenAnswer(
      (_) async => Ok(status),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.load, WheelLoad.ready);
    expect(cubit.state.wheels, [w1, w2]);
    expect(cubit.state.selectedId, 'w-1');
    expect(cubit.state.status, status);
    expect(cubit.state.settings.enabled, isFalse);
    expect(cubit.state.failure, isNull);
    verifyNever(() => repo.allWheels(any()));
  });

  test('manager load shows every non-archived wheel including drafts', () async {
    final live = _wheel('w-1');
    final draft = _wheel('w-2', published: false);
    final archived = _wheel('w-3', archived: true);
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.allWheels(adminUser)).thenAnswer(
      (_) async => Ok([live, draft, archived]),
    );
    when(() => repo.status(adminUser, 'w-1')).thenAnswer(
      (_) async => Ok(_status(live)),
    );
    final cubit = WheelCubit(repo, adminUser, manager: true);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.load, WheelLoad.ready);
    expect(cubit.state.wheels.map((w) => w.id), ['w-1', 'w-2']);
    expect(cubit.state.selectedId, 'w-1');
    expect(cubit.state.manager, isTrue);
    verifyNever(() => repo.liveWheels(any()));
  });

  test('settings failure falls back to defaults and still loads the wheels', () async {
    final w1 = _wheel('w-1');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Result<WheelSettings>.err(NetworkFailure()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer((_) async => Ok([w1]));
    when(() => repo.status(studentUser, 'w-1')).thenAnswer(
      (_) async => Ok(_status(w1)),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.settings, const WheelSettings());
    expect(cubit.state.load, WheelLoad.ready);
    expect(cubit.state.wheels, [w1]);
  });

  test('no live wheels is a ready empty state without a status call', () async {
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.allWheels(adminUser)).thenAnswer(
      (_) async => const Ok([]),
    );
    final cubit = WheelCubit(repo, adminUser, manager: true);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.load, WheelLoad.ready);
    expect(cubit.state.wheels, isEmpty);
    expect(cubit.state.selectedId, isNull);
    expect(cubit.state.manager, isTrue);
    verifyNever(() => repo.liveWheels(any()));
    verifyNever(() => repo.status(any(), any()));
  });

  test('liveWheels failure reports an error with the failure', () async {
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer(
      (_) async => const Result<List<LuckyWheel>>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.load, WheelLoad.error);
    expect(cubit.state.failure, const NetworkFailure());
    verifyNever(() => repo.status(any(), any()));
  });

  test('load with a select id opens that wheel', () async {
    final w1 = _wheel('w-1');
    final w2 = _wheel('w-2');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer(
      (_) async => Ok([w1, w2]),
    );
    when(() => repo.status(studentUser, 'w-2')).thenAnswer(
      (_) async => Ok(_status(w2)),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(select: 'w-2');

    expect(cubit.state.selectedId, 'w-2');
    expect(cubit.state.status?.wheel.id, 'w-2');
    verifyNever(() => repo.status(studentUser, 'w-1'));
  });

  test('a hot campaign wheel replaces the list and is selected', () async {
    final hotId = hotWheelId('c-1');
    final hot = _wheel(hotId, familyId: 'fam-1');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer(
      (_) async => Ok([_wheel('w-1')]),
    );
    when(() => repo.hotWheel(studentUser, hotId)).thenAnswer(
      (_) async => Ok(hot),
    );
    when(() => repo.status(studentUser, hotId)).thenAnswer(
      (_) async => Ok(_status(hot)),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(select: hotId);

    expect(cubit.state.load, WheelLoad.ready);
    expect(cubit.state.wheels, [hot]);
    expect(cubit.state.selectedId, hotId);
    expect(cubit.state.status?.wheel.id, hotId);
    verify(() => repo.hotWheel(studentUser, hotId)).called(1);
  });

  test('a hot wheel that cannot be loaded reports an error', () async {
    final hotId = hotWheelId('c-404');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer(
      (_) async => const Ok([]),
    );
    when(() => repo.hotWheel(studentUser, hotId)).thenAnswer(
      (_) async => const Result<LuckyWheel>.err(NotFoundFailure('campaign')),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(select: hotId);

    expect(cubit.state.load, WheelLoad.error);
    expect(cubit.state.failure, const NotFoundFailure('campaign'));
    verifyNever(() => repo.status(any(), any()));
  });

  test('reload keeps the selected wheel while it is still available', () async {
    final w1 = _wheel('w-1');
    final w2 = _wheel('w-2');
    var wheels = [w1, w2];
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer((_) async => Ok(wheels));
    when(() => repo.status(studentUser, any())).thenAnswer(
      (inv) async => Ok(
        _status(inv.positionalArguments[1] == 'w-2' ? w2 : w1),
      ),
    );
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.choose('w-2');
    expect(cubit.state.selectedId, 'w-2');

    await cubit.load();
    expect(cubit.state.selectedId, 'w-2');

    wheels = [w1];
    await cubit.load();
    expect(cubit.state.selectedId, 'w-1');
  });

  test('choose clears the old status before loading the new one', () async {
    final w1 = _wheel('w-1');
    final w2 = _wheel('w-2');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer(
      (_) async => Ok([w1, w2]),
    );
    when(() => repo.status(studentUser, 'w-1')).thenAnswer(
      (_) async => Ok(_status(w1)),
    );
    final gate = Completer<Result<WheelStatus>>();
    when(() => repo.status(studentUser, 'w-2')).thenAnswer((_) => gate.future);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();

    final seen = <WheelState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    final choosing = cubit.choose('w-2');
    await Future<void>.delayed(Duration.zero);
    expect(seen.first.selectedId, 'w-2');
    expect(seen.first.status, isNull);
    expect(seen.first.wheels, [w1, w2]);
    expect(seen.first.load, WheelLoad.ready);

    gate.complete(Ok(_status(w2)));
    await choosing;
    expect(cubit.state.status?.wheel.id, 'w-2');
    expect(cubit.state.load, WheelLoad.ready);
  });

  test('a status failure moves the cubit to the error state', () async {
    final w1 = _wheel('w-1');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer((_) async => Ok([w1]));
    when(() => repo.status(studentUser, 'w-1')).thenAnswer(
      (_) async => const Result<WheelStatus>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.wheels, [w1]);
    expect(cubit.state.selectedId, 'w-1');
    expect(cubit.state.load, WheelLoad.error);
    expect(cubit.state.failure, const NetworkFailure());
  });

  test('refreshStatus reloads only the selected wheel and is a no-op without one', () async {
    final w1 = _wheel('w-1');
    when(() => repo.settings()).thenAnswer(
      (_) async => const Ok(WheelSettings()),
    );
    when(() => repo.liveWheels(studentUser)).thenAnswer((_) async => Ok([w1]));
    var calls = 0;
    when(() => repo.status(studentUser, 'w-1')).thenAnswer((_) async {
      calls++;
      return Ok(_status(w1, remaining: 3 - calls));
    });
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refreshStatus();
    expect(calls, 0, reason: 'no wheel selected yet');

    await cubit.load();
    expect(cubit.state.status?.eligibility.remaining, 2);

    await cubit.refreshStatus();
    expect(calls, 2);
    expect(cubit.state.status?.eligibility.remaining, 1);
  });
}
