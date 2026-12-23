import 'package:saleeb_app/core/error/failures.dart';

sealed class AuthFailure extends Failure {
  const AuthFailure();
}

final class EmptyCredentialsFailure extends AuthFailure {
  const EmptyCredentialsFailure();
}

final class InvalidPhoneFailure extends AuthFailure {
  const InvalidPhoneFailure();
}

final class MissingParentContactFailure extends AuthFailure {
  const MissingParentContactFailure();
}

final class InvalidNationalIdFailure extends AuthFailure {
  const InvalidNationalIdFailure();
}

final class NationalIdAlreadyRegisteredFailure extends AuthFailure {
  const NationalIdAlreadyRegisteredFailure();
}

final class WeakPasswordFailure extends AuthFailure {
  const WeakPasswordFailure();
}

final class InvalidNameFailure extends AuthFailure {
  const InvalidNameFailure();
}

final class MissingGradeFailure extends AuthFailure {
  const MissingGradeFailure();
}

final class MissingGroupFailure extends AuthFailure {
  const MissingGroupFailure();
}

final class MissingFootballTeamFailure extends AuthFailure {
  const MissingFootballTeamFailure();
}

final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure();
}

final class PhoneAlreadyRegisteredFailure extends AuthFailure {
  const PhoneAlreadyRegisteredFailure();
}

final class PasswordMismatchFailure extends AuthFailure {
  const PasswordMismatchFailure();
}

final class AccountNotFoundFailure extends AuthFailure {
  const AccountNotFoundFailure();
}

final class InvalidResetCodeFailure extends AuthFailure {
  const InvalidResetCodeFailure();
}

final class RegistrationPendingFailure extends AuthFailure {
  const RegistrationPendingFailure();
}

final class RegistrationRejectedFailure extends AuthFailure {
  const RegistrationRejectedFailure();
}

final class AccountDisabledFailure extends AuthFailure {
  const AccountDisabledFailure();
}

final class TooManyAttemptsFailure extends AuthFailure {
  const TooManyAttemptsFailure();
}

final class WrongCurrentPasswordFailure extends AuthFailure {
  const WrongCurrentPasswordFailure();
}

final class SamePasswordFailure extends AuthFailure {
  const SamePasswordFailure();
}
