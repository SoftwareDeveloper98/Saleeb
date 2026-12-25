import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/dialog_theme_manager.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/login_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/pages/login_page.dart';

import '../helpers/fake_repositories.dart';

const _user = AppUser(
  id: 'user-1',
  role: UserRole.student,
  fullName: 'Mina Sameh',
  displayName: 'Mina',
);

class _Harness {
  const _Harness({
    required this.repo,
    required this.auth,
    required this.router,
  });

  final FakeAuthRepository repo;
  final AuthBloc auth;
  final GoRouter router;
}

Finder _field(int index) => find.byType(TextFormField).at(index);

EditableText _editable(WidgetTester tester, int index) =>
    tester.widget<EditableText>(
      find.descendant(of: _field(index), matching: find.byType(EditableText)),
    );

Future<_Harness> _pumpLogin(
  WidgetTester tester, {
  Locale locale = AppLocales.ar,
  bool dark = false,
  Size size = const Size(430, 932),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  AppColors.setDark(dark);
  final repo = FakeAuthRepository();
  final auth = AuthBloc(
    restoreSession: RestoreSession(repo),
    logOut: LogOut(repo),
    refreshUser: RefreshUser(repo),
  );
  addTearDown(auth.close);
  final login = LoginCubit(logIn: LogIn(repo));
  addTearDown(login.close);
  final router = GoRouter(
    initialLocation: AppRoutes.login,
    routes: [
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginPage()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const Scaffold(body: Text('register-route')),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const Scaffold(body: Text('forgot-route')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<LoginCubit>.value(value: login),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        routerConfig: router,
        locale: locale,
        supportedLocales: AppLocales.supported,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Harness(repo: repo, auth: auth, router: router);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => AppColors.setDark(false));

  testWidgets('renders localized Arabic (RTL) login content', (tester) async {
    await _pumpLogin(tester, locale: AppLocales.ar);
    for (final key in const [
      'auth.welcomeBack',
      'auth.loginSub',
      'auth.nationalId',
      'auth.password',
      'auth.forgot',
      'auth.login',
      'auth.noAccount',
    ]) {
      expect(find.text(arStrings[key]!), findsOneWidget, reason: key);
    }
    final direction = Directionality.of(
      tester.element(find.text(arStrings['auth.login']!)),
    );
    expect(direction, TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders localized English (LTR) login content', (tester) async {
    await _pumpLogin(tester, locale: AppLocales.en);
    for (final key in const [
      'auth.welcomeBack',
      'auth.loginSub',
      'auth.nationalId',
      'auth.password',
      'auth.forgot',
      'auth.login',
      'auth.noAccount',
    ]) {
      expect(find.text(enStrings[key]!), findsOneWidget, reason: key);
    }
    final direction = Directionality.of(
      tester.element(find.text(enStrings['auth.login']!)),
    );
    expect(direction, TextDirection.ltr);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders and remains usable in dark theme', (tester) async {
    await _pumpLogin(tester, dark: true);
    expect(find.text(arStrings['auth.welcomeBack']!), findsOneWidget);
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(LoginPage))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('validates fields, normalizes digits, and signs in', (
    tester,
  ) async {
    final harness = await _pumpLogin(tester);
    final signIn = find.byType(PrimaryButton);

    await _tapVisible(tester, signIn);
    expect(
      find.text(arStrings['auth.err.nationalIdRequired']!),
      findsOneWidget,
    );
    expect(find.text(arStrings['auth.err.passwordRequired']!), findsOneWidget);
    expect(
      harness.repo.calls.where((call) => call.startsWith('logIn')),
      isEmpty,
    );

    await tester.enterText(_field(0), '123');
    await tester.pump();
    await _tapVisible(tester, signIn);
    expect(find.text(arStrings['auth.err.nationalIdInvalid']!), findsOneWidget);
    expect(find.text(arStrings['auth.err.passwordRequired']!), findsOneWidget);

    harness.repo.logInHandler = (identifier, password) async {
      expect(identifier, '32001011234567');
      expect(password, 'secret123');
      return const Result<AppUser>.ok(_user);
    };
    // Arabic-Indic digits must be normalized before reaching the cubit.
    await tester.enterText(_field(0), '٣٢٠٠١٠١١٢٣٤٥٦٧');
    await tester.enterText(_field(1), 'secret123');
    await tester.pump();
    await _tapVisible(tester, signIn);

    expect(harness.repo.calls, contains('logIn:32001011234567'));
    expect(harness.auth.state.status, AuthStatus.authenticated);
    expect(harness.auth.state.user, _user);
  });

  testWidgets('toggles password visibility with localized tooltips', (
    tester,
  ) async {
    await _pumpLogin(tester);
    expect(_editable(tester, 1).obscureText, isTrue);

    final showButton = find.byTooltip(arStrings['auth.showPassword']!);
    expect(showButton, findsOneWidget);
    await tester.tap(showButton);
    await tester.pumpAndSettle();
    expect(_editable(tester, 1).obscureText, isFalse);

    final hideButton = find.byTooltip(arStrings['auth.hidePassword']!);
    expect(hideButton, findsOneWidget);
    await tester.tap(hideButton);
    await tester.pumpAndSettle();
    expect(_editable(tester, 1).obscureText, isTrue);
  });

  testWidgets('opens the forgot-password route', (tester) async {
    final harness = await _pumpLogin(tester);
    await _tapVisible(tester, find.text(arStrings['auth.forgot']!));
    expect(find.text('forgot-route'), findsOneWidget);
    expect(harness.router.state.uri.path, AppRoutes.forgotPassword);
  });

  testWidgets('opens the register route from the sign-up action', (
    tester,
  ) async {
    final harness = await _pumpLogin(tester);
    await _tapVisible(tester, find.text(arStrings['auth.noAccount']!));
    expect(find.text('register-route'), findsOneWidget);
    expect(harness.router.state.uri.path, AppRoutes.register);
  });

  testWidgets('shows a localized error dialog when credentials are rejected', (
    tester,
  ) async {
    if (!sl.isRegistered<DialogThemeManager>()) {
      sl.registerSingleton<DialogThemeManager>(DialogThemeManager(null));
      addTearDown(sl.reset);
    }
    final harness = await _pumpLogin(tester);
    harness.repo.logInHandler = (_, _) async =>
        const Result<AppUser>.err(InvalidCredentialsFailure());

    await tester.enterText(_field(0), '32001011234567');
    await tester.enterText(_field(1), 'wrong-password');
    await tester.pump();
    await _tapVisible(tester, find.byType(PrimaryButton));

    expect(find.text(arStrings['auth.loginFailed']!), findsOneWidget);
    expect(find.text(arStrings['auth.err.credentials']!), findsOneWidget);
    expect(harness.auth.state.status, AuthStatus.unknown);
  });

  testWidgets('stays usable on compact screens with large text', (
    tester,
  ) async {
    await _pumpLogin(tester, size: const Size(320, 568), textScale: 1.6);
    expect(tester.takeException(), isNull);
    expect(find.text(arStrings['auth.welcomeBack']!), findsOneWidget);

    await _tapVisible(tester, find.byType(PrimaryButton));
    expect(
      find.text(arStrings['auth.err.nationalIdRequired']!),
      findsOneWidget,
    );

    await _tapVisible(tester, find.text(arStrings['auth.noAccount']!));
    expect(find.text('register-route'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
