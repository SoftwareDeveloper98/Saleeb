import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/home_welcome_banner.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/widgets/session_card.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/home/presentation/cubit/servant_home_cubit.dart';
import 'package:saleeb_app/features/home/presentation/widgets/staff_home_pulse.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/seasons/presentation/season_banner.dart';

class ServantHomePage extends StatefulWidget {
  const ServantHomePage({super.key});

  @override
  State<ServantHomePage> createState() => _ServantHomePageState();
}

class _ServantHomePageState extends State<ServantHomePage> {
  int _pulseVersion = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    final unread = context.select((NotificationsBloc b) => b.state.unreadCount);
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AppBackground(
        child: SaleebRefresh(
          edgeOffset: 120,
          onRefresh: () async {
            setState(() => _pulseVersion++);
            await context.read<ServantHomeCubit>().load();
          },
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SaleebHeader(title: AppStrings.tagline),
              const SeasonBanner(),
              ReadableWidth(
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
                    message: context.t('home.servantPrompt'),
                    actions: [
                      HomeWelcomeIconAction(
                        icon: Icons.photo_camera_back_outlined,
                        label: context.t('social.avatarApprovalTitle'),
                        onPressed: () => context.push(AppRoutes.staffAvatarReviews),
                      ),
                      HomeWelcomeIconAction(
                        icon: Icons.notifications_none_rounded,
                        label: context.t('common.tab.notifications'),
                        badge: unread,
                        onPressed: () => context.go(AppRoutes.servantNotifications),
                      ),
                    ],
                  ),
              ),
              BlocBuilder<ServantHomeCubit, ServantHomeState>(
                builder: (context, state) {
                  switch (state.status) {
                    case LoadStatus.loading:
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            SkeletonBox(height: 110, radius: 22),
                            SizedBox(height: 12),
                            SkeletonBox(height: 140, radius: 22),
                          ],
                        ),
                      );
                    case LoadStatus.failure:
                      return ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 300),
                        child: ErrorState(
                          onRetry: () =>
                              context.read<ServantHomeCubit>().load(),
                        ),
                      );
                    case LoadStatus.success:
                      final active = state.activeSession;
                      final last = state.lastClosed;
                      return Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                StaffHomePulse(key: ValueKey('staff-pulse-$_pulseVersion')),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _Metric(
                                        icon: Icons.groups_rounded,
                                        value: ar(state.studentCount),
                                        label: context.t('home.servant.studentsCount'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _Metric(
                                        icon: Icons.insights_rounded,
                                        value:
                                            last == null || last.totalStudents == 0
                                            ? '—'
                                            : context.t('common.percent', {
                                                'n': (last.attendedCount * 100 / last.totalStudents).round(),
                                              }),
                                        label: context.t('home.servant.lastAttendance'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                SectionTitle(context.t('home.servant.session')),
                                const SizedBox(height: 10),
                                if (active == null)
                                  SaleebCard(
                                    child: Center(child: Text(context.t('home.servant.noUpcoming'))),
                                  )
                                else ...[
                                  SessionCard(
                                    session: active,
                                    onTap: () => context.push(
                                      AppRoutes.sessionDetail(active.id),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  PrimaryButton(
                                    label: active.isOpen
                                        ? context.t('home.servant.startScan')
                                        : context.t('home.servant.openSession'),
                                    icon: Icons.qr_code_scanner_rounded,
                                    onPressed: () async {
                                      await context.push(
                                        active.isOpen
                                            ? AppRoutes.sessionScan(active.id)
                                            : AppRoutes.sessionDetail(active.id),
                                      );
                                      if (context.mounted) {
                                        setState(() => _pulseVersion++);
                                        context.read<ServantHomeCubit>().load();
                                      }
                                    },
                                  ),
                                ],
                                const SizedBox(height: 16),
                                SectionTitle(context.t('home.servant.shortcuts')),
                                const SizedBox(height: 10),
                                LayoutBuilder(
                                  builder: (context, box) {
                                    final shortcuts = [
                                      (
                                        Icons.groups_outlined,
                                        context.t('common.tab.students'),
                                        () => context.go(AppRoutes.servantStudents),
                                      ),
                                      (
                                        Icons.fact_check_outlined,
                                        context.t('home.servant.allSessions'),
                                        () => context.go(AppRoutes.servantAttendance),
                                      ),
                                      (
                                        Icons.account_circle_outlined,
                                        context.t('common.tab.account'),
                                        () => context.go(AppRoutes.servantProfile),
                                      ),
                                    ];
                                    const gap = 10.0;
                                    // Add columns on tablets/web; never squeeze
                                    // three tiles below a readable width.
                                    final cols = ((box.maxWidth + gap) /
                                            (100 + gap))
                                        .floor()
                                        .clamp(2, 4);
                                    final textScale = MediaQuery.textScalerOf(context)
                                        .scale(1)
                                        .clamp(1.0, 1.6);
                                    return GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: shortcuts.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        mainAxisSpacing: gap,
                                        crossAxisSpacing: gap,
                                        mainAxisExtent: (88 * textScale).clamp(88, 140),
                                      ),
                                      itemBuilder: (context, i) {
                                        final s = shortcuts[i];
                                        return _Shortcut(
                                          icon: s.$1,
                                          label: s.$2,
                                          onTap: s.$3,
                                        );
                                      },
                                    );
                                  },
                                ),
                                if (state.sessions.length > 1) ...[
                                  const SizedBox(height: 16),
                                  SectionTitle(context.t('home.servant.lastSessions')),
                                  const SizedBox(height: 10),
                                  for (final s
                                      in state.sessions
                                          .where(
                                            (s) => s.status == SessionStatus.closed,
                                          )
                                          .take(2))
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: SessionCard(
                                        session: s,
                                        onTap: () => context.push(
                                          AppRoutes.sessionDetail(s.id),
                                        ),
                                      ),
                                    ),
                                ],
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SaleebCard(
      child: Column(
        children: [
          Icon(icon, color: AppColors.wine, size: 30),
          Text(value, style: AppText.h1),
          Text(label, style: AppText.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SaleebCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, color: AppColors.wine, size: 30),
          const SizedBox(height: 4),
          Text(label, style: AppText.chip, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
