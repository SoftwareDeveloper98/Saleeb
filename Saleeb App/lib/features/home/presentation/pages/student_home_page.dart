import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';
import 'package:saleeb_app/features/home_config/presentation/home_config_cubit.dart';
import 'package:saleeb_app/features/home_config/presentation/home_sections_view.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/home_welcome_banner.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_wheel_widget.dart';
import 'package:saleeb_app/features/home/presentation/cubit/student_home_cubit.dart';
import 'package:saleeb_app/features/home/presentation/widgets/home_bento.dart';
import 'package:saleeb_app/features/home/presentation/widgets/student_home_discovery.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/rewards/presentation/cubit/points_cubit.dart';

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  int _refreshVersion = 0;

  @override
  void initState() {
    super.initState();
    final me = context.read<AuthBloc>().state.user;
    if (me != null) sl<HomeConfigCubit>().load(me);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<HomeConfigCubit>(),
      child: _scaffold(context),
    );
  }

  Widget _scaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AppBackground(
        child: Stack(
          children: [
        SaleebRefresh(
          edgeOffset: 120,
          onRefresh: () async {
            setState(() => _refreshVersion++);
            await context.read<StudentHomeCubit>().load(silent: true);
            if (context.mounted) await sl<HomeConfigCubit>().load(context.me);
            if (context.mounted) await context.read<PointsCubit>().refresh();
          },
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SaleebHeader(title: AppStrings.tagline),
              _Greeting(),
              BlocBuilder<StudentHomeCubit, StudentHomeState>(
                builder: (context, state) {
                  switch (state.status) {
                    case LoadStatus.loading:
                      return Column(
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              children: [
                                SkeletonBox(height: 150, radius: 24),
                                SizedBox(height: 12),
                                SkeletonBox(height: 90, radius: 22),
                                SizedBox(height: 12),
                                SkeletonBox(height: 180, radius: 22),
                              ],
                            ),
                          ),
                          _favorites(context),
                        ],
                      );
                    case LoadStatus.failure:
                      return Column(
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 320),
                            child: ErrorState(
                              onRetry: () =>
                                  context.read<StudentHomeCubit>().load(),
                            ),
                          ),
                          _favorites(context),
                        ],
                      );
                    case LoadStatus.success:
                      return Column(
                        children: [
                          FadeSlideIn(
                            index: 0,
                            child: ReadableWidth(
                              maxWidth: 1120,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: HomeBento(data: state.data!),
                              ),
                            ),
                          ),
                          FadeSlideIn(
                            index: 1,
                            child: StudentHomeSpotlights(
                              data: state.data!,
                              refreshVersion: _refreshVersion,
                            ),
                          ),
                          FadeSlideIn(
                            index: 2,
                            child: _favorites(context),
                          ),
                          FadeSlideIn(
                            index: 3,
                            child: _Content(data: state.data!),
                          ),
                        ],
                      );
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
            // Scheduled Lucky Wheel Hot Campaigns: floats above the content,
            // never inside the bottom navigation.
            if (context.me.isStudent) Positioned.fill(child: HotWheelFloatingHost(user: context.me)),
          ],
        ),
      ),
    );
  }

  Widget _favorites(BuildContext context) => StudentHomeFavorites(
    key: ValueKey('favorites-${context.me.id}'),
  );
}

class _Greeting extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    final unread = context.select((NotificationsBloc b) => b.state.unreadCount);
    final balance = context.select((PointsCubit c) => c.state.balance);
    return ReadableWidth(
      maxWidth: 1120,
      child: HomeWelcomeBanner(
          avatar: Tooltip(
            message: context.t('profile.title'),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: user == null ? null : () => context.push(AppRoutes.profile(user.id)),
              child: UserAvatar(
                name: user?.displayName ?? '',
                imagePath: user?.avatar,
                radius: 24,
              ),
            ),
          ),
          greeting: context.t('home.greeting', {'name': user?.displayName ?? ''}),
          message: context.t('home.studentPrompt'),
          actions: [
            HomeWelcomeIconAction(
              icon: Icons.notifications_none_rounded,
              label: context.t('common.tab.notifications'),
              badge: unread,
              onPressed: () => context.push(AppRoutes.studentNotifications),
            ),
            FamilyCurrencyChip(
              amount: balance,
              user: context.me,
              onTap: () => context.go(AppRoutes.studentShop),
            ),
          ],
        ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data});

  final StudentHomeData data;

  @override
  Widget build(BuildContext context) {
    final role = context.read<AuthBloc>().state.user?.role.id ?? 'student';
    return BlocBuilder<HomeConfigCubit, HomeConfigState>(
      builder: (context, state) => ReadableWidth(
        maxWidth: 1120,
        child: HomeSectionsView(
          config: state.loaded ? state.config : homeFallbackConfig,
          data: data,
          roleId: role,
        ),
      ),
    );
  }
}
