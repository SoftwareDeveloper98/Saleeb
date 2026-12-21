import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';
import 'package:saleeb_app/features/profile/domain/usecases/profile_usecases.dart';

class ProfileState extends Equatable {
  const ProfileState({this.status = LoadStatus.loading, this.profile});

  final LoadStatus status;
  final StudentProfile? profile;

  @override
  List<Object?> get props => [status, profile];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required this.studentId, required this._getProfile})
    : super(const ProfileState());

  final String studentId;
  final GetStudentProfile _getProfile;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const ProfileState());
    final result = await _getProfile(studentId);
    if (isClosed) return;
    result.fold(
      onFailure: (_) => emit(const ProfileState(status: LoadStatus.failure)),
      onSuccess: (p) =>
          emit(ProfileState(status: LoadStatus.success, profile: p)),
    );
  }
}

class EditProfileState extends Equatable {
  const EditProfileState({this.status = FormStatus.initial, this.failure});

  final FormStatus status;
  final Failure? failure;

  @override
  List<Object?> get props => [status, failure];
}

class EditProfileCubit extends Cubit<EditProfileState> {
  EditProfileCubit({
    required this.studentId,
    required this._update,
  }) : super(const EditProfileState());

  final String studentId;
  final UpdateStudentProfile _update;

  Future<void> save(ProfileUpdate update) async {
    if (state.status.isSubmitting) return;
    emit(const EditProfileState(status: FormStatus.submitting));
    final result = await _update(studentId, update);
    if (isClosed) return;
    result.fold(
      onFailure: (f) =>
          emit(EditProfileState(status: FormStatus.failure, failure: f)),
      onSuccess: (_) =>
          emit(const EditProfileState(status: FormStatus.success)),
    );
  }
}
