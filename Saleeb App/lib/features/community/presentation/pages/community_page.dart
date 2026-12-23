import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/community/domain/community_domain.dart';
import 'package:saleeb_app/features/community/presentation/cubit/community_cubit.dart';

/// Community of "إفيهات": students post approved quick phrases and react.
/// Movie stickers from the reference are not included (licensing).
class CommunityPage extends StatelessWidget {
  const CommunityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final heroHeight = 110.0 * (textScale > 1 ? textScale : 1);
    return SaleebPage(
      title: context.t('community.title'),
      subtitle: context.t('community.subtitle'),
      onBack: () => context.pop(),
      child: BlocBuilder<CommunityCubit, CommunityState>(
        builder: (context, state) {
          switch (state.status) {
            case LoadStatus.loading:
              return const SkeletonList(count: 4, itemHeight: 76);
            case LoadStatus.failure:
              return ErrorState(
                onRetry: () => context.read<CommunityCubit>().load(),
              );
            case LoadStatus.success:
              final feed = state.feed!;
              final cubit = context.read<CommunityCubit>();
              return Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: SizedBox(
                            height: heroHeight,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                const AppImage(AppAssets.heroCommunity),
                                Container(
                                  color: AppColors.purple.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    context.t('community.welcome'),
                                    style: AppText.h2.copyWith(
                                      color: AppColors.white,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (feed.posts.isEmpty)
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 160),
                            child: EmptyState(title: context.t('community.firstToShare')),
                          ),
                        for (final p in feed.posts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SaleebCard(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  UserAvatar(
                                    name: p.authorName,
                                    imagePath: p.authorAvatar,
                                    radius: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(p.authorName, style: AppText.h3),
                                        Text(
                                          p.createdAt.toRelativeLabel(),
                                          style: AppText.caption,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(p.text, style: AppText.h2),
                                      ],
                                    ),
                                  ),
                                  _Reactor(
                                    icon: '❤️',
                                    count: p.hearts,
                                    onTap: () =>
                                        cubit.react(p.id, Reaction.heart),
                                  ),
                                  const SizedBox(width: 6),
                                  _Reactor(
                                    icon: '👏',
                                    count: p.claps,
                                    onTap: () =>
                                        cubit.react(p.id, Reaction.clap),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      children: [
                        GoldPill(context.t('community.chooseIfeeh'), rays: false, large: false),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final i in feed.ifeehs)
                              ChoiceChip(
                                label: Text(
                                  i,
                                  style: AppText.chip.copyWith(
                                    color: i == state.selectedIfeeh
                                        ? AppColors.white
                                        : AppColors.textDark,
                                  ),
                                ),
                                selected: i == state.selectedIfeeh,
                                selectedColor: AppColors.wine,
                                backgroundColor: AppColors.goldSoft,
                                showCheckmark: false,
                                onSelected: (_) => cubit.select(i),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        PrimaryButton(
                          label: context.t('community.send'),
                          icon: Icons.send_rounded,
                          loading: state.sending,
                          onPressed: cubit.send,
                        ),
                        const SizedBox(height: 4),
                        Text(context.t('community.ifeehNote'), style: AppText.caption),
                      ],
                    ),
                  ),
                ],
              );
          }
        },
      ),
    );
  }
}

class _Reactor extends StatelessWidget {
  const _Reactor({
    required this.icon,
    required this.count,
    required this.onTap,
  });

  final String icon;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.goldSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(icon),
            Text(ar(count), style: AppText.caption),
          ],
        ),
      ),
    );
  }
}
