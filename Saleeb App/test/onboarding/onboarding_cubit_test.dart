import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';
import 'package:saleeb_app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockOnboardingRepository extends Mock implements OnboardingRepository {}

OnboardingConfig _config({int revision = 1, bool enabled = true}) =>
    OnboardingConfig(
      revision: revision,
      pages: [
        OnboardingPageConfig(id: 'p1', enabled: enabled, titleEn: 'Welcome'),
        OnboardingPageConfig(id: 'p2', enabled: enabled, titleEn: 'Next'),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockOnboardingRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockOnboardingRepository();
  });

  Future<OnboardingCubit> build() async =>
      OnboardingCubit(LocalStorage(await SharedPreferences.getInstance()), repo);

  test('starts unloaded with the empty config', () async {
    final cubit = await build();
    addTearDown(cubit.close);
    expect(cubit.state.loaded, isFalse);
    expect(cubit.state.config, OnboardingConfig.empty);
  });

  test('load publishes the enabled configuration', () async {
    final cfg = _config(revision: 3);
    when(() => repo.published()).thenAnswer((_) async => Ok(cfg));
    final cubit = await build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, cfg);
    expect(cubit.state.config.pages.map((p) => p.id), ['p1', 'p2']);
  });

  test('load falls back when the config has no enabled pages', () async {
    when(() => repo.published()).thenAnswer(
      (_) async => Ok(_config(enabled: false)),
    );
    final cubit = await build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, onboardingFallback);
  });

  test('load falls back when the config has no pages at all', () async {
    when(() => repo.published()).thenAnswer(
      (_) async => const Ok(OnboardingConfig(pages: [])),
    );
    final cubit = await build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.config, onboardingFallback);
    expect(cubit.state.loaded, isTrue);
  });

  test('load falls back when the repository fails', () async {
    when(() => repo.published()).thenAnswer(
      (_) async => const Result<OnboardingConfig>.err(NetworkFailure()),
    );
    final cubit = await build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, onboardingFallback);
  });

  test('complete remembers the seen revision for this device', () async {
    final cfg = _config(revision: 7);
    when(() => repo.published()).thenAnswer((_) async => Ok(cfg));
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorage(prefs);
    final cubit = OnboardingCubit(storage, repo);
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.complete();

    expect(storage.onboardingSeen, isTrue);
    expect(storage.onboardingSeenRevision, 7);
  });

  test('closing while the config loads emits nothing', () async {
    final gate = Completer<Result<OnboardingConfig>>();
    when(() => repo.published()).thenAnswer((_) => gate.future);
    final cubit = await build();
    final seen = <OnboardingState>[];
    final sub = cubit.stream.listen(seen.add);

    final loading = cubit.load();
    await cubit.close();
    gate.complete(Ok(_config()));
    await loading;
    await sub.cancel();

    expect(seen, isEmpty);
  });
}
