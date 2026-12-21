import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';
import 'package:saleeb_app/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_repositories.dart';
import '../helpers/test_harness.dart';

class _MockOnboardingRepository extends Mock implements OnboardingRepository {}

OnboardingConfig _config({int revision = 1, bool enabled = true}) =>
    OnboardingConfig(
      revision: revision,
      pages: [
        OnboardingPageConfig(id: 'p1', enabled: enabled, titleEn: 'Welcome'),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAuthRepository auth;
  late _MockOnboardingRepository onboarding;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthRepository();
    onboarding = _MockOnboardingRepository();
  });

  Future<LocalStorage> storageWith({bool seen = false, int revision = 1}) async {
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorage(prefs);
    if (seen) await storage.setOnboardingSeen(revision);
    return storage;
  }

  AuthBloc authBloc() => AuthBloc(
    restoreSession: RestoreSession(auth),
    logOut: LogOut(auth),
    refreshUser: RefreshUser(auth),
  );

  test('waits for the session lookup and routes a student to studentHome', () async {
    final gate = Completer<Result<AppUser?>>();
    auth.restoreHandler = () => gate.future;
    final bloc = authBloc();
    addTearDown(bloc.close);
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: await storageWith(),
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthStarted());
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isNull, reason: 'must wait for the session lookup');

    gate.complete(const Ok<AppUser?>(studentUser));
    expect(await next, SplashTarget.studentHome);
    await done;
  });

  test('routes staff users to servantHome', () async {
    final bloc = authBloc();
    addTearDown(bloc.close);
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: await storageWith(),
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthSignedIn(staffUser));
    expect(await next, SplashTarget.servantHome);
    await done;
  });

  test('routes a signed-out first launch to onboarding', () async {
    auth.restoreHandler = () async => const Ok<AppUser?>(null);
    final bloc = authBloc();
    addTearDown(bloc.close);
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: await storageWith(),
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthStarted());
    expect(await next, SplashTarget.onboarding);
    await done;
  });

  test('routes a signed-out returning user to login', () async {
    auth.restoreHandler = () async => const Ok<AppUser?>(null);
    final bloc = authBloc();
    addTearDown(bloc.close);
    final storage = await storageWith(seen: true, revision: 1);
    when(() => onboarding.published()).thenAnswer(
      (_) async => Ok(_config(revision: 1)),
    );
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: storage,
      onboarding: onboarding,
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthStarted());
    expect(await next, SplashTarget.login);
    await done;
  });

  test('shows onboarding again when the published revision is newer', () async {
    auth.restoreHandler = () async => const Ok<AppUser?>(null);
    final bloc = authBloc();
    addTearDown(bloc.close);
    final storage = await storageWith(seen: true, revision: 1);
    when(() => onboarding.published()).thenAnswer(
      (_) async => Ok(_config(revision: 2)),
    );
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: storage,
      onboarding: onboarding,
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthStarted());
    expect(await next, SplashTarget.onboarding);
    await done;
  });

  test('keeps the login route when the onboarding config cannot be read', () async {
    auth.restoreHandler = () async => const Ok<AppUser?>(null);
    final bloc = authBloc();
    addTearDown(bloc.close);
    final storage = await storageWith(seen: true, revision: 1);
    when(() => onboarding.published()).thenAnswer(
      (_) async => const Result<OnboardingConfig>.err(NetworkFailure()),
    );
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: storage,
      onboarding: onboarding,
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthStarted());
    expect(await next, SplashTarget.login);
    await done;
  });

  test('a newer revision never overrides a signed-in user', () async {
    auth.restoreHandler = () async => const Ok<AppUser?>(staffUser);
    final bloc = authBloc();
    addTearDown(bloc.close);
    final storage = await storageWith(seen: true, revision: 1);
    when(() => onboarding.published()).thenAnswer(
      (_) async => Ok(_config(revision: 9, enabled: false)),
    );
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: storage,
      onboarding: onboarding,
      duration: Duration.zero,
    );
    addTearDown(cubit.close);

    final next = cubit.stream.first;
    final done = cubit.start();
    bloc.add(const AuthStarted());
    expect(await next, SplashTarget.servantHome);
    await done;
  });

  test('closing before the session resolves emits nothing', () async {
    final gate = Completer<Result<AppUser?>>();
    auth.restoreHandler = () => gate.future;
    final bloc = authBloc();
    addTearDown(bloc.close);
    final cubit = SplashCubit(
      authBloc: bloc,
      storage: await storageWith(),
      duration: Duration.zero,
    );
    final seen = <SplashTarget?>[];
    final sub = cubit.stream.listen(seen.add);

    final done = cubit.start();
    bloc.add(const AuthStarted());
    await Future<void>.delayed(Duration.zero);
    await cubit.close();
    gate.complete(const Ok<AppUser?>(studentUser));
    await done;
    await sub.cancel();

    expect(seen, isEmpty);
  });
}
