import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/pill_tabs.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';
import 'package:saleeb_app/features/competition/presentation/cubit/competition_cubit.dart';

class CompetitionPage extends StatelessWidget {
  const CompetitionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: 'خريطة المنافسة',
      child: BlocBuilder<CompetitionCubit, CompetitionState>(
        builder: (context, state) {
          final cubit = context.read<CompetitionCubit>();
          return Column(
            children: [
              PillTabs(
                labels: [for (final p in LeaderboardPeriod.values) p.label],
                selected: state.period.index,
                onChanged: (i) => cubit.load(LeaderboardPeriod.values[i]),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: switch (state.status) {
                  LoadStatus.loading => const SkeletonList(
                    count: 4,
                    itemHeight: 90,
                  ),
                  LoadStatus.failure => ErrorState(onRetry: cubit.load),
                  LoadStatus.success => _Board(board: state.board!),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    final e = board.entries;
    if (e.isEmpty) return const EmptyState(title: 'مفيش ترتيب لسه');
    final top = e.take(3).toList();
    // Reading order in RTL: 2nd, 1st, 3rd (like the reference podium).
    final podium = [
      if (top.length > 1) top[1],
      top[0],
      if (top.length > 2) top[2],
    ];
    final mine = e.where((x) => x.isMe).firstOrNull;
    final next = mine == null || mine.rank == 1 ? null : e[mine.rank - 2];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        SaleebCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [for (final p in podium) _PodiumSpot(entry: p)],
          ),
        ),
        const SizedBox(height: 14),
        Stack(
          children: [
            Positioned.fill(
              child: Center(
                child: Container(
                  width: 8,
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Column(
              children: [
                for (var i = 0; i < e.length; i++)
                  Align(
                    alignment: i.isEven
                        ? AlignmentDirectional.centerStart
                        : AlignmentDirectional.centerEnd,
                    child: _Station(entry: e[i]),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: SaleebCard(
                gradient: AppColors.goldGradient,
                child: Column(
                  children: [
                    Text('مركزك الحالي', style: AppText.caption),
                    Text(
                      board.myRank == null ? '—' : ar(board.myRank),
                      style: AppText.display.copyWith(color: AppColors.wine),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SaleebCard(
                child: Column(
                  children: [
                    Text('هدفك القادم', style: AppText.caption),
                    Text(
                      next == null
                          ? 'أنت في القمة!'
                          : 'المركز ${ar(next.rank)}',
                      style: AppText.h2,
                      textAlign: TextAlign.center,
                    ),
                    if (mine != null && next != null)
                      Text(
                        'فاضل ${ar(next.points - mine.points + 1)} استافرو',
                        style: AppText.caption,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PodiumSpot extends StatelessWidget {
  const _PodiumSpot({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final first = entry.rank == 1;
    return Column(
      children: [
        if (first)
          Icon(
            Icons.emoji_events_rounded,
            color: AppColors.gold,
            size: 30,
          ),
        UserAvatar(
          name: entry.name,
          imagePath: entry.avatar,
          radius: first ? 38 : 30,
        ),
        const SizedBox(height: 4),
        CircleAvatar(
          radius: 13,
          backgroundColor: first ? AppColors.gold : AppColors.lavender,
          child: Text(ar(entry.rank), style: AppText.chip),
        ),
        Text(entry.name, style: AppText.chip),
        Text('${ar(entry.points)} نقطة', style: AppText.caption),
      ],
    );
  }
}

class _Station extends StatelessWidget {
  const _Station({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: SizedBox(
        width: 150,
        child: SaleebCard(
          padding: const EdgeInsets.all(8),
          borderColor: entry.isMe ? AppColors.wine : null,
          gradient: entry.isMe
              ? AppColors.goldGradient
              : AppColors.cardGradient,
          child: Row(
            children: [
              UserAvatar(name: entry.name, imagePath: entry.avatar, radius: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.isMe ? 'أنت هنا' : entry.name,
                      style: AppText.chip,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${ar(entry.rank)} • ${ar(entry.points)}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
