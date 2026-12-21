import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/competition/data/remote_competition_repository.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  test('leaderboard maps rows, marks the viewer and reads my rank', () async {
    final repo = RemoteCompetitionRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/gamification/leaderboard', {
      'rows': [
        {'rank': 1, 'studentId': 's1', 'name': 'Mina', 'points': 120, 'avatar': '/a.png'},
        {'rank': 2, 'studentId': studentUser.id, 'name': 'Student One', 'points': 90, 'avatar': null},
        {'rank': 3, 'studentId': 's3', 'name': 'John', 'points': 60},
      ],
      'me': {'rank': 2, 'studentId': studentUser.id, 'name': 'Student One', 'points': 90},
    });

    final board = (await repo.getLeaderboard(studentId: studentUser.id, period: LeaderboardPeriod.week)).valueOrNull!;

    expect(fake.last('GET', 'families/fam-1/gamification/leaderboard').queryParameters, {'period': 'week', 'limit': 50});
    expect(board.entries.map((e) => e.rank), [1, 2, 3]);
    expect(board.entries.map((e) => e.studentId), ['s1', studentUser.id, 's3']);
    expect(board.entries.map((e) => e.name), ['Mina', 'Student One', 'John']);
    expect(board.entries.map((e) => e.points), [120, 90, 60]);
    expect(board.entries.first.avatar, '/a.png');
    expect(board.entries.last.avatar, isNull);
    expect(board.entries.map((e) => e.isMe), [false, true, false]);
    expect(board.myRank, 2);

    fake.routes.clear();
    fake.json('GET', 'families/fam-1/gamification/leaderboard', {
      'rows': [
        {'rank': 1, 'studentId': 's1', 'name': 'Mina', 'points': 120},
      ],
    });
    final monthly = (await repo.getLeaderboard(studentId: studentUser.id, period: LeaderboardPeriod.month)).valueOrNull!;
    expect(fake.last('GET', 'families/fam-1/gamification/leaderboard').queryParameters, {'period': 'month', 'limit': 50});
    expect(monthly.myRank, isNull);
    expect(monthly.entries, hasLength(1));
    expect(monthly.entries.single.isMe, isFalse);
  });

  test('leaderboard without a family fails locally with NotFound', () async {
    final repo = RemoteCompetitionRepository(testDio(fake), () => null);
    final r = await repo.getLeaderboard(studentId: studentUser.id, period: LeaderboardPeriod.week);
    expect(r.failureOrNull, const NotFoundFailure('family'));
    expect(fake.requests, isEmpty);

    final emptyRepo = RemoteCompetitionRepository(testDio(fake), () => '');
    // An empty string is not null: it is sent as-is (the server answers 404).
    fake.problem('GET', 'families//gamification/leaderboard', 404, 'not_found');
    expect((await emptyRepo.getLeaderboard(studentId: 's1', period: LeaderboardPeriod.week)).failureOrNull, isA<NotFoundFailure>());
  });

  test('leaderboard handles empty rows and maps failures', () async {
    final repo = RemoteCompetitionRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/gamification/leaderboard', {'rows': [], 'me': null});
    final empty = (await repo.getLeaderboard(studentId: 's1', period: LeaderboardPeriod.month)).valueOrNull!;
    expect(empty.entries, isEmpty);
    expect(empty.myRank, isNull);

    fake.routes.clear();
    fake.problem('GET', 'families/fam-1/gamification/leaderboard', 403, 'forbidden');
    expect((await repo.getLeaderboard(studentId: 's1', period: LeaderboardPeriod.week)).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'families/fam-1/gamification/leaderboard', 500, 'server_error');
    expect((await repo.getLeaderboard(studentId: 's1', period: LeaderboardPeriod.week)).failureOrNull, isA<UnexpectedFailure>());
  });

  test('GetLeaderboard forwards to the repository', () async {
    final repo = RemoteCompetitionRepository(testDio(fake), () => 'fam-1');
    fake.json('GET', 'families/fam-1/gamification/leaderboard', {'rows': [], 'me': {'rank': 4}});
    final result = await GetLeaderboard(repo)(studentId: 's1', period: LeaderboardPeriod.week);
    expect(result.valueOrNull!.myRank, 4);
  });
}
