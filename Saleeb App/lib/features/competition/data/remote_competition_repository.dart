import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';

/// Leaderboard from `GET families/{f}/gamification/leaderboard` (ranks and
/// ties are computed by the server).
class RemoteCompetitionRepository implements CompetitionRepository {
  RemoteCompetitionRepository(this._dio, this._familyId);

  final Dio _dio;
  final String? Function() _familyId;

  @override
  Future<Result<Leaderboard>> getLeaderboard({required String studentId, required LeaderboardPeriod period}) async {
    final fam = _familyId();
    if (fam == null) return const Result.err(NotFoundFailure('family'));
    try {
      final d = (await _dio.get<Map<String, dynamic>>(
        'families/$fam/gamification/leaderboard',
        queryParameters: {'period': period == LeaderboardPeriod.week ? 'week' : 'month', 'limit': 50},
      )).data!;
      final me = (d['me'] as Map?)?.cast<String, dynamic>();
      return Result.ok(Leaderboard(
        entries: [
          for (final r in (d['rows'] as List? ?? const []).cast<Map>())
            LeaderboardEntry(
              rank: (r['rank'] as num).toInt(),
              studentId: '${r['studentId']}',
              name: '${r['name']}',
              points: (r['points'] as num).toInt(),
              avatar: r['avatar'] as String?,
              isMe: '${r['studentId']}' == studentId,
            ),
        ],
        myRank: (me?['rank'] as num?)?.toInt(),
      ));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
