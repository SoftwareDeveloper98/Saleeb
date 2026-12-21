import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';

class ServantHomeState extends Equatable {
  const ServantHomeState({
    this.status = LoadStatus.loading,
    this.studentCount = 0,
    this.sessions = const [],
  });

  final LoadStatus status;
  final int studentCount;
  final List<AttendanceSession> sessions;

  /// The open session if any, otherwise the nearest upcoming one.
  AttendanceSession? get activeSession {
    for (final s in sessions) {
      if (s.isOpen) return s;
    }
    final upcoming =
        sessions.where((s) => s.status == SessionStatus.scheduled).toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  AttendanceSession? get lastClosed {
    for (final s in sessions) {
      if (s.status == SessionStatus.closed) return s;
    }
    return null;
  }

  @override
  List<Object?> get props => [status, studentCount, sessions];
}

class ServantHomeCubit extends Cubit<ServantHomeState> {
  ServantHomeCubit({
    required this.servantId,
    required this._getSessions,
    required this._getStudents,
  }) : super(const ServantHomeState());

  final String servantId;
  final GetSessions _getSessions;
  final GetAssignedStudents _getStudents;

  Future<void> load() async {
    final sessions = await _getSessions(servantId);
    final students = await _getStudents(servantId: servantId);
    if (isClosed) return;
    if (sessions.isErr && students.isErr) {
      emit(const ServantHomeState(status: LoadStatus.failure));
      return;
    }
    emit(
      ServantHomeState(
        status: LoadStatus.success,
        studentCount: students.valueOrNull?.length ?? 0,
        sessions: sessions.valueOrNull ?? const [],
      ),
    );
  }
}
