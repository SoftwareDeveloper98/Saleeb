import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';

class StudentHistoryState extends Equatable {
  const StudentHistoryState({
    this.status = LoadStatus.loading,
    this.entries = const [],
  });

  final LoadStatus status;
  final List<StudentAttendanceEntry> entries;

  int get attended => entries.where((e) => e.status.countsAsAttended).length;

  /// 0..1 attendance rate.
  double get rate => entries.isEmpty ? 0 : attended / entries.length;

  @override
  List<Object?> get props => [status, entries];
}

class StudentHistoryCubit extends Cubit<StudentHistoryState> {
  StudentHistoryCubit({
    required this.studentId,
    required this._getHistory,
  }) : super(const StudentHistoryState());

  final String studentId;
  final GetStudentHistory _getHistory;

  Future<void> load() async {
    emit(const StudentHistoryState());
    final result = await _getHistory(studentId);
    if (isClosed) return;
    result.fold(
      onFailure: (_) =>
          emit(const StudentHistoryState(status: LoadStatus.failure)),
      onSuccess: (e) =>
          emit(StudentHistoryState(status: LoadStatus.success, entries: e)),
    );
  }
}
