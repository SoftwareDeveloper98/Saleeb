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

class RegisterStudent implements UseCase<RegistrationReceipt, RegisterParams> {
  const RegisterStudent(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<RegistrationReceipt>> call(RegisterParams params) async {
    if (!Validators.isValidFourPartName(params.fullName)) {
      return const Result.err(InvalidNameFailure());
    }
    if (!Validators.isValidNationalId(params.nationalId)) {
      return const Result.err(InvalidNationalIdFailure());
    }
    final phone = Validators.normalizePhone(params.phone);
    if (!Validators.isValidEgyptianMobile(phone) ||
        !Validators.isValidEgyptianMobile(Validators.normalizePhone(params.fatherPhone)) ||
        !Validators.isValidEgyptianMobile(Validators.normalizePhone(params.motherPhone)) ||
        (params.whatsAppPhone?.trim().isNotEmpty == true &&
            !Validators.isValidEgyptianMobile(Validators.normalizePhone(params.whatsAppPhone!)))) {
      return const Result.err(InvalidPhoneFailure());
    }
    if (!Validators.isValidPassword(params.password)) {
      return const Result.err(WeakPasswordFailure());
    }
    if (params.gradeId.isEmpty) {
      return const Result.err(MissingGradeFailure());
    }
    if (params.groupId.isEmpty) {
      return const Result.err(MissingGroupFailure());
    }
    if (params.egyptianFootballTeamId.isEmpty || params.internationalFootballTeamId.isEmpty) {
      return const Result.err(MissingFootballTeamFailure());
    }
    return _repository.register(
      fullName: params.fullName.trim(),
      phone: phone,
      password: params.password,
      gradeId: params.gradeId,
      groupId: params.groupId,
      egyptianFootballTeamId: params.egyptianFootballTeamId,
      internationalFootballTeamId: params.internationalFootballTeamId,
      nationalId: Validators.normalizeDigits(params.nationalId.trim()),
      fatherPhone: Validators.normalizePhone(params.fatherPhone),
      motherPhone: Validators.normalizePhone(params.motherPhone),
      confessionFather: params.confessionFather.trim(),
      confessionChurch: params.confessionChurch.trim(),
      isDeacon: params.isDeacon,
      outsideArea: params.outsideArea,
      whatsAppPhone: params.whatsAppPhone == null || params.whatsAppPhone!.trim().isEmpty
          ? null
          : Validators.normalizePhone(params.whatsAppPhone!),
      registrationNotes: params.registrationNotes?.trim(),
    );
  }
}

class RegisterParams extends Equatable {
  const RegisterParams({
    required this.fullName,
    required this.phone,
    required this.password,
    required this.gradeId,
    required this.groupId,
    required this.egyptianFootballTeamId,
    required this.internationalFootballTeamId,
    required this.nationalId,
    required this.fatherPhone,
    required this.motherPhone,
    required this.confessionFather,
    required this.confessionChurch,
    required this.isDeacon,
    required this.outsideArea,
    this.whatsAppPhone,
    this.registrationNotes,
  });

  final String fullName;
  final String phone;
  final String password;
  final String gradeId;
  final String groupId;
  final String egyptianFootballTeamId;
  final String internationalFootballTeamId;
  final String nationalId;
  final String fatherPhone;
  final String motherPhone;
  final String confessionFather;
  final String confessionChurch;
  final bool isDeacon;
  final bool outsideArea;
  final String? whatsAppPhone;
  final String? registrationNotes;

  @override
  List<Object?> get props => [fullName, phone, password, gradeId, groupId, egyptianFootballTeamId, internationalFootballTeamId, nationalId, fatherPhone, motherPhone, confessionFather, confessionChurch, isDeacon, outsideArea, whatsAppPhone, registrationNotes];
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

class GetRegistrationGroups implements UseCase<List<RegistrationGroup>, String> {
  const GetRegistrationGroups(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<List<RegistrationGroup>>> call(String gradeId) => _repository.getGroups(gradeId);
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
