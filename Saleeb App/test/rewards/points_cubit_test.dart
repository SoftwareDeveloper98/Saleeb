import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/rewards/domain/repositories/rewards_repository.dart';
import 'package:saleeb_app/features/rewards/domain/usecases/rewards_usecases.dart';
import 'package:saleeb_app/features/rewards/presentation/cubit/points_cubit.dart';

class _MockPointsRepository extends Mock implements PointsRepository {}

void main() {
  late _MockPointsRepository repo;

  setUp(() {
    repo = _MockPointsRepository();
  });

  PointsCubit build() => PointsCubit(GetPointsBalance(repo));

  test('starts at zero and unloaded', () {
    final cubit = build();
    addTearDown(cubit.close);
    expect(cubit.state.balance, 0);
    expect(cubit.state.loaded, isFalse);
  });

  test('refresh before start does nothing', () async {
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.refresh();

    verifyNever(() => repo.getBalance(any()));
    expect(cubit.state, const PointsState());
  });

  test('start loads the student balance', () async {
    when(() => repo.getBalance('s-1')).thenAnswer((_) async => const Ok(120));
    final cubit = build();
    addTearDown(cubit.close);
    final seen = <PointsState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.start('s-1');
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, const PointsState(balance: 120, loaded: true));
    expect(seen, [const PointsState(balance: 120, loaded: true)]);
    verify(() => repo.getBalance('s-1')).called(1);
  });

  test('refresh reloads the same student', () async {
    var calls = 0;
    when(() => repo.getBalance('s-1')).thenAnswer(
      (_) async => Ok(calls++ == 0 ? 100 : 175),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.start('s-1');
    expect(cubit.state.balance, 100);

    await cubit.refresh();

    expect(cubit.state, const PointsState(balance: 175, loaded: true));
    verify(() => repo.getBalance('s-1')).called(2);
  });

  test('a failed refresh keeps the last known balance', () async {
    var calls = 0;
    when(() => repo.getBalance('s-1')).thenAnswer(
      (_) async => calls++ == 0
          ? const Ok(100)
          : const Result<int>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.start('s-1');
    final seen = <PointsState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, const PointsState(balance: 100, loaded: true));
    expect(seen, isEmpty);
  });

  test('a failed first load stays unloaded', () async {
    when(() => repo.getBalance('s-1')).thenAnswer(
      (_) async => const Result<int>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.start('s-1');

    expect(cubit.state, const PointsState());
  });

  test('setBalance updates the balance and marks it loaded', () {
    final cubit = build();
    addTearDown(cubit.close);

    cubit.setBalance(250);

    expect(cubit.state, const PointsState(balance: 250, loaded: true));
  });

  test('reset clears the balance and forgets the student', () async {
    when(() => repo.getBalance('s-1')).thenAnswer((_) async => const Ok(80));
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.start('s-1');
    expect(cubit.state.loaded, isTrue);

    cubit.reset();

    expect(cubit.state, const PointsState());
    await cubit.refresh();
    verify(() => repo.getBalance('s-1')).called(1);

    when(() => repo.getBalance('s-2')).thenAnswer((_) async => const Ok(15));
    await cubit.start('s-2');
    expect(cubit.state, const PointsState(balance: 15, loaded: true));
    verify(() => repo.getBalance('s-2')).called(1);
  });

  test('closing while a balance request is in flight emits nothing', () async {
    final gate = Completer<Result<int>>();
    when(() => repo.getBalance('s-1')).thenAnswer((_) => gate.future);
    final cubit = build();
    final seen = <PointsState>[];
    final sub = cubit.stream.listen(seen.add);

    final loading = cubit.start('s-1');
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    gate.complete(const Ok(50));
    await loading;
    await sub.cancel();

    expect(seen, isEmpty);
  });
}
