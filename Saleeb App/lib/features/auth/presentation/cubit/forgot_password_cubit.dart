import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/features/accounts/domain/reset_repository.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/domain/repositories/auth_repository.dart';

/// form → submitted (always the same message) → optional admin code → done.
enum ResetStep { form, submitted, code, done }

class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({this.step = ResetStep.form, this.busy = false, this.studentMode = true, this.identifier = '', this.demoCode, this.failure});

  final ResetStep step;
  final bool busy;
  final bool studentMode;
  final String identifier;

  /// Only ever set in demo flavors, where no message is really sent.
  final String? demoCode;
  final Failure? failure;

  ForgotPasswordState copy({ResetStep? step, bool? busy, bool? studentMode, String? identifier, String? demoCode, Failure? failure, bool clearFailure = true}) => ForgotPasswordState(
    step: step ?? this.step,
    busy: busy ?? this.busy,
    studentMode: studentMode ?? this.studentMode,
    identifier: identifier ?? this.identifier,
    demoCode: demoCode ?? this.demoCode,
    failure: clearFailure ? failure : (failure ?? this.failure),
  );

  @override
  List<Object?> get props => [step, busy, studentMode, identifier, demoCode, failure];
}

class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit(this._auth, this._resets) : super(const ForgotPasswordState());

  final AuthRepository _auth;
  final ResetRepository _resets;

  void setMode({required bool student}) => emit(ForgotPasswordState(studentMode: student));

  /// Creates a hierarchy reset request. The answer is identical whether or not
  /// the account exists, so this cannot be used to probe for accounts.
  Future<void> submit(String raw) async {
    if (state.busy) return;
    final id = raw.trim();
    if (id.isEmpty) {
      emit(state.copy(failure: const EmptyCredentialsFailure()));
      return;
    }
    emit(state.copy(busy: true));
    final r = await _resets.submit(identifier: id, studentMode: state.studentMode);
    if (r.failureOrNull != null) {
      emit(state.copy(busy: false, failure: r.failureOrNull));
      return;
    }
    String? code;
    if (!state.studentMode) {
      // Admin accounts have no one above them: recovery is a verified code.
      code = (await _auth.requestPasswordReset(id)).valueOrNull;
    }
    emit(state.copy(busy: false, step: ResetStep.submitted, identifier: id, demoCode: code));
  }

  void openCodeStep() => emit(state.copy(step: ResetStep.code));

  Future<void> resetWithCode({required String identifier, required String code, required String password, required String confirm}) async {
    if (state.busy) return;
    if (password != confirm) {
      emit(state.copy(failure: const PasswordMismatchFailure()));
      return;
    }
    if (!Validators.isValidPassword(password)) {
      emit(state.copy(failure: const WeakPasswordFailure()));
      return;
    }
    emit(state.copy(busy: true));
    final r = await _auth.resetPassword(identifier: identifier.trim(), code: code, newPassword: password);
    r.fold(
      onFailure: (f) => emit(state.copy(busy: false, failure: f)),
      onSuccess: (_) => emit(state.copy(busy: false, step: ResetStep.done)),
    );
  }

  void back() => emit(ForgotPasswordState(studentMode: state.studentMode));
}
