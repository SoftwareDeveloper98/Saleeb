import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/usecase/usecase.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/domain/repositories/auth_repository.dart';

class RestoreSession implements UseCase<AppUser?, NoParams> {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AppUser?>> call(NoParams params) =>
      _repository.restoreSession();
}

class LogIn implements UseCase<AppUser, LogInParams> {
  const LogIn(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AppUser>> call(LogInParams params) async {
    final identifier = params.identifier.trim();
    if (identifier.isEmpty || params.password.isEmpty) {
      return const Result.err(EmptyCredentialsFailure());
    }
    return _repository.logIn(identifier: identifier, password: params.password);
  }
}

class LogInParams extends Equatable {
  const LogInParams({required this.identifier, required this.password});

  /// The 14-digit National ID; phone, email, username, and account codes are not accepted.
  final String identifier;
  final String password;

  @override
  List<Object?> get props => [identifier, password];
}

class RegisterStudent implements UseCase<AppUser, RegisterParams> {
  const RegisterStudent(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AppUser>> call(RegisterParams params) async {
    if (!Validators.isValidFullName(params.fullName)) {
      return const Result.err(InvalidNameFailure());
    }
    final phone = Validators.normalizePhone(params.phone);
    if (!Validators.isValidEgyptianMobile(phone)) {
      return const Result.err(InvalidPhoneFailure());
    }
    if (!Validators.isValidPassword(params.password)) {
      return const Result.err(WeakPasswordFailure());
    }
    if (params.gradeId.isEmpty) {
      return const Result.err(MissingGradeFailure());
    }
    if (params.egyptianFootballTeamId.isEmpty || params.internationalFootballTeamId.isEmpty) {
      return const Result.err(MissingFootballTeamFailure());
    }
    return _repository.register(
      fullName: params.fullName.trim(),
      phone: phone,
      password: params.password,
      gradeId: params.gradeId,
      egyptianFootballTeamId: params.egyptianFootballTeamId,
      internationalFootballTeamId: params.internationalFootballTeamId,
    );
  }
}

class RegisterParams extends Equatable {
  const RegisterParams({
    required this.fullName,
    required this.phone,
    required this.password,
    required this.gradeId,
    required this.egyptianFootballTeamId,
    required this.internationalFootballTeamId,
  });

  final String fullName;
  final String phone;
  final String password;
  final String gradeId;
  final String egyptianFootballTeamId;
  final String internationalFootballTeamId;

  @override
  List<Object?> get props => [fullName, phone, password, gradeId, egyptianFootballTeamId, internationalFootballTeamId];
}

class LogOut implements UseCase<void, NoParams> {
  const LogOut(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.logOut();
}

class GetGrades implements UseCase<List<GradeOption>, NoParams> {
  const GetGrades(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<List<GradeOption>>> call(NoParams params) =>
      _repository.getGrades();
}

class GetFootballTeams implements UseCase<List<FootballTeamOption>, String> {
  const GetFootballTeams(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<List<FootballTeamOption>>> call(String category) => _repository.getFootballTeams(category);
}

class RefreshUser implements UseCase<AppUser, String> {
  const RefreshUser(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AppUser>> call(String userId) =>
      _repository.refreshUser(userId);
}

class ChangePassword implements UseCase<void, ChangePasswordParams> {
  const ChangePassword(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(ChangePasswordParams params) async {
    if (!Validators.isValidPassword(params.next)) return const Result.err(WeakPasswordFailure());
    if (params.next != params.confirm) return const Result.err(PasswordMismatchFailure());
    if (params.next == params.current) return const Result.err(SamePasswordFailure());
    return _repository.changePassword(userId: params.userId, currentPassword: params.current, newPassword: params.next);
  }
}

class ChangePasswordParams extends Equatable {
  const ChangePasswordParams({required this.userId, required this.current, required this.next, required this.confirm});

  final String userId;
  final String current;
  final String next;
  final String confirm;

  @override
  List<Object?> get props => [userId, current, next, confirm];
}
