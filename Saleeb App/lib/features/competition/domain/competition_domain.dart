import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';

enum LeaderboardPeriod {
  week,
  month;

  String get label => tr('competition.period.$name');
}

class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.rank,
    required this.studentId,
    required this.name,
    required this.points,
    this.avatar,
    this.isMe = false,
  });

  final int rank;
  final String studentId;
  final String name;
  final int points;
  final String? avatar;
  final bool isMe;

  @override
  List<Object?> get props => [rank, studentId, name, points, avatar, isMe];
}

class Leaderboard extends Equatable {
  const Leaderboard({required this.entries, required this.myRank});

  final List<LeaderboardEntry> entries;

  /// `null` when the student is not ranked yet.
  final int? myRank;

  @override
  List<Object?> get props => [entries, myRank];
}

abstract interface class CompetitionRepository {
  Future<Result<Leaderboard>> getLeaderboard({
    required String studentId,
    required LeaderboardPeriod period,
  });
}

class GetLeaderboard {
  const GetLeaderboard(this._repo);

  final CompetitionRepository _repo;

  Future<Result<Leaderboard>> call({
    required String studentId,
    required LeaderboardPeriod period,
  }) => _repo.getLeaderboard(studentId: studentId, period: period);
}
