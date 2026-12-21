import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/usecase/usecase.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';

class RegisterState extends Equatable {
  const RegisterState({
    this.status = FormStatus.initial,
    this.grades = const [],
    this.failure,
    this.user,
  });

  final FormStatus status;
  final List<GradeOption> grades;
  final Failure? failure;
  final AppUser? user;

  RegisterState copyWith({
    FormStatus? status,
    List<GradeOption>? grades,
    Failure? failure,
    AppUser? user,
  }) {
    return RegisterState(
      status: status ?? this.status,
      grades: grades ?? this.grades,
      failure: failure,
      user: user ?? this.user,
    );
  }

  @override
  List<Object?> get props => [status, grades, failure, user];
}

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit({
    required this._register,
    required this._getGrades,
  }) : super(const RegisterState());

  final RegisterStudent _register;
  final GetGrades _getGrades;

  Future<void> loadGrades() async {
    final result = await _getGrades(const NoParams());
    final grades = result.valueOrNull;
    if (grades != null) emit(state.copyWith(grades: grades));
  }

  Future<void> submit({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
  }) async {
    if (state.status.isSubmitting) return;
    emit(state.copyWith(status: FormStatus.submitting));
    final result = await _register(
      RegisterParams(
        fullName: fullName,
        phone: phone,
        password: password,
        gradeId: gradeId,
      ),
    );
    result.fold(
      onFailure: (f) =>
          emit(state.copyWith(status: FormStatus.failure, failure: f)),
      onSuccess: (u) =>
          emit(state.copyWith(status: FormStatus.success, user: u)),
    );
  }
}
