import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaign_cubit.dart';

import '../helpers/test_harness.dart';

class _MockHotCampaignRepository extends Mock implements HotCampaignRepository {}

final _now = DateTime.utc(2026, 12, 19, 10);

const _campaign = HotCampaign(
  id: 'c-1',
  familyId: 'fam-1',
  nameEn: 'Hot Offer',
  lifecycle: HotLifecycle.published,
);

HotWindow _window({int startHour = 10}) => HotWindow(
  DateTime.utc(2026, 12, 19, startHour),
  DateTime.utc(2026, 12, 19, startHour + 1),
);

HotCampaignView _view({
  HotPhase phase = HotPhase.active,
  HotWindow? window,
  bool noWindow = false,
  HotCampaign campaign = _campaign,
}) => HotCampaignView(
  campaign: campaign,
  phase: phase,
  window: noWindow ? null : (window ?? _window()),
  serverTime: _now,
);

void main() {
  late _MockHotCampaignRepository repo;
  late ChangeNotifier changes;

  setUp(() {
    repo = _MockHotCampaignRepository();
    changes = ChangeNotifier();
    when(() => repo.changes).thenReturn(changes);
    when(() => repo.now()).thenAnswer((_) => _now);
    when(() => repo.dispatchDue()).thenAnswer((_) async => 0);
  });

  HotCampaignCubit build() => HotCampaignCubit(repo, studentUser);

  test('starts hidden and unloaded', () {
    final cubit = build();
    addTearDown(cubit.close);
    expect(cubit.state.loaded, isFalse);
    expect(cubit.state.floating.isEmpty, isTrue);
    expect(cubit.now(), _now);
  });

  test('refresh publishes the floating state, tracks one impression and dispatches due notifications', () async {
    final active = _view();
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => Ok(HotFloating(active: active)),
    );
    when(() => repo.track(studentUser, 'c-1', HotEvent.impression)).thenAnswer(
      (_) async {},
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refresh();

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.floating.active, active);
    verify(() => repo.track(studentUser, 'c-1', HotEvent.impression)).called(1);
    verify(() => repo.dispatchDue()).called(1);
  });

  test('the same campaign window is only impressed once', () async {
    final active = _view();
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => Ok(HotFloating(active: active)),
    );
    when(() => repo.track(studentUser, 'c-1', HotEvent.impression)).thenAnswer(
      (_) async {},
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refresh();
    await cubit.refresh();
    await cubit.refresh();

    verify(() => repo.track(studentUser, 'c-1', HotEvent.impression)).called(1);
    verify(() => repo.dispatchDue()).called(3);
  });

  test('a new run of the same campaign counts as a new impression', () async {
    var window = _window(startHour: 10);
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => Ok(HotFloating(active: _view(window: window))),
    );
    when(() => repo.track(studentUser, 'c-1', HotEvent.impression)).thenAnswer(
      (_) async {},
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refresh();
    window = _window(startHour: 12);
    await cubit.refresh();

    verify(() => repo.track(studentUser, 'c-1', HotEvent.impression)).called(2);
  });

  test('a view without a window is never impressed', () async {
    final teaser = _view(phase: HotPhase.scheduled, noWindow: true);
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => Ok(HotFloating(teaser: teaser)),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refresh();

    expect(cubit.state.floating.teaser, teaser);
    verifyNever(
      () => repo.track(studentUser, any(), HotEvent.impression),
    );
  });

  test('a repository failure hides the widget and keeps it loaded', () async {
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => const Result<HotFloating>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refresh();

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.floating.isEmpty, isTrue);
    verifyNever(() => repo.dispatchDue());
    verifyNever(() => repo.track(studentUser, any(), HotEvent.impression));
  });

  test('a later failure clears a previously shown campaign', () async {
    var fail = false;
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => fail
          ? const Result<HotFloating>.err(NetworkFailure())
          : Ok(HotFloating(active: _view())),
    );
    when(() => repo.track(studentUser, any(), HotEvent.impression)).thenAnswer(
      (_) async {},
    );
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.refresh();
    expect(cubit.state.floating.active, isNotNull);

    fail = true;
    await cubit.refresh();

    expect(cubit.state.floating.isEmpty, isTrue);
    expect(cubit.state.loaded, isTrue);
  });

  test('clicked tracks a click event for the campaign', () async {
    when(() => repo.track(studentUser, 'c-1', HotEvent.click)).thenAnswer(
      (_) async {},
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.clicked(_view());

    verify(() => repo.track(studentUser, 'c-1', HotEvent.click)).called(1);
  });

  test('a repository change notification refreshes the widget', () async {
    final teaser = _view(phase: HotPhase.scheduled, noWindow: true);
    var current = HotFloating(active: _view());
    when(() => repo.floatingFor(studentUser)).thenAnswer(
      (_) async => Ok(current),
    );
    when(() => repo.track(studentUser, any(), HotEvent.impression)).thenAnswer(
      (_) async {},
    );
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.refresh();

    current = HotFloating(teaser: teaser);
    changes.notifyListeners();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.floating.teaser, teaser);
    expect(cubit.state.floating.active, isNull);
  });

  test('closing removes the repository listener', () async {
    var calls = 0;
    when(() => repo.floatingFor(studentUser)).thenAnswer((_) async {
      calls++;
      return const Ok(HotFloating());
    });
    final cubit = build();
    await cubit.refresh();
    expect(calls, 1);

    await cubit.close();
    changes.notifyListeners();
    await Future<void>.delayed(Duration.zero);

    expect(calls, 1);
    verify(() => repo.floatingFor(studentUser)).called(1);
  });

  test('a refresh after close is ignored', () async {
    final gate = Completer<Result<HotFloating>>();
    when(() => repo.floatingFor(studentUser)).thenAnswer((_) => gate.future);
    final cubit = build();
    final seen = <HotCampaignState>[];
    final sub = cubit.stream.listen(seen.add);

    final refreshing = cubit.refresh();
    await cubit.close();
    gate.complete(const Ok(HotFloating()));
    await refreshing;
    await sub.cancel();

    expect(seen, isEmpty);
  });

  testWidgets('start refreshes immediately, repeats on the safety interval and stops on close', (tester) async {
    var calls = 0;
    when(() => repo.floatingFor(studentUser)).thenAnswer((_) async {
      calls++;
      return const Ok(HotFloating());
    });
    final cubit = build();

    await cubit.start();
    expect(calls, 1);

    await tester.pump(HotCampaignCubit.safetyRefresh);
    expect(calls, 2);

    await cubit.close();
    await tester.pump(HotCampaignCubit.safetyRefresh * 2);
    expect(calls, 2);
  });

  testWidgets('refresh wakes up at the next change boundary', (tester) async {
    var calls = 0;
    final active = _view(window: _window());
    when(() => repo.floatingFor(studentUser)).thenAnswer((_) async {
      calls++;
      return Ok(
        HotFloating(
          active: active,
          nextChange: _now.add(const Duration(seconds: 2)),
        ),
      );
    });
    when(() => repo.track(studentUser, any(), HotEvent.impression)).thenAnswer(
      (_) async {},
    );
    final cubit = build();

    await cubit.refresh();
    expect(calls, 1);

    await tester.pump(const Duration(seconds: 2, milliseconds: 40));
    expect(calls, 2);

    await cubit.close();
  });
}
