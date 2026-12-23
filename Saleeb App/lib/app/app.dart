import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:saleeb_app/app/app_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';
import 'package:saleeb_app/core/push/push_service.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/widgets/app_error_boundary.dart';
import 'package:saleeb_app/core/widgets/student_keyboard_guard.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaign_scheduler.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_coordinator.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/rewards/presentation/cubit/points_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_decorations.dart';
import 'package:saleeb_app/features/seasons/presentation/season_effects.dart';

class SaleebApp extends StatefulWidget {
  const SaleebApp({super.key});

  @override
  State<SaleebApp> createState() => _SaleebAppState();
}

class _SaleebAppState extends State<SaleebApp> with WidgetsBindingObserver {
  late final AuthBloc _auth = sl<AuthBloc>()..add(const AuthStarted());
  late final GoRouter _router = AppRouter.create(_auth);
  late final SeasonCubit _season = sl<SeasonCubit>()..load();

  late final TourCoordinator _tours = TourCoordinator(sl<InternalOnboardingRepository>());
  StreamSubscription<AuthState>? _authSub;
  String _location = AppRoutes.splash;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sl<HotCampaignScheduler>().start();
    sl<PushService>()
      ..onOpenLink = _openPushLink
      ..onForegroundMessage = _showForegroundPush;
    _router.routerDelegate.addListener(_onRouteChanged);
    _authSub = _auth.stream.listen((s) {
      if (s.user == null) {
        _tours.reset();
      } else {
        unawaited(sl<PushService>().startSession(s.user!.id));
        _checkTours();
      }
    });
  }

  void _openPushLink(String rawLink) {
    final user = _auth.state.user;
    if (user == null) return;
    if (rawLink.isEmpty) {
      _router.go(user.isStudent ? AppRoutes.studentNotifications : AppRoutes.servantNotifications);
      return;
    }
    final uri = Uri.tryParse(rawLink);
    if (uri == null || _auth.state.user == null) return;
    if (uri.hasAuthority && uri.scheme.isEmpty) return;
    if ((uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host != Uri.tryParse(DeepLinks.webBase)?.host) {
      return;
    }
    final path = DeepLinks.toPath(rawLink);
    if (path == null || !path.startsWith('/') || path.startsWith('//')) return;
    _router.go(path);
  }

  void _showForegroundPush(String title, String body, String? link) {
    if (_auth.state.user == null) return;
    sl<NotificationsBloc>().add(const NotificationsRefreshed());
    final navigatorContext = _router.routerDelegate.navigatorKey.currentContext;
    if (navigatorContext == null || (!mounted) || (title.isEmpty && body.isEmpty)) return;
    ScaffoldMessenger.maybeOf(navigatorContext)?.showSnackBar(
      SnackBar(
        content: Text([title, body].where((part) => part.isNotEmpty).join('\n')),
        action: link == null || link.isEmpty
            ? null
            : SnackBarAction(
                label: AppLocalizations.of(navigatorContext).t('common.open'),
                onPressed: () => _openPushLink(link),
              ),
      ),
    );
  }

  /// Tracks the top-level path so route-scoped guards can exempt the forced
  /// password-change screen without unlocking the rest of the student app.
  void _onRouteChanged() {
    final path = _router.routerDelegate.currentConfiguration.uri.path;
    if (path != _location) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && path != _location) setState(() => _location = path);
      });
    }
    _checkTours();
  }

  /// Asks the in-app onboarding whether something should be shown for the
  /// current screen and user (see [TourCoordinator]).
  void _checkTours() {
    _tours.onLocation(
      context: () => _router.routerDelegate.navigatorKey.currentContext,
      user: _auth.state.user,
      path: _router.routerDelegate.currentConfiguration.uri.path,
      seasonId: () => _season.state.season?.id,
    );
  }

  /// A phone left asleep across midnight (or a timezone change) catches up
  /// as soon as the app is back in front.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    sl<LoggerService>().debug('[LIFE] AppLifecycleState: ${state.name}');
    if (state == AppLifecycleState.resumed) {
      sl<HotCampaignScheduler>().start();
      _season.refresh();
      final user = _auth.state.user;
      if (user != null) unawaited(sl<PushService>().startSession(user.id));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      sl<HotCampaignScheduler>().stop();
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) => _season.refresh();

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRouteChanged);
    sl<PushService>()
      ..onOpenLink = null
      ..onForegroundMessage = null;
    _authSub?.cancel();
    sl<HotCampaignScheduler>().stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: _auth),
        BlocProvider<NotificationsBloc>.value(
          value: sl<NotificationsBloc>(),
        ),
        BlocProvider<PointsCubit>.value(value: sl<PointsCubit>()),
        BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
        BlocProvider<SeasonCubit>.value(value: _season),
      ],
      // The whole tree is rebuilt only when the season's *look* changes
      // (SeasonState.revision), never for unrelated state changes.
      child: BlocListener<SeasonCubit, SeasonState>(
        listenWhen: (a, b) => a.revision != b.revision,
        listener: (context, _) => WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll()),
        child: BlocBuilder<SeasonCubit, SeasonState>(
        buildWhen: (a, b) => a.revision != b.revision,
        builder: (context, season) => BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp.router(
          onGenerateTitle: (_) => AppStrings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: _router,
          locale: locale,
          supportedLocales: AppLocales.supported,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            Widget content = _SessionScope(child: child ?? const SizedBox.shrink());
            content = _SeasonLayers(child: content);
            // Give phone/tablet layouts a sensible desktop canvas without
            // forcing a minimum width or clipping resized browser windows.
            content = ColoredBox(
              color: AppColors.cream,
              child: ResponsiveViewport(maxWidth: 1440, child: content),
            );
            return BlocBuilder<AuthBloc, AuthState>(
              builder: (context, authState) => StudentKeyboardGuard(
                isStudent: authState.user?.isStudent ?? false,
                allowTextInput: _location == AppRoutes.changePassword,
                child: Directionality(
                  textDirection: locale.languageCode == 'ar'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: AppErrorBoundary(child: content),
                ),
              ),
            );
          },
        ),
        ),
        ),
      ),
    );
  }

  /// Colours are read from [AppColors] at build time, so a season change must
  /// rebuild *const* widgets too. Marking every element dirty does that while
  /// keeping navigation and widget state (no remount).
  void _rebuildAll() {
    if (!mounted) return;
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }
}

/// Seasonal ornaments and ambient effects behind/above the app. Rebuilds on
/// its own (decor/effects changes) without touching the rest of the tree.
class _SeasonLayers extends StatelessWidget {
  const _SeasonLayers({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeasonCubit, SeasonState>(
      buildWhen: (a, b) => a.theme != b.theme || a.effectsOn != b.effectsOn,
      builder: (context, s) {
        final theme = s.theme;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            if (theme.backgroundImage != null)
              Positioned.fill(
                child: IgnorePointer(child: ExcludeSemantics(child: Opacity(opacity: 0.1, child: AppImage(theme.backgroundImage!, fit: BoxFit.cover)))),
              ),
            Positioned.fill(child: SeasonDecorationLayer(decorations: theme.decorations)),
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(child: SeasonEffectsOverlay(effects: theme.effects, enabled: s.effectsOn)),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Starts/stops the app-scoped BLoCs (notifications, points)
/// when the signed-in user changes.
class _SessionScope extends StatelessWidget {
  const _SessionScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
      previous.user?.id != current.user?.id,
      listener: (context, state) {
        final notifications = context.read<NotificationsBloc>();
        final points = context.read<PointsCubit>();
        final user = state.user;

        if (user == null) {
          notifications.add(const NotificationsReset());
          points.reset();
          return;
        }

        notifications.add(
          NotificationsStarted(
            userId: user.id,
            isStudent: user.isStudent,
          ),
        );

        if (user.isStudent) {
          points.start(user.id);
        } else {
          points.reset();
        }
      },
      child: child,
    );
  }
}