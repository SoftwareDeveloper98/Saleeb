import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/features/splash/presentation/cubit/splash_cubit.dart';

/// Cream splash with the Osrety bilingual brand, a gentle entrance animation,
/// and the three dots of the loading screen.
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
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.85,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        backgroundColor: AppColors.cream,
        body: Stack(
          children: [
            Positioned(
              right: -120,
              bottom: -120,
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.lavender.withValues(alpha: 0.7),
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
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
                color: AppColors.purple.withValues(
                  alpha: ((_c.value * 3 - i) % 3 < 1) ? 1 : 0.3,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
