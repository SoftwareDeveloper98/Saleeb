import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/splash/presentation/cubit/splash_cubit.dart';

/// Cream splash with the Osrety bilingual brand, a gentle entrance animation,
/// and the three dots of the loading screen.
///
/// Colours follow the active season palette (and dark mode), the entrance
/// skips when animations are disabled, and the loading dots stop animating
/// when reduced motion is on or the app moves to the background.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.85,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  bool? _reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return BlocListener<SplashCubit, SplashTarget?>(
      listenWhen: (_, current) => current != null,
      listener: (context, target) {
        final route = switch (target) {
          SplashTarget.studentHome => AppRoutes.studentHome,
          SplashTarget.servantHome => AppRoutes.servantHome,
          SplashTarget.onboarding => AppRoutes.onboarding,
          _ => AppRoutes.login,
        };
        // A deep link that opened the app is kept through splash and login
        // (the route guard validates it against the user's role).
        final from = GoRouterState.of(context).uri.queryParameters['from'];
        final keep = from != null && from.startsWith('/') && route != AppRoutes.onboarding;
        context.go(
          keep && route == AppRoutes.login
              ? '${AppRoutes.login}?from=${Uri.encodeComponent(from)}'
              : (keep ? from : route),
        );
      },
      child: Scaffold(
        backgroundColor: palette.background,
        body: BlocBuilder<SeasonCubit, SeasonState>(
          buildWhen: (a, b) => a.theme != b.theme,
          builder: (context, season) {
            final splash = season.theme.platformAssets['splashImage'];
            return Stack(
              children: [
                if (splash != null && splash.isNotEmpty)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.16,
                        child: AppImage(splash, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                Positioned(
                  right: -120,
                  bottom: -120,
                  child: Container(
                    width: 360,
                    height: 360,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.lavender.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                Center(
                  child: FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                      scale: _scale,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28),
                        child: OsretyBrand(
                          scale: 0.82,
                          showIcon: true,
                          showDescription: true,
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 90,
                  child: _LoadingDots(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LoadingDots extends StatefulWidget {
  const _LoadingDots();

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  bool? _reduceMotion;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    _syncTicker();
  }

  void _syncTicker() {
    if (_foreground && _reduceMotion == false) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.palette.primary;
    final reduceMotion = _reduceMotion ?? false;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(
                    alpha: reduceMotion
                        ? (i == 1 ? 0.85 : 0.45)
                        : (((_c.value * 3 - i) % 3) < 1 ? 1 : 0.3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
