import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/utils/form_status.dart';
import 'package:saleeb_app/features/accounts/domain/reset_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/forgot_password_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/login_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/register_cubit.dart';

import '../helpers/fake_repositories.dart';
import '../helpers/test_harness.dart';

class _MockResetRepository extends Mock implements ResetRepository {}

const _password = 'Secret123';
const _phone = '01012345678';

AppUser _renamed(AppUser u) => AppUser(
  id: u.id,
  role: u.role,
  fullName: u.fullName,
  displayName: 'Updated Name',
  phone: u.phone,
  accountId: u.accountId,
  familyId: u.familyId,
  gradeId: u.gradeId,
  classId: u.classId,
);

void main() {
  late FakeAuthRepository auth;

  setUp(() => auth = FakeAuthRepository());

  // ---------------------------------------------------------------- AuthBloc

  group('AuthBloc', () {
    AuthBloc build({Future<void> Function()? onSessionEnding}) => AuthBloc(
      restoreSession: RestoreSession(auth),
      logOut: LogOut(auth),
      refreshUser: RefreshUser(auth),
      onSessionEnding: onSessionEnding,
    );

    test('starts in the unknown state', () {
      final bloc = build();
      addTearDown(bloc.close);
      expect(bloc.state, const AuthState.unknown());
      expect(bloc.state.isAuthenticated, isFalse);
    });

    blocTest<AuthBloc, AuthState>(
      'AuthStarted restores a persisted session',
      build: () {
        auth.restoreHandler = () async => const Ok<AppUser?>(studentUser);
        return build();
      },
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthState.authenticated(studentUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthStarted emits unauthenticated when no session is stored',
      build: () {
        auth.restoreHandler = () async => const Ok<AppUser?>(null);
        return build();
      },
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthStarted emits unauthenticated when restoring the session fails',
      build: () {
        auth.restoreHandler = () async =>
            const Result<AppUser?>.err(NetworkFailure());
        return build();
      },
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthSignedIn marks the user authenticated',
      build: build,
      act: (b) => b.add(const AuthSignedIn(staffUser)),
      expect: () => [const AuthState.authenticated(staffUser)],
    );

    test('AuthUserRefreshed replaces the user with the fresh copy', () async {
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const AuthSignedIn(studentUser));
      await Future<void>.delayed(Duration.zero);

      final fresh = _renamed(studentUser);
      auth.refreshHandler = (_) async => Ok(fresh);
      final next = bloc.stream.first;
      bloc.add(const AuthUserRefreshed());
      expect(await next, AuthState.authenticated(fresh));
      expect(auth.calls, contains('refreshUser:${studentUser.id}'));
    });

    test('AuthUserRefreshed keeps the session when the refresh fails', () async {
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const AuthSignedIn(studentUser));
      await Future<void>.delayed(Duration.zero);

      final seen = <AuthState>[];
      final sub = bloc.stream.listen(seen.add);
      addTearDown(sub.cancel);
      auth.refreshHandler = (_) async =>
          const Result<AppUser>.err(NetworkFailure());
      bloc.add(const AuthUserRefreshed());
      await Future<void>.delayed(Duration.zero);

      expect(seen, isEmpty);
      expect(bloc.state, const AuthState.authenticated(studentUser));
    });

    test('AuthUserRefreshed is a no-op while signed out', () async {
      final bloc = build();
      addTearDown(bloc.close);
      final seen = <AuthState>[];
      final sub = bloc.stream.listen(seen.add);
      addTearDown(sub.cancel);

      bloc.add(const AuthUserRefreshed());
      await Future<void>.delayed(Duration.zero);

      expect(seen, isEmpty);
      expect(auth.calls, isNot(contains(startsWith('refreshUser'))));
    });

    test('AuthLogoutRequested ends the session before logging out', () async {
      final order = <String>[];
      final bloc = build(
        onSessionEnding: () async => order.add('ending'),
      );
      addTearDown(bloc.close);
      auth.logOutHandler = () async {
        order.add('logout');
        return okVoid;
      };
      bloc.add(const AuthSignedIn(studentUser));
      await Future<void>.delayed(Duration.zero);

      final next = bloc.stream.first;
      bloc.add(const AuthLogoutRequested());
      expect(await next, const AuthState.unauthenticated());
      expect(order, ['ending', 'logout']);
    });

    test('AuthLogoutRequested logs out without a session-ending hook', () async {
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const AuthSignedIn(studentUser));
      await Future<void>.delayed(Duration.zero);

      final next = bloc.stream.first;
      bloc.add(const AuthLogoutRequested());
      expect(await next, const AuthState.unauthenticated());
      expect(auth.calls, contains('logOut'));
    });

    test('AuthLogoutRequested clears the session even when logout fails', () async {
      final bloc = build();
      addTearDown(bloc.close);
      auth.logOutHandler = () async =>
          const Result<void>.err(NetworkFailure());
      bloc.add(const AuthSignedIn(studentUser));
      await Future<void>.delayed(Duration.zero);

      final next = bloc.stream.first;
      bloc.add(const AuthLogoutRequested());
      expect(await next, const AuthState.unauthenticated());
    });
  });

  // --------------------------------------------------------------- LoginCubit

  group('LoginCubit', () {
    LoginCubit build() => LoginCubit(logIn: LogIn(auth));

    blocTest<LoginCubit, LoginState>(
      'submits trimmed credentials and emits success with the user',
      build: () {
        auth.logInHandler = (_, _) async => const Ok(studentUser);
        return build();
      },
      act: (c) => c.submit(identifier: '  STU-0001  ', password: _password),
      expect: () => [
        const LoginState(status: FormStatus.submitting),
        const LoginState(status: FormStatus.success, user: studentUser),
      ],
      verify: (_) {
        expect(auth.calls, contains('logIn:STU-0001'));
      },
    );

    blocTest<LoginCubit, LoginState>(
      'rejects empty credentials locally without calling the API',
      build: build,
      act: (c) => c.submit(identifier: '   ', password: _password),
      expect: () => [
        const LoginState(status: FormStatus.submitting),
        const LoginState(
          status: FormStatus.failure,
          failure: EmptyCredentialsFailure(),
        ),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<LoginCubit, LoginState>(
      'maps an invalid password response to a failure state',
      build: () {
        auth.logInHandler = (_, _) async =>
            const Result<AppUser>.err(InvalidCredentialsFailure());
        return build();
      },
      act: (c) => c.submit(identifier: 'STU-0001', password: 'wrong'),
      expect: () => [
        const LoginState(status: FormStatus.submitting),
        const LoginState(
          status: FormStatus.failure,
          failure: InvalidCredentialsFailure(),
        ),
      ],
    );

    test('ignores a second submit while the first is in flight', () async {
      final gate = Completer<Result<AppUser>>();
      auth.logInHandler = (_, _) => gate.future;
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <LoginState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      final first = cubit.submit(identifier: 'STU-0001', password: _password);
      final second = cubit.submit(identifier: 'STU-0001', password: _password);
      gate.complete(const Ok(studentUser));
      await Future.wait([first, second]);
      await Future<void>.delayed(Duration.zero);

      expect(auth.calls.where((c) => c == 'logIn:STU-0001'), hasLength(1));
      expect(seen, [
        const LoginState(status: FormStatus.submitting),
        const LoginState(status: FormStatus.success, user: studentUser),
      ]);
    });
  });

  // ------------------------------------------------------------ RegisterCubit

  group('RegisterCubit', () {
    RegisterCubit build() => RegisterCubit(
      register: RegisterStudent(auth),
      getGrades: GetGrades(auth),
      getFootballTeams: GetFootballTeams(auth),
      getGroups: GetRegistrationGroups(auth),
    );

    const grades = [
      GradeOption(id: 'grade-1', name: 'First'),
      GradeOption(id: 'grade-2', name: 'Second'),
    ];

    const valid = (
      fullName: 'New Test Student Name',
      phone: ' 01012345678 ',
      password: _password,
      gradeId: 'grade-1',
      groupId: 'group-1',
      egyptianFootballTeamId: 'egypt-team-1',
      internationalFootballTeamId: 'international-team-1',
      nationalId: '30101010000001',
      fatherPhone: '01000000002',
      motherPhone: '01000000003',
      confessionFather: 'Father Mark',
      confessionChurch: 'St Mark Church',
      isDeacon: false,
      outsideArea: false,
      whatsAppPhone: null,
      registrationNotes: null,
    );

    blocTest<RegisterCubit, RegisterState>(
      'loadGrades emits the available grades',
      build: () {
        auth.gradesHandler = () async => const Ok(grades);
        return build();
      },
      act: (c) => c.loadGrades(),
      expect: () => [const RegisterState(grades: grades)],
    );

    blocTest<RegisterCubit, RegisterState>(
      'loadGrades keeps the empty list when loading fails',
      build: () {
        auth.gradesHandler = () async =>
            const Result<List<GradeOption>>.err(NetworkFailure());
        return build();
      },
      act: (c) => c.loadGrades(),
      expect: () => <RegisterState>[],
    );

    blocTest<RegisterCubit, RegisterState>(
      'rejects an invalid full name locally',
      build: build,
      act: (c) => c.submit(
        fullName: ' ',
        phone: valid.phone,
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(
          status: FormStatus.failure,
          failure: InvalidNameFailure(),
        ),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<RegisterCubit, RegisterState>(
      'rejects a non-Egyptian phone locally',
      build: build,
      act: (c) => c.submit(
        fullName: valid.fullName,
        phone: '12345',
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(
          status: FormStatus.failure,
          failure: InvalidPhoneFailure(),
        ),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<RegisterCubit, RegisterState>(
      'requires at least one parent or guardian mobile number',
      build: build,
      act: (c) => c.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: '',
        motherPhone: '',
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(
          status: FormStatus.failure,
          failure: MissingParentContactFailure(),
        ),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<RegisterCubit, RegisterState>(
      'rejects a weak password locally',
      build: build,
      act: (c) => c.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: 'short',
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(
          status: FormStatus.failure,
          failure: WeakPasswordFailure(),
        ),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<RegisterCubit, RegisterState>(
      'requires a grade before calling the API',
      build: build,
      act: (c) => c.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: valid.password,
        gradeId: '',
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(
          status: FormStatus.failure,
          failure: MissingGradeFailure(),
        ),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<RegisterCubit, RegisterState>(
      'requires both football choices before calling the API',
      build: build,
      act: (c) => c.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(status: FormStatus.failure, failure: MissingFootballTeamFailure()),
      ],
      verify: (_) => expect(auth.calls, isEmpty),
    );

    blocTest<RegisterCubit, RegisterState>(
      'normalizes the phone and name before registering',
      build: () {
        auth.registerHandler = (name, phone, password, gradeId) async {
          expect(name, 'New Test Student Name');
          expect(phone, _phone);
          expect(password, _password);
          expect(gradeId, 'grade-1');
          return const Ok(RegistrationReceipt(id: 'registration-1', fullName: 'New Test Student Name', nationalId: '30101010000001', status: 'pending'));
        };
        return build();
      },
      act: (c) => c.submit(
        fullName: '  New Test Student Name  ',
        phone: ' $_phone ',
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: '',
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
        egyptianFootballTeamId: valid.egyptianFootballTeamId,
        internationalFootballTeamId: valid.internationalFootballTeamId,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(status: FormStatus.success, receipt: RegistrationReceipt(id: 'registration-1', fullName: 'New Test Student Name', nationalId: '30101010000001', status: 'pending')),
      ],
      verify: (_) => expect(auth.calls, contains('register:$_phone')),
    );

    blocTest<RegisterCubit, RegisterState>(
      'maps a duplicate phone error to a failure state',
      build: () {
        auth.registerHandler = (_, _, _, _) async =>
            const Result<RegistrationReceipt>.err(PhoneAlreadyRegisteredFailure());
        return build();
      },
      act: (c) => c.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
        egyptianFootballTeamId: valid.egyptianFootballTeamId,
        internationalFootballTeamId: valid.internationalFootballTeamId,
      ),
      expect: () => [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(
          status: FormStatus.failure,
          failure: PhoneAlreadyRegisteredFailure(),
        ),
      ],
    );

    test('ignores a second submit while the first is in flight', () async {
      final gate = Completer<Result<RegistrationReceipt>>();
      auth.registerHandler = (_, _, _, _) => gate.future;
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <RegisterState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      final first = cubit.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
        egyptianFootballTeamId: valid.egyptianFootballTeamId,
        internationalFootballTeamId: valid.internationalFootballTeamId,
      );
      final second = cubit.submit(
        fullName: valid.fullName,
        phone: valid.phone,
        password: valid.password,
        gradeId: valid.gradeId,
        groupId: valid.groupId,
        nationalId: valid.nationalId,
        fatherPhone: valid.fatherPhone,
        motherPhone: valid.motherPhone,
        confessionFather: valid.confessionFather,
        confessionChurch: valid.confessionChurch,
        isDeacon: valid.isDeacon,
        outsideArea: valid.outsideArea,
        whatsAppPhone: valid.whatsAppPhone,
        registrationNotes: valid.registrationNotes,
        egyptianFootballTeamId: valid.egyptianFootballTeamId,
        internationalFootballTeamId: valid.internationalFootballTeamId,
      );
      gate.complete(const Ok(RegistrationReceipt(id: 'registration-1', fullName: 'New Test Student Name', nationalId: '30101010000001', status: 'pending')));
      await Future.wait([first, second]);
      await Future<void>.delayed(Duration.zero);

      expect(auth.calls, ['register:$_phone']);
      expect(seen, [
        const RegisterState(status: FormStatus.submitting),
        const RegisterState(status: FormStatus.success, receipt: RegistrationReceipt(id: 'registration-1', fullName: 'New Test Student Name', nationalId: '30101010000001', status: 'pending')),
      ]);
    });
  });

  // ---------------------------------------------------- ForgotPasswordCubit

  group('ForgotPasswordCubit', () {
    late _MockResetRepository resets;

    setUp(() {
      resets = _MockResetRepository();
      when(
        () => resets.submit(
          identifier: any(named: 'identifier'),
          studentMode: any(named: 'studentMode'),
        ),
      ).thenAnswer((_) async => okVoid);
    });

    ForgotPasswordCubit build() => ForgotPasswordCubit(auth, resets);

    test('starts on the student form', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.step, ResetStep.form);
      expect(cubit.state.studentMode, isTrue);
      expect(cubit.state.busy, isFalse);
    });

    test('setMode switches the form and resets previous progress', () async {
      final cubit = build();
      addTearDown(cubit.close);
      cubit.setMode(student: false);
      expect(cubit.state.studentMode, isFalse);
      cubit.setMode(student: true);
      expect(cubit.state.studentMode, isTrue);
      expect(cubit.state.step, ResetStep.form);
    });

    test('submit rejects an empty identifier locally', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.submit('   ');
      expect(cubit.state.failure, const EmptyCredentialsFailure());
      expect(cubit.state.busy, isFalse);
      verifyNever(
        () => resets.submit(
          identifier: any(named: 'identifier'),
          studentMode: any(named: 'studentMode'),
        ),
      );
    });

    test('student submit succeeds without requesting a recovery code', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.submit('  STU-0001  ');
      expect(cubit.state.step, ResetStep.submitted);
      expect(cubit.state.identifier, 'STU-0001');
      expect(cubit.state.demoCode, isNull);
      expect(cubit.state.busy, isFalse);
      verify(() => resets.submit(identifier: 'STU-0001', studentMode: true)).called(1);
      expect(auth.calls, isEmpty);
    });

    test('admin submit forwards the checked identifier and stores the demo code', () async {
      final cubit = build();
      addTearDown(cubit.close);
      cubit.setMode(student: false);
      auth.requestResetHandler = (id) async {
        expect(id, '01000000000');
        return const Ok<String?>('123456');
      };
      await cubit.submit(' 01000000000 ');
      expect(cubit.state.step, ResetStep.submitted);
      expect(cubit.state.identifier, '01000000000');
      expect(cubit.state.demoCode, '123456');
      verify(() => resets.submit(identifier: '01000000000', studentMode: false)).called(1);
      expect(auth.calls, contains('requestPasswordReset:01000000000'));
    });

    test('submit surfaces a repository failure without advancing', () async {
      when(
        () => resets.submit(
          identifier: any(named: 'identifier'),
          studentMode: any(named: 'studentMode'),
        ),
      ).thenAnswer(
        (_) async => const Result<void>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.submit('STU-0001');
      expect(cubit.state.step, ResetStep.form);
      expect(cubit.state.failure, const NetworkFailure());
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.identifier, isEmpty);
    });

    test('submit is ignored while a previous call is busy', () async {
      final gate = Completer<Result<void>>();
      var calls = 0;
      when(
        () => resets.submit(
          identifier: any(named: 'identifier'),
          studentMode: any(named: 'studentMode'),
        ),
      ).thenAnswer((_) {
        calls++;
        return gate.future;
      });
      final cubit = build();
      addTearDown(cubit.close);
      final first = cubit.submit('STU-0001');
      expect(cubit.state.busy, isTrue);
      await cubit.submit('STU-0001');
      gate.complete(okVoid);
      await first;
      expect(calls, 1);
      expect(cubit.state.step, ResetStep.submitted);
    });

    test('openCodeStep and back move between steps', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.submit('STU-0001');
      cubit.openCodeStep();
      expect(cubit.state.step, ResetStep.code);
      cubit.setMode(student: false);
      await cubit.submit('01000000000');
      cubit.back();
      expect(cubit.state.step, ResetStep.form);
      expect(cubit.state.studentMode, isFalse);
      expect(cubit.state.identifier, isEmpty);
      expect(cubit.state.demoCode, isNull);
    });

    test('resetWithCode rejects a mismatched confirmation', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.resetWithCode(
        identifier: 'STU-0001',
        code: '123456',
        password: _password,
        confirm: 'Different123',
      );
      expect(cubit.state.failure, const PasswordMismatchFailure());
      expect(cubit.state.step, ResetStep.form);
      expect(auth.calls, isEmpty);
    });

    test('resetWithCode rejects a weak password', () async {
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.resetWithCode(
        identifier: 'STU-0001',
        code: '123456',
        password: 'weak',
        confirm: 'weak',
      );
      expect(cubit.state.failure, const WeakPasswordFailure());
      expect(cubit.state.step, ResetStep.form);
      expect(auth.calls, isEmpty);
    });

    test('resetWithCode resets the password and reaches done', () async {
      String? seenId;
      String? seenCode;
      String? seenPassword;
      auth.resetPasswordHandler = (id, code, pw) async {
        seenId = id;
        seenCode = code;
        seenPassword = pw;
        return okVoid;
      };
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.resetWithCode(
        identifier: '  STU-0001 ',
        code: '123456',
        password: _password,
        confirm: _password,
      );
      expect(cubit.state.step, ResetStep.done);
      expect(cubit.state.busy, isFalse);
      expect(seenId, 'STU-0001');
      expect(seenCode, '123456');
      expect(seenPassword, _password);
    });

    test('resetWithCode keeps the form and surfaces a bad code', () async {
      auth.resetPasswordHandler = (_, _, _) async =>
          const Result<void>.err(InvalidResetCodeFailure());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.resetWithCode(
        identifier: 'STU-0001',
        code: '000000',
        password: _password,
        confirm: _password,
      );
      expect(cubit.state.step, ResetStep.form);
      expect(cubit.state.failure, const InvalidResetCodeFailure());
      expect(cubit.state.busy, isFalse);
    });
  });
}
