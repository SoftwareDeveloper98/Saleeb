import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';

class LoginState extends Equatable {
  const LoginState({this.status = FormStatus.initial, this.failure, this.user});

  final FormStatus status;
  final Failure? failure;
  final AppUser? user;

  @override
  List<Object?> get props => [status, failure, user];
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({required this._logIn})
    : super(const LoginState());

  final LogIn _logIn;

  Future<void> submit({required String identifier, required String password}) async {
    if (state.status.isSubmitting) return;
    emit(const LoginState(status: FormStatus.submitting));
    final result = await _logIn(LogInParams(identifier: identifier, password: password));
    result.fold(
      onFailure: (f) =>
          emit(LoginState(status: FormStatus.failure, failure: f)),
      onSuccess: (u) => emit(LoginState(status: FormStatus.success, user: u)),
    );
  }
}
