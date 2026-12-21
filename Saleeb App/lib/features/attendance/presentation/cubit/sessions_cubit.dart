import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';

enum LoadStatus { loading, success, failure }

class SessionsState extends Equatable {
  const SessionsState({
    this.status = LoadStatus.loading,
    this.sessions = const [],
  });

  final LoadStatus status;
  final List<AttendanceSession> sessions;

  @override
  List<Object?> get props => [status, sessions];
}

class SessionsCubit extends Cubit<SessionsState> {
  SessionsCubit({required this.servantId, required this._getSessions})
    : super(const SessionsState());

  final String servantId;
  final GetSessions _getSessions;

  Future<void> load() async {
    emit(const SessionsState());
    final result = await _getSessions(servantId);
    if (isClosed) return;
    result.fold(
      onFailure: (Failure _) =>
          emit(const SessionsState(status: LoadStatus.failure)),
      onSuccess: (list) =>
          emit(SessionsState(status: LoadStatus.success, sessions: list)),
    );
  }
}
