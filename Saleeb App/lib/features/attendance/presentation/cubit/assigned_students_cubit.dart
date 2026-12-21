import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';

class AssignedStudentsState extends Equatable {
  const AssignedStudentsState({
    this.status = LoadStatus.loading,
    this.students = const [],
    this.query = '',
  });

  final LoadStatus status;
  final List<AttendanceStudent> students;
  final String query;

  @override
  List<Object?> get props => [status, students, query];
}

class AssignedStudentsCubit extends Cubit<AssignedStudentsState> {
  AssignedStudentsCubit({
    required this.servantId,
    required this._getStudents,
  }) : super(const AssignedStudentsState());

  final String servantId;
  final GetAssignedStudents _getStudents;

  Future<void> load({String query = ''}) async {
    final result = await _getStudents(servantId: servantId, query: query);
    if (isClosed) return;
    result.fold(
      onFailure: (_) =>
          emit(AssignedStudentsState(status: LoadStatus.failure, query: query)),
      onSuccess: (s) => emit(
        AssignedStudentsState(
          status: LoadStatus.success,
          students: s,
          query: query,
        ),
      ),
    );
  }
}
