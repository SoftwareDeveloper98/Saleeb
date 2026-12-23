import 'package:flutter/widgets.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';

/// Localized, user-friendly text for an auth [Failure]. Never raw errors.
String authFailureMessage(BuildContext context, Failure failure) {
  final key = switch (failure) {
    EmptyCredentialsFailure() => 'auth.err.empty',
    InvalidPhoneFailure() => 'auth.err.phone',
    MissingParentContactFailure() => 'auth.err.parentContact',
    InvalidNationalIdFailure() => 'auth.err.nationalIdInvalid',
    NationalIdAlreadyRegisteredFailure() => 'auth.err.nationalIdExists',
    WeakPasswordFailure() => 'auth.err.weak',
    InvalidNameFailure() => 'auth.err.name',
    MissingGradeFailure() => 'auth.err.grade',
    MissingGroupFailure() => 'auth.err.group',
    MissingFootballTeamFailure() => 'auth.err.footballTeam',
    InvalidCredentialsFailure() => 'auth.err.credentials',
    PhoneAlreadyRegisteredFailure() => 'auth.err.exists',
    PasswordMismatchFailure() => 'auth.err.mismatch',
    AccountNotFoundFailure() => 'auth.err.noAccount',
    InvalidResetCodeFailure() => 'auth.err.code',
    AccountDisabledFailure() => 'auth.err.disabled',
    RegistrationPendingFailure() => 'auth.err.pendingApproval',
    RegistrationRejectedFailure() => 'auth.err.registrationRejected',
    TooManyAttemptsFailure() => 'auth.err.tooMany',
    WrongCurrentPasswordFailure() => 'auth.err.wrongCurrent',
    SamePasswordFailure() => 'auth.err.samePassword',
    NetworkFailure() => 'state.offlineMsg',
    _ => 'state.errorMsg',
  };
  return context.t(key);
}
