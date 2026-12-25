import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/theme/appearance_cubit.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/settings/presentation/pages/more_pages.dart';

import '../helpers/fake_repositories.dart';

const _student = AppUser(
  id: 'u-settings',
  role: UserRole.student,
  fullName: 'Test Student',
  displayName: 'Test Student',
  familyId: 'fam-1',
  gradeId: 'g-1',
);

class _Harness {
  const _Harness({
    required this.storage,
    required this.appearance,
    required this.season,
  });

  final LocalStorage storage;
  final AppearanceCubit appearance;
  final SeasonCubit season;
}

Future<_Harness> _pumpSettings(
  WidgetTester tester, {
  required Locale locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool dark = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorage(prefs);
  await sl.reset();
  sl.registerSingleton<LocalStorage>(storage);
  addTearDown(sl.reset);

  AppColors.applyPalette(SeasonPalette.classic);
  AppColors.setDark(dark);
  addTearDown(() => AppColors.setDark(false));

  final repo = FakeAuthRepository();
  final auth = AuthBloc(
    restoreSession: RestoreSession(repo),
    logOut: LogOut(repo),
    refreshUser: RefreshUser(repo),
  );
  addTearDown(auth.close);
  auth.add(const AuthSignedIn(_student));
  await Future<void>.value();
  await Future<void>.microtask(() {});
  await tester.pump();

  final appearance = AppearanceCubit(storage);
  addTearDown(appearance.close);
  final season = SeasonCubit(_FakeSeasonRepository(), storage);
  addTearDown(season.close);

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<AppearanceCubit>.value(value: appearance),
        BlocProvider<SeasonCubit>.value(value: season),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocales.supported,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: const SettingsPage(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Harness(storage: storage, appearance: appearance, season: season);
}

class _FakeSeasonRepository implements SeasonRepository {
  @override
  Future<Result<SeasonCatalog>> load() async =>
      const Ok<SeasonCatalog>(SeasonCatalog.empty);

  @override
  Future<Result<void>> saveSettings(
    AppUser actor,
    SeasonSettings settings,
  ) async => unscripted('saveSettings');

  @override
  Future<Result<void>> saveSeason(AppUser actor, SeasonDefinition season) async =>
      unscripted('saveSeason');

  @override
  Future<Result<void>> deleteSeason(AppUser actor, String id) async =>
      unscripted('deleteSeason');

  @override
  Future<Result<void>> saveTheme(AppUser actor, SeasonTheme theme) async =>
      unscripted('saveTheme');

  @override
  Future<Result<void>> deleteTheme(AppUser actor, String id) async =>
      unscripted('deleteTheme');

  @override
  Future<Result<void>> saveContent(AppUser actor, SeasonContent content) async =>
      unscripted('saveContent');

  @override
  Future<Result<void>> resetAll(AppUser actor) async => unscripted('resetAll');
}

void main() {
  tearDown(() => AppColors.applyPalette(SeasonPalette.classic));

  const profiles = <(String, Size, double)>[
    ('compact phone at 2x text', Size(320, 568), 2),
    ('standard phone', Size(390, 844), 1),
    ('tablet with large text', Size(800, 1200), 1.5),
    ('desktop viewport', Size(1280, 900), 1),
  ];

  for (final (name, size, textScale) in profiles) {
    for (final locale in AppLocales.supported) {
      testWidgets('settings fits $name in ${locale.languageCode}', (
        tester,
      ) async {
        await _pumpSettings(
          tester,
          locale: locale,
          size: size,
          textScale: textScale,
          dark: name == 'standard phone',
        );
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Scroll all the way through the grouped sections to build every row.
        final list = find.byType(ListView).first;
        for (var i = 0; i < 6; i++) {
          await tester.drag(list, const Offset(0, -600));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('settings controls update cubits and storage', (tester) async {
    final h = await _pumpSettings(tester, locale: AppLocales.en);
    expect(h.appearance.state, ThemeMode.system);

    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(h.appearance.state, ThemeMode.dark);
    expect(h.storage.readJson('app_theme_mode'), 'dark');

    await tester.ensureVisible(find.text('Seasonal animated effects'));
    await tester.pumpAndSettle();
    expect(h.season.state.userEffects, isTrue);
    await tester.tap(find.text('Seasonal animated effects'));
    await tester.pumpAndSettle();
    expect(h.season.state.userEffects, isFalse);
    expect(h.storage.readJson('season_user_effects'), isFalse);

    await tester.ensureVisible(find.text('Touch sounds'));
    await tester.pumpAndSettle();
    expect(h.storage.touchSoundsEnabled, isTrue);
    await tester.tap(find.text('Touch sounds'));
    await tester.pumpAndSettle();
    expect(h.storage.touchSoundsEnabled, isFalse);
    expect(tester.takeException(), isNull);
  });
}
