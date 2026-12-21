import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home/domain/usecases/get_student_home.dart';

class StudentHomeState extends Equatable {
  const StudentHomeState({this.status = LoadStatus.loading, this.data});

  final LoadStatus status;
  final StudentHomeData? data;

  @override
  List<Object?> get props => [status, data];
}

class StudentHomeCubit extends Cubit<StudentHomeState> {
  StudentHomeCubit({required this.studentId, required this._getHome})
    : super(const StudentHomeState());

  final String studentId;
  final GetStudentHome _getHome;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const StudentHomeState());
    final result = await _getHome(studentId);
    if (isClosed) return;
    result.fold(
      onFailure: (_) =>
          emit(const StudentHomeState(status: LoadStatus.failure)),
      onSuccess: (d) =>
          emit(StudentHomeState(status: LoadStatus.success, data: d)),
    );
  }
}
