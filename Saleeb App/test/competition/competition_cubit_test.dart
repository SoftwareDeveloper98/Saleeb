import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';
import 'package:saleeb_app/features/competition/presentation/cubit/competition_cubit.dart';

class _MockCompetitionRepository extends Mock
    implements CompetitionRepository {}

Leaderboard _board({int? myRank = 2}) => Leaderboard(
  entries: const [
    LeaderboardEntry(rank: 1, studentId: 'u-2', name: 'Mona', points: 50),
    LeaderboardEntry(
      rank: 2,
      studentId: 'u-1',
      name: 'Ali',
      points: 40,
      isMe: true,
    ),
  ],
  myRank: myRank,
);

void main() {
  late _MockCompetitionRepository repo;

  setUpAll(() => registerFallbackValue(LeaderboardPeriod.week));

  setUp(() {
    repo = _MockCompetitionRepository();
  });

  CompetitionCubit build() =>
      CompetitionCubit(studentId: 'u-1', getLeaderboard: GetLeaderboard(repo));

  test('starts loading the weekly board', () {
    final cubit = build();
    addTearDown(cubit.close);
    expect(cubit.state.status, LoadStatus.loading);
    expect(cubit.state.period, LeaderboardPeriod.week);
    expect(cubit.state.board, isNull);
  });

  test('load requests the current period and publishes the board', () async {
    final week = _board();
    when(
      () => repo.getLeaderboard(
        studentId: 'u-1',
        period: LeaderboardPeriod.week,
      ),
    ).thenAnswer((_) async => Ok(week));
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.status, LoadStatus.success);
    expect(cubit.state.period, LeaderboardPeriod.week);
    expect(cubit.state.board, week);
  });

  test('load with a period switches the board and remembers it', () async {
    final month = _board(myRank: null);
    when(
      () => repo.getLeaderboard(
        studentId: 'u-1',
        period: any(named: 'period'),
      ),
    ).thenAnswer(
      (inv) async => Ok(
        inv.namedArguments[#period] == LeaderboardPeriod.month
            ? month
            : _board(),
      ),
    );
    final cubit = build();
    addTearDown(cubit.close);
    final seen = <CompetitionState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.load(LeaderboardPeriod.month);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.period, LeaderboardPeriod.month);
    expect(cubit.state.board, month);
    expect(seen.first, const CompetitionState(period: LeaderboardPeriod.month));

    await cubit.load();
    verify(
      () => repo.getLeaderboard(
        studentId: 'u-1',
        period: LeaderboardPeriod.month,
      ),
    ).called(2);
    expect(cubit.state.period, LeaderboardPeriod.month);
    expect(cubit.state.board, month);
  });

  test('failure keeps the chosen period and clears the board', () async {
    when(
      () => repo.getLeaderboard(
        studentId: any(named: 'studentId'),
        period: any(named: 'period'),
      ),
    ).thenAnswer((_) async {
      return const Result<Leaderboard>.err(NetworkFailure());
    });
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(LeaderboardPeriod.month);

    expect(cubit.state.status, LoadStatus.failure);
    expect(cubit.state.period, LeaderboardPeriod.month);
    expect(cubit.state.board, isNull);
  });

  blocTest<CompetitionCubit, CompetitionState>(
    'a later load replaces a previously shown board with the new period',
    build: () {
      when(
        () => repo.getLeaderboard(
          studentId: 'u-1',
          period: any(named: 'period'),
        ),
      ).thenAnswer((_) async => Ok(_board()));
      return build();
    },
    act: (c) async {
      await c.load();
      await c.load(LeaderboardPeriod.month);
    },
    expect: () => [
      const CompetitionState(),
      CompetitionState(
        status: LoadStatus.success,
        period: LeaderboardPeriod.week,
        board: _board(),
      ),
      const CompetitionState(period: LeaderboardPeriod.month),
      CompetitionState(
        status: LoadStatus.success,
        period: LeaderboardPeriod.month,
        board: _board(),
      ),
    ],
  );

  test('closing while loading emits nothing', () async {
    final gate = Completer<Result<Leaderboard>>();
    when(
      () => repo.getLeaderboard(
        studentId: any(named: 'studentId'),
        period: any(named: 'period'),
      ),
    ).thenAnswer((_) => gate.future);
    final cubit = build();
    final seen = <CompetitionState>[];
    final sub = cubit.stream.listen(seen.add);

    final loading = cubit.load();
    await cubit.close();
    gate.complete(Ok(_board()));
    await loading;
    await sub.cancel();

    expect(seen, [const CompetitionState()]);
  });
}
