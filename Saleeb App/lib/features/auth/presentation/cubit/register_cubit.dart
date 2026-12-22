import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/usecase/usecase.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';

class RegisterState extends Equatable {
  const RegisterState({
    this.status = FormStatus.initial,
    this.grades = const [],
    this.egyptianTeams = const [],
    this.internationalTeams = const [],
    this.groups = const [],
    this.failure,
    this.receipt,
  });

  final FormStatus status;
  final List<GradeOption> grades;
  final List<FootballTeamOption> egyptianTeams;
  final List<FootballTeamOption> internationalTeams;
  final List<RegistrationGroup> groups;
  final Failure? failure;
  final RegistrationReceipt? receipt;

  RegisterState copyWith({
    FormStatus? status,
    List<GradeOption>? grades,
    List<FootballTeamOption>? egyptianTeams,
    List<FootballTeamOption>? internationalTeams,
    List<RegistrationGroup>? groups,
    Failure? failure,
    RegistrationReceipt? receipt,
  }) {
    return RegisterState(
      status: status ?? this.status,
      grades: grades ?? this.grades,
      egyptianTeams: egyptianTeams ?? this.egyptianTeams,
      internationalTeams: internationalTeams ?? this.internationalTeams,
      groups: groups ?? this.groups,
      failure: failure,
      receipt: receipt ?? this.receipt,
    );
  }

  @override
  List<Object?> get props => [status, grades, egyptianTeams, internationalTeams, groups, failure, receipt];
}

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit({
    required RegisterStudent register,
    required GetGrades getGrades,
    required GetFootballTeams getFootballTeams,
    required GetRegistrationGroups getGroups,
  }) : _register = register,
       _getGrades = getGrades,
       _getFootballTeams = getFootballTeams,
       _getGroups = getGroups,
       super(const RegisterState());

  final RegisterStudent _register;
  final GetGrades _getGrades;
  final GetFootballTeams _getFootballTeams;
  final GetRegistrationGroups _getGroups;

  Future<void> loadGrades() async {
    final result = await _getGrades(const NoParams());
    final grades = result.valueOrNull;
    if (grades != null) emit(state.copyWith(grades: grades));
  }

  Future<void> loadRegistrationOptions() async {
    final gradesFuture = _getGrades(const NoParams());
    final egyptianFuture = _getFootballTeams('egyptian');
    final internationalFuture = _getFootballTeams('international');
    final gradesResult = await gradesFuture;
    final egyptianResult = await egyptianFuture;
    final internationalResult = await internationalFuture;
    emit(state.copyWith(
      grades: gradesResult.valueOrNull ?? state.grades,
      egyptianTeams: egyptianResult.valueOrNull ?? state.egyptianTeams,
      internationalTeams: internationalResult.valueOrNull ?? state.internationalTeams,
    ));
  }

  Future<void> loadGroups(String gradeId) async {
    emit(state.copyWith(groups: const [], status: FormStatus.initial));
    final result = await _getGroups(gradeId);
    final groups = result.valueOrNull;
    if (groups != null) emit(state.copyWith(groups: groups));
  }

  Future<void> submit({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
    required String groupId,
    String egyptianFootballTeamId = '',
    String internationalFootballTeamId = '',
    required String nationalId,
    required String fatherPhone,
    required String motherPhone,
    required String confessionFather,
    required String confessionChurch,
    required bool isDeacon,
    required bool outsideArea,
    String? whatsAppPhone,
    String? registrationNotes,
  }) async {
    if (state.status.isSubmitting) return;
    emit(state.copyWith(status: FormStatus.submitting));
    final result = await _register(
      RegisterParams(
        fullName: fullName,
        phone: phone,
        password: password,
        gradeId: gradeId,
        groupId: groupId,
        egyptianFootballTeamId: egyptianFootballTeamId,
        internationalFootballTeamId: internationalFootballTeamId,
        nationalId: nationalId,
        fatherPhone: fatherPhone,
        motherPhone: motherPhone,
        confessionFather: confessionFather,
        confessionChurch: confessionChurch,
        isDeacon: isDeacon,
        outsideArea: outsideArea,
        whatsAppPhone: whatsAppPhone,
        registrationNotes: registrationNotes,
      ),
    );
    result.fold(
      onFailure: (f) =>
          emit(state.copyWith(status: FormStatus.failure, failure: f)),
      onSuccess: (receipt) =>
          emit(state.copyWith(status: FormStatus.success, receipt: receipt)),
    );
  }
}
