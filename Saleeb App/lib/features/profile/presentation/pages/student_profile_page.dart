import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/gamification/presentation/student/gami_student_pages.dart' show AchievementsGallery;
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_page.dart' show ShopRoutes;
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';
import 'package:saleeb_app/features/profile/domain/talent_catalog.dart';
import 'package:saleeb_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_sticker.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

IconData achievementIcon(String key) => switch (key) {
  'calendar' => Icons.event_available_rounded,
  'star' => Icons.star_rounded,
  'book' => Icons.menu_book_rounded,
  'heart' => Icons.favorite_rounded,
  'trophy' => Icons.emoji_events_rounded,
  _ => Icons.military_tech_rounded,
};

/// "حسابي" tab.
class StudentProfilePage extends StatelessWidget {
  const StudentProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('profile.myAccount'),
      child: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          switch (state.status) {
            case LoadStatus.loading:
              return const SkeletonList(count: 4, itemHeight: 110);
            case LoadStatus.failure:
              return ErrorState(
                onRetry: () => context.read<ProfileCubit>().load(),
              );
            case LoadStatus.success:
              return _Body(profile: state.profile!);
          }
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.profile});

  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return SaleebRefresh(
      onRefresh: () => context.read<ProfileCubit>().load(silent: true),
      child: ReadableWidth(
        maxWidth: 760,
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SaleebCard(
            radius: 26,
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                context.palette.primaryLight,
                context.palette.primaryDark,
              ],
            ),
            borderColor: AppColors.white.withValues(alpha: 0.18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.white.withValues(alpha: 0.9),
                  ),
                  child: UserAvatar(
                    name: p.displayName,
                    imagePath: p.avatar,
                    radius: 38,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.h1.copyWith(fontSize: 19),
                      ),
                      const SizedBox(height: 4),
                      GoldPill(p.displayGradeName, rays: false, large: false),
                      const SizedBox(height: 6),
                      const SeasonSticker(),
                      const SizedBox(height: 4),
                      Text(
                        '${p.displayFamilyName} • ${p.displayClassName}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: context.t('social.myProfile'),
            icon: Icons.photo_library_outlined,
            onPressed: () => context.push(AppRoutes.profile(context.me.id)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SaleebCard(
                  onTap: () => context.push(AppRoutes.attendanceHistory),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        color: AppColors.wine,
                        size: 30,
                      ),
                      Text(context.t('attendance.history.title'), style: AppText.h3),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SaleebCard(
                  child: Column(
                    children: [
                      Text(context.t('shop.yourBalance'), style: AppText.caption),
                      FamilyCurrencyChip(amount: p.points, user: context.me, onTap: () => context.push(ShopRoutes.wallet)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (context.me.isStudent) ...[AchievementsGallery(studentId: context.me.id), const SizedBox(height: 14)],
          SectionTitle(context.t('profile.basicInfo')),
          const SizedBox(height: 8),
          SaleebCard(
            child: Column(
              children: [
                _Row(context.t('profile.name'), p.fullName),
                _Row(context.t('profile.mobile'), p.phone),
                _Row(context.t('auth.grade'), p.displayGradeName),
                _Row(context.t('profile.church'), p.churchName),
                _Row(context.t('acct.f.birthDate'), p.birthDate == null ? null : context.l10n.date(p.birthDate!)),
                if (p.guardian != null)
                  _Row(
                    context.t('staff.guardian'),
                    '${p.guardian!.name} • ${p.guardian!.phone}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionTitle(context.t('acct.f.confessionFather')),
          const SizedBox(height: 8),
          SaleebCard(
            child: _Row(
              context.t('profile.name'),
              p.displayConfessionFather,
              hint: context.t('profile.addConfessionFather'),
            ),
          ),
          const SizedBox(height: 14),
          SectionTitle(context.t('profile.talentsTitle')),
          const SizedBox(height: 8),
          SaleebCard(
            child: p.talents.isEmpty
                ? Text(context.t('profile.noTalents'), style: AppText.bodyMuted)
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in p.talents)
                        Chip(
                          label: Text(studentHobbyLabel(t), style: AppText.chip),
                          backgroundColor: AppColors.goldSoft,
                          side: BorderSide(
                            color: AppColors.gold.withValues(alpha: 0.6),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          SectionTitle(
            context.t('profile.achievementsCount', {'done': p.unlockedCount, 'total': p.achievements.length}),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 112 *
                (MediaQuery.textScalerOf(context).scale(1) > 1
                    ? MediaQuery.textScalerOf(context).scale(1)
                    : 1),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: p.achievements.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _AchievementBadge(a: p.achievements[i]),
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: context.t('prof.edit'),
            icon: Icons.edit_outlined,
            onPressed: () async {
              await context.push(AppRoutes.editProfile, extra: p);
              if (context.mounted) {
                context.read<ProfileCubit>().load(silent: true);
              }
            },
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: context.t('settings.logout'),
            icon: Icons.logout_rounded,
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.t('profile.privacyNote'),
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.hint});

  final String label;
  final String? value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            // Grows with the system text size so long labels never collide
            // with their value on small phones or large-font settings.
            width: 104 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
            child: Text('$label:', style: AppText.bodyMuted),
          ),
          Expanded(
            child: Text(
              value ?? hint ?? context.t('acct.notAdded'),
              style: value == null
                  ? AppText.bodyMuted
                  : AppText.h3.copyWith(fontSize: 14.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementBadge extends StatelessWidget {
  const _AchievementBadge({required this.a});

  final Achievement a;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: a.unlocked ? 1 : 0.45,
      child: SizedBox(
        width: 96,
        child: SaleebCard(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                achievementIcon(a.icon),
                color: a.unlocked ? AppColors.gold : AppColors.textMuted,
                size: 34,
              ),
              const SizedBox(height: 4),
              Text(
                a.title,
                style: AppText.caption.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
