import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/home_config/presentation/home_config_cubit.dart';

import '../helpers/test_harness.dart';

class _MockHomeConfigRepository extends Mock implements HomeConfigRepository {}

HomeConfig _config(String sectionId) => HomeConfig([
  HomeSection(id: sectionId, type: HomeSectionType.verse),
]);

void main() {
  late _MockHomeConfigRepository repo;

  setUp(() {
    repo = _MockHomeConfigRepository();
  });

  HomeConfigCubit build() => HomeConfigCubit(repo);

  test('starts unloaded with the empty layout', () {
    final cubit = build();
    addTearDown(cubit.close);
    expect(cubit.state.loaded, isFalse);
    expect(cubit.state.config, HomeConfig.empty);
    expect(cubit.state.userId, isNull);
    expect(cubit.state.familyId, isNull);
  });

  test('load publishes the student family layout', () async {
    final cfg = _config('verse');
    when(
      () => repo.published(studentUser, familyId: null),
    ).thenAnswer((_) async => Ok(cfg));
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(studentUser);

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, cfg);
    expect(cubit.state.userId, studentUser.id);
    expect(cubit.state.familyId, 'fam-1');
    verify(
      () => repo.published(studentUser, familyId: null),
    ).called(1);
  });

  test('load falls back to the shipped layout when the repository fails', () async {
    when(
      () => repo.published(studentUser, familyId: null),
    ).thenAnswer(
      (_) async => const Result<HomeConfig>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(studentUser);

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, homeFallbackConfig);
    expect(cubit.state.userId, studentUser.id);
  });

  test('load falls back when the published layout has no sections', () async {
    when(
      () => repo.published(studentUser, familyId: null),
    ).thenAnswer((_) async => const Ok(HomeConfig.empty));
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(studentUser);

    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, homeFallbackConfig);
  });

  test('admin can preview another family layout', () async {
    final preview = _config('welcome');
    when(
      () => repo.published(adminUser, familyId: 'fam-2'),
    ).thenAnswer((_) async => Ok(preview));
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(adminUser, previewFamilyId: 'fam-2');

    expect(cubit.state.config, preview);
    expect(cubit.state.familyId, 'fam-2');
    expect(cubit.state.userId, adminUser.id);
  });

  test('switching account clears the previous layout immediately', () async {
    final first = _config('first');
    final second = _config('second');
    final gate = Completer<Result<HomeConfig>>();
    when(() => repo.published(studentUser, familyId: null))
        .thenAnswer((_) async => Ok(first));
    when(
      () => repo.published(otherStudentUser, familyId: null),
    ).thenAnswer((_) => gate.future);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load(studentUser);
    expect(cubit.state.config, first);

    final seen = <HomeConfigState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    final loading = cubit.load(otherStudentUser);
    expect(cubit.state, const HomeConfigState());
    gate.complete(Ok(second));
    await loading;
    await Future<void>.delayed(Duration.zero);

    expect(seen.first, const HomeConfigState());
    expect(cubit.state.config, second);
    expect(cubit.state.userId, otherStudentUser.id);
  });

  test('refreshing the same account keeps the layout visible while reloading', () async {
    final cfg = _config('verse');
    final gate = Completer<Result<HomeConfig>>();
    var calls = 0;
    when(() => repo.published(studentUser, familyId: null))
        .thenAnswer((_) => calls++ == 0 ? Future.value(Ok(cfg)) : gate.future);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load(studentUser);

    final refreshing = cubit.refresh();
    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.config, cfg);

    gate.complete(Ok(_config('updated')));
    await refreshing;
    expect(cubit.state.config.sections.single.id, 'updated');
    expect(calls, 2);
  });

  test('refresh remembers the previewed family', () async {
    when(() => repo.published(adminUser, familyId: 'fam-2'))
        .thenAnswer((_) async => Ok(_config('preview')));
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load(adminUser, previewFamilyId: 'fam-2');

    await cubit.refresh();

    verify(() => repo.published(adminUser, familyId: 'fam-2')).called(2);
    expect(cubit.state.familyId, 'fam-2');
  });

  test('refresh before load does nothing', () async {
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.refresh();
    verifyNever(() => repo.published(studentUser, familyId: null));
    expect(cubit.state.loaded, isFalse);
  });

  test('clear forgets the account and resets the state', () async {
    when(() => repo.published(studentUser, familyId: null))
        .thenAnswer((_) async => Ok(_config('verse')));
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load(studentUser);

    cubit.clear();

    expect(cubit.state, const HomeConfigState());
    await cubit.refresh();
    verify(() => repo.published(studentUser, familyId: null)).called(1);
  });

  test('a user without a family keeps a null familyId', () async {
    const noFamily = AppUser(
      id: 'u-9',
      role: UserRole.student,
      fullName: 'No Family',
      displayName: 'NoFamily',
    );
    when(() => repo.published(noFamily, familyId: null))
        .thenAnswer((_) async => Ok(_config('verse')));
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load(noFamily);

    expect(cubit.state.familyId, isNull);
    expect(cubit.state.userId, 'u-9');
  });

  test('closing while loading never publishes the layout', () async {
    final gate = Completer<Result<HomeConfig>>();
    when(() => repo.published(studentUser, familyId: null))
        .thenAnswer((_) => gate.future);
    final cubit = build();
    final seen = <HomeConfigState>[];
    final sub = cubit.stream.listen(seen.add);

    final loading = cubit.load(studentUser);
    await cubit.close();
    gate.complete(Ok(_config('verse')));
    await loading;
    await sub.cancel();

    expect(seen.every((s) => !s.loaded), isTrue);
    expect(seen.any((s) => s.config.sections.isNotEmpty), isFalse);
  });
}
