import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/usecase/usecase.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/legal/domain/entities/legal_document.dart';
import 'package:saleeb_app/features/legal/domain/repositories/legal_repository.dart';

class RegisterState extends Equatable {
  const RegisterState({
    this.status = FormStatus.initial,
    this.grades = const [],
    this.egyptianTeams = const [],
    this.internationalTeams = const [],
    this.groups = const [],
    this.legalDocuments = const [],
    this.failure,
    this.receipt,
  });

  final FormStatus status;
  final List<GradeOption> grades;
  final List<FootballTeamOption> egyptianTeams;
  final List<FootballTeamOption> internationalTeams;
  final List<RegistrationGroup> groups;
  final List<LegalDocument> legalDocuments;
  final Failure? failure;
  final RegistrationReceipt? receipt;

  /// Version of the legal documents shown to the applicant for acceptance.
  String get legalVersion => legalDocuments.isEmpty
      ? LegalDocument.currentVersion
      : legalDocuments.first.version;

  RegisterState copyWith({
    FormStatus? status,
    List<GradeOption>? grades,
    List<FootballTeamOption>? egyptianTeams,
    List<FootballTeamOption>? internationalTeams,
    List<RegistrationGroup>? groups,
    List<LegalDocument>? legalDocuments,
    Failure? failure,
    RegistrationReceipt? receipt,
  }) {
    return RegisterState(
      status: status ?? this.status,
      grades: grades ?? this.grades,
      egyptianTeams: egyptianTeams ?? this.egyptianTeams,
      internationalTeams: internationalTeams ?? this.internationalTeams,
      groups: groups ?? this.groups,
      legalDocuments: legalDocuments ?? this.legalDocuments,
      failure: failure,
      receipt: receipt ?? this.receipt,
    );
  }

  @override
  List<Object?> get props => [status, grades, egyptianTeams, internationalTeams, groups, legalDocuments, failure, receipt];
}

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit({
    required this._register,
    required this._getGrades,
    required this._getFootballTeams,
    required this._getGroups,
    this._legalRepository,
  }) : super(const RegisterState());

  final RegisterStudent _register;
  final GetGrades _getGrades;
  final GetFootballTeams _getFootballTeams;
  final GetRegistrationGroups _getGroups;
  final LegalRepository? _legalRepository;

  Future<void> loadGrades() async {
    final result = await _getGrades(const NoParams());
    final grades = result.valueOrNull;
    if (grades != null) emit(state.copyWith(grades: grades));
  }

  Future<void> loadRegistrationOptions() async {
    final gradesFuture = _getGrades(const NoParams());
    final egyptianFuture = _getFootballTeams('egyptian');
    final internationalFuture = _getFootballTeams('international');
    final legalFuture = _legalRepository?.documents();
    final gradesResult = await gradesFuture;
    final egyptianResult = await egyptianFuture;
    final internationalResult = await internationalFuture;
    final legalResult = legalFuture == null ? null : await legalFuture;
    emit(state.copyWith(
      grades: gradesResult.valueOrNull ?? state.grades,
      egyptianTeams: egyptianResult.valueOrNull ?? state.egyptianTeams,
      internationalTeams: internationalResult.valueOrNull ?? state.internationalTeams,
      legalDocuments: legalResult?.valueOrNull ?? state.legalDocuments,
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
    String? acceptedLegalVersion,
    String? birthDate,
    String? guardianName,
    String? guardianPhone,
    bool? guardianConsent,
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
        acceptedLegalVersion: acceptedLegalVersion,
        birthDate: birthDate,
        guardianName: guardianName,
        guardianPhone: guardianPhone,
        guardianConsent: guardianConsent,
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
