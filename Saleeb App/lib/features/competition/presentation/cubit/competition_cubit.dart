import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';

class CompetitionState extends Equatable {
  const CompetitionState({
    this.status = LoadStatus.loading,
    this.period = LeaderboardPeriod.week,
    this.board,
  });

  final LoadStatus status;
  final LeaderboardPeriod period;
  final Leaderboard? board;

  @override
  List<Object?> get props => [status, period, board];
}

class CompetitionCubit extends Cubit<CompetitionState> {
  CompetitionCubit({
    required this.studentId,
    required GetLeaderboard getLeaderboard,
  }) : _get = getLeaderboard,
       super(const CompetitionState());

  final String studentId;
  final GetLeaderboard _get;

  Future<void> load([LeaderboardPeriod? period]) async {
    final p = period ?? state.period;
    emit(CompetitionState(period: p));
    final result = await _get(studentId: studentId, period: p);
    if (isClosed) return;
    result.fold(
      onFailure: (_) =>
          emit(CompetitionState(status: LoadStatus.failure, period: p)),
      onSuccess: (b) => emit(
        CompetitionState(status: LoadStatus.success, period: p, board: b),
      ),
    );
  }
}
