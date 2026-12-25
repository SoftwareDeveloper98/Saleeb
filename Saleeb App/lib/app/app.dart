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
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/push/push_service.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/theme/appearance_cubit.dart';
import 'package:saleeb_app/core/theme/time_of_day_tint.dart';
import 'package:saleeb_app/core/theme/seasonal_app_icon_stub.dart'
    if (dart.library.js_interop) 'package:saleeb_app/core/theme/seasonal_app_icon_web.dart';
import 'package:saleeb_app/core/widgets/app_error_boundary.dart';
import 'package:saleeb_app/core/widgets/student_keyboard_guard.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaign_scheduler.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_coordinator.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/rewards/presentation/cubit/points_cubit.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_decorations.dart';
import 'package:saleeb_app/features/seasons/presentation/season_effects.dart';
import 'package:saleeb_app/features/seasons/presentation/season_transition.dart';

class SaleebApp extends StatefulWidget {
  const SaleebApp({super.key});

  @override
  State<SaleebApp> createState() => _SaleebAppState();
}

class _SaleebAppState extends State<SaleebApp> with WidgetsBindingObserver {
  late final AuthBloc _auth = sl<AuthBloc>()..add(const AuthStarted());
  late final GoRouter _router = AppRouter.create(_auth);
  late final SeasonCubit _season = sl<SeasonCubit>()..load();
  late final AppearanceCubit _appearance = sl<AppearanceCubit>();

  late final TourCoordinator _tours = TourCoordinator(sl<InternalOnboardingRepository>());
  StreamSubscription<AuthState>? _authSub;
  StreamSubscription<SeasonState>? _seasonSub;
  SeasonState? _lastSeasonState;
  SeasonDefinition? _momentSeason;
  SeasonTheme? _momentTheme;
  String _momentGreeting = '';
  Timer? _momentTimer;
  LifecyclePeriodicTimer? _ambientClock;
  DateTime _now = DateTime.now();
  static const _greetedStorageKey = 'season_last_greeted';
  String _location = AppRoutes.splash;
  String? _appliedWebIcon;

  /// Shows a brief greeting when the real active season changes while the app
  /// stays open (for example at midnight on the first day of a feast), and on
  /// the first open of a new season occurrence once per device.
  void _onSeason(SeasonState next) {
    final prev = _lastSeasonState;
    _lastSeasonState = next;
    // Web: the tab icon can follow the season's webIcon asset.
    final webIcon = next.loaded ? next.theme.platformAssets['webIcon'] : null;
    if (webIcon != _appliedWebIcon) {
      _appliedWebIcon = webIcon;
      applySeasonalWebIcon(webIcon);
    }
    final wasLoaded = prev?.loaded ?? false;
    if (!next.loaded) return;
    if (next.isPreviewing || next.isSimulating) return;
    if (!wasLoaded) {
      _maybeGreetFirstOpen(next);
      return;
    }
    if (prev!.isPreviewing || prev.isSimulating) return;
    final active = next.active;
    if (active == null || active.season.id == 'regular' || !next.effectsOn) {
      return;
    }
    if (active.season.id == prev.active?.season.id) return;
    _showSeasonMoment(next);
  }

  /// First open during a special season (feast, fast or occasion): play the
  /// short greeting once for that occurrence, remembered on the device.
  void _maybeGreetFirstOpen(SeasonState next) {
    final active = next.active;
    if (active == null || active.season.id == 'regular' || !next.effectsOn) {
      return;
    }
    final spanStart = active.span?.start;
    final occurrence = spanStart == null
        ? '${next.today.year}-${next.today.month}-${next.today.day}'
        : '${spanStart.year}-${spanStart.month}-${spanStart.day}';
    final key = '${active.season.id}@$occurrence';
    final storage = sl<LocalStorage>();
    if (storage.readJson(_greetedStorageKey) == key) return;
    // Deferred until after the first frame so the navigator's MediaQuery is
    // available. Reduced motion skips the greeting without recording it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = _lastSeasonState;
      if (current == null ||
          current.active?.season.id != active.season.id ||
          !current.effectsOn) {
        return;
      }
      final navContext = _router.routerDelegate.navigatorKey.currentContext;
      final reduceMotion = navContext == null
          ? WidgetsBinding
                .instance
                .platformDispatcher
                .accessibilityFeatures
                .disableAnimations
          : MediaQuery.maybeOf(navContext)?.disableAnimations ?? false;
      if (reduceMotion) return;
      unawaited(storage.writeJson(_greetedStorageKey, key));
      _showSeasonMoment(current);
    });
  }

  void _showSeasonMoment(SeasonState next) {
    final active = next.active;
    if (active == null) return;
    final arabic = AppLocales.current.languageCode == 'ar';
    final content = next.content;
    final greeting = content == null
        ? tr('season.genericGreeting')
        : pick(content.greetingAr, content.greetingEn, arabic: arabic);
    _momentTimer?.cancel();
    setState(() {
      _momentSeason = active.season;
      _momentTheme = next.theme;
      _momentGreeting = greeting.trim().isEmpty
          ? tr('season.genericGreeting')
          : greeting;
    });
    if (sl<LocalStorage>().seasonChimeEnabled) TouchFeedback.chime();
    _momentTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() {
          _momentSeason = null;
          _momentTheme = null;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastSeasonState = _season.state;
    _seasonSub = _season.stream.listen(_onSeason);
    // Refresh the faint time-of-day tint every 15 minutes while in front.
    _ambientClock = LifecyclePeriodicTimer(
      interval: const Duration(minutes: 15),
      tickOnResume: false,
      onTick: () {
        final now = DateTime.now();
        if (!mounted || now.hour == _now.hour) return;
        setState(() => _now = now);
      },
    );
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
  void didChangePlatformBrightness() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRouteChanged);
    sl<PushService>()
      ..onOpenLink = null
      ..onForegroundMessage = null;
    _authSub?.cancel();
    _seasonSub?.cancel();
    _momentTimer?.cancel();
    _ambientClock?.dispose();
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
        BlocProvider<AppearanceCubit>.value(value: _appearance),
      ],
      // The whole tree is rebuilt only when the season's *look* changes
      // (SeasonState.revision), never for unrelated state changes.
      child: BlocBuilder<SeasonCubit, SeasonState>(
        buildWhen: (a, b) => a.revision != b.revision,
        builder: (context, season) => BlocBuilder<AppearanceCubit, ThemeMode>(
          builder: (context, mode) {
            final platformDark =
                WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark;
            final dark = mode == ThemeMode.dark ||
                (mode == ThemeMode.system && platformDark);
            // The theme extension carries the active palette; the static
            // AppColors getters mirror it, so set both before the tree builds.
            AppColors.setDark(dark);
            return KeyedSubtree(
              key: ValueKey('${season.revision}-$dark'),
              child: BlocBuilder<LocaleCubit, Locale>(
                builder: (context, locale) => MaterialApp.router(
                  onGenerateTitle: (_) => AppStrings.appTitle,
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.lightFor(
                    season.theme.shape,
                    headerImage: season.theme.bannerImage,
                  ),
                  darkTheme: AppTheme.darkFor(
                    season.theme.shape,
                    headerImage: season.theme.bannerImage,
                  ),
                  themeMode: mode,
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
                    content = _SeasonLayers(
                      now: _now,
                      moment: _momentSeason == null || _momentTheme == null
                          ? null
                          : SeasonTransitionMoment(
                              season: _momentSeason!,
                              theme: _momentTheme!,
                              greeting: _momentGreeting,
                            ),
                      child: content,
                    );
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
            );
          },
        ),
      ),
    );
  }
}

/// Seasonal ornaments and ambient effects behind/above the app. Rebuilds on
/// its own (decor/effects changes) without touching the rest of the tree.
class _SeasonLayers extends StatelessWidget {
  const _SeasonLayers({required this.child, required this.now, this.moment});

  final Widget child;
  final DateTime now;
  final Widget? moment;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeasonCubit, SeasonState>(
      buildWhen: (a, b) => a.theme != b.theme || a.effectsOn != b.effectsOn,
      builder: (context, s) {
        final theme = s.theme;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            AmbientTimeScope(
              now: now,
              enabled: s.effectsOn,
              child: child,
            ),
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
            if (moment != null) Positioned.fill(child: moment!),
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