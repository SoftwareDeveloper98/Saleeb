import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';
import 'package:saleeb_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:saleeb_app/features/profile/domain/usecases/profile_usecases.dart';
import 'package:saleeb_app/features/profile/presentation/cubit/profile_cubit.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

const _profile = StudentProfile(
  id: 's-1',
  fullName: 'Ali Hassan',
  displayName: 'Ali',
  phone: '01000000001',
  gradeName: 'Grade 1',
  className: 'Class A',
  familyName: 'Family',
  churchName: 'Church',
  points: 40,
  achievements: [
    Achievement(
      id: 'a1',
      title: 'First',
      description: 'First achievement',
      icon: 'star',
      unlocked: true,
    ),
    Achievement(
      id: 'a2',
      title: 'Second',
      description: 'Second achievement',
      icon: 'book',
      unlocked: false,
    ),
  ],
  guardian: Guardian(name: 'Guardian', phone: '01000000002', relation: 'Father'),
);

const _update = ProfileUpdate(
  fullName: 'Ali Hassan Updated',
  confessionFather: 'Fr. John',
  talents: ['Choir'],
);

void main() {
  late _MockProfileRepository repo;

  setUp(() {
    repo = _MockProfileRepository();
  });

  group('ProfileCubit', () {
    ProfileCubit build() =>
        ProfileCubit(studentId: 's-1', getProfile: GetStudentProfile(repo));

    test('starts loading without a profile', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.status, LoadStatus.loading);
      expect(cubit.state.profile, isNull);
    });

    test('load publishes the profile for the requested student', () async {
      when(() => repo.getProfile('s-1')).thenAnswer((_) async => const Ok(_profile));
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.profile, _profile);
      expect(cubit.state.profile!.unlockedCount, 1);
      verify(() => repo.getProfile('s-1')).called(1);
    });

    test('load emits loading before the result when not silent', () async {
      final gate = Completer<Result<StudentProfile>>();
      when(() => repo.getProfile('s-1')).thenAnswer((_) => gate.future);
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <ProfileState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      final loading = cubit.load();
      await Future<void>.delayed(Duration.zero);
      expect(seen, [const ProfileState()]);

      gate.complete(const Ok(_profile));
      await loading;
      await Future<void>.delayed(Duration.zero);
      expect(seen.last, const ProfileState(status: LoadStatus.success, profile: _profile));
    });

    test('load failure clears the profile and reports failure', () async {
      when(() => repo.getProfile('s-1')).thenAnswer(
        (_) async => const Result<StudentProfile>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load(silent: true);

      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.profile, isNull);
    });

    test('silent reload keeps the profile visible while loading', () async {
      final gate = Completer<Result<StudentProfile>>();
      var calls = 0;
      when(() => repo.getProfile('s-1')).thenAnswer(
        (_) => calls++ == 0 ? Future.value(const Ok(_profile)) : gate.future,
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final seen = <ProfileState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      final reloading = cubit.load(silent: true);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.profile, _profile);
      expect(seen, isEmpty, reason: 'silent reload must not flash loading');

      gate.complete(const Result<StudentProfile>.err(UnauthorizedFailure()));
      await reloading;
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, LoadStatus.failure);
      expect(seen.single.status, LoadStatus.failure);
    });

    test('closing while loading publishes nothing after close', () async {
      final gate = Completer<Result<StudentProfile>>();
      when(() => repo.getProfile('s-1')).thenAnswer((_) => gate.future);
      final cubit = build();
      final seen = <ProfileState>[];
      final sub = cubit.stream.listen(seen.add);

      final loading = cubit.load(silent: true);
      await cubit.close();
      gate.complete(const Ok(_profile));
      await loading;
      await sub.cancel();

      expect(seen, isEmpty);
    });
  });

  group('EditProfileCubit', () {
    EditProfileCubit build() => EditProfileCubit(
      studentId: 's-1',
      update: UpdateStudentProfile(repo),
    );

    test('starts idle', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.status, FormStatus.initial);
      expect(cubit.state.failure, isNull);
    });

    test('save submits the update and finishes with success', () async {
      final gate = Completer<Result<StudentProfile>>();
      when(() => repo.updateProfile('s-1', _update)).thenAnswer((_) => gate.future);
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <EditProfileState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      final saving = cubit.save(_update);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, FormStatus.submitting);
      expect(seen, [const EditProfileState(status: FormStatus.submitting)]);

      gate.complete(const Ok(_profile));
      await saving;
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, FormStatus.success);
      expect(cubit.state.failure, isNull);
      expect(seen.last, const EditProfileState(status: FormStatus.success));
      verify(() => repo.updateProfile('s-1', _update)).called(1);
    });

    test('save failure exposes the failure', () async {
      when(() => repo.updateProfile('s-1', _update)).thenAnswer(
        (_) async => const Result<StudentProfile>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.save(_update);

      expect(cubit.state.status, FormStatus.failure);
      expect(cubit.state.failure, const NetworkFailure());
    });

    test('a second save while submitting is ignored', () async {
      final gate = Completer<Result<StudentProfile>>();
      when(() => repo.updateProfile('s-1', _update)).thenAnswer((_) => gate.future);
      final cubit = build();
      addTearDown(cubit.close);

      final first = cubit.save(_update);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, FormStatus.submitting);
      await cubit.save(_update);

      gate.complete(const Ok(_profile));
      await first;

      expect(cubit.state.status, FormStatus.success);
      verify(() => repo.updateProfile('s-1', _update)).called(1);
    });

    test('can save again after a failure', () async {
      var calls = 0;
      when(() => repo.updateProfile('s-1', _update)).thenAnswer(
        (_) async => calls++ == 0
            ? const Result<StudentProfile>.err(NetworkFailure())
            : const Ok(_profile),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.save(_update);
      expect(cubit.state.status, FormStatus.failure);

      await cubit.save(_update);
      expect(cubit.state.status, FormStatus.success);
      expect(cubit.state.failure, isNull);
      verify(() => repo.updateProfile('s-1', _update)).called(2);
    });

    test('closing while submitting publishes nothing after close', () async {
      final gate = Completer<Result<StudentProfile>>();
      when(() => repo.updateProfile('s-1', _update)).thenAnswer((_) => gate.future);
      final cubit = build();
      final seen = <EditProfileState>[];
      final sub = cubit.stream.listen(seen.add);

      final saving = cubit.save(_update);
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      gate.complete(const Ok(_profile));
      await saving;
      await sub.cancel();

      expect(seen, [const EditProfileState(status: FormStatus.submitting)]);
    });
  });
}
