import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/engagement/domain/engagement_domain.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';

/// Staff-facing discovery that complements attendance metrics with a light
/// pulse from the community and upcoming family events.
class StaffHomePulse extends StatefulWidget {
  const StaffHomePulse({super.key});

  @override
  State<StaffHomePulse> createState() => _StaffHomePulseState();
}

class _StaffHomePulseState extends State<StaffHomePulse> {
  late Future<_StaffPulseData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_StaffPulseData> _load() async {
    final user = context.me;
    final eventsFuture = _loadEvents();
    final postFuture = _loadPost(user);
    final reelFuture = _loadReel(user);
    final events = await eventsFuture;
    final post = await postFuture;
    final reel = await reelFuture;
    final now = sl<TrustedClock>().now();
    final event = events
        .where((item) => !item.startsAt.isBefore(now))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return _StaffPulseData(event: event.firstOrNull, post: post, reel: reel);
  }

  Future<List<EventItem>> _loadEvents() async {
    try {
      return (await sl<EngagementRepository>().events()).valueOrNull ?? const [];
    } on Object {
      return const [];
    }
  }

  Future<FeedPost?> _loadPost(AppUser user) async {
    try {
      final result = await sl<FeedRepository>().getFeedPage(
        user,
        const PageRequest(size: 1),
      );
      return result.valueOrNull?.items.firstOrNull;
    } on Object {
      return null;
    }
  }

  Future<Reel?> _loadReel(AppUser user) async {
    try {
      final result = await sl<ReelsRepository>().feedPage(
        user,
        const PageRequest(size: 1),
      );
      return result.valueOrNull?.items.firstOrNull;
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_StaffPulseData>(
    future: _future,
    builder: (context, snapshot) {
      final data = snapshot.data;
      final textScale = MediaQuery.textScalerOf(context)
          .scale(1)
          .clamp(1.0, 2.0)
          .toDouble();
      if (data == null) {
        return const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpace.lg,
            AppSpace.md,
            AppSpace.lg,
            AppSpace.lg,
          ),
          child: SkeletonBox(height: 156, radius: 22),
        );
      }
      if (data.event == null && data.post == null && data.reel == null) {
        return const SizedBox.shrink();
      }
      final cards = <Widget>[];
      final event = data.event;
      if (event != null) {
        cards.add(
          _PulseCard(
            icon: Icons.event_available_rounded,
            label: context.t('home.highlight.event'),
            title: event.displayTitle,
            detail: context.l10n.dateTime(event.startsAt.toLocal()),
            onTap: () => context.pushGuarded(AppRoutes.event(event.id)),
          ),
        );
      }
      final reel = data.reel;
      if (reel != null) {
        cards.add(
          _PulseCard(
            icon: Icons.movie_creation_rounded,
            label: context.t('home.highlight.reel'),
            title: reel.title.trim().isEmpty
                ? reel.author?.displayName ?? context.t('home.route.reels')
                : reel.title.trim(),
            detail: reel.subtitle.trim().isEmpty
                ? context.t('home.highlight.sharedMedia')
                : reel.subtitle.trim(),
            onTap: () => context.pushGuarded(AppRoutes.reel(reel.id)),
          ),
        );
      }
      final post = data.post;
      if (post != null) {
        cards.add(
          _PulseCard(
            icon: Icons.forum_rounded,
            label: context.t('home.highlight.community'),
            title: post.author.displayName,
            detail: post.text.trim().isEmpty
                ? context.t('home.highlight.sharedMedia')
                : post.text.trim().replaceAll(RegExp(r'\s+'), ' '),
            onTap: () => context.pushGuarded(AppRoutes.post(post.id)),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.lg,
          AppSpace.md,
          AppSpace.lg,
          AppSpace.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(context.t('home.staffPulse')),
            const SizedBox(height: AppSpace.sm),
            SizedBox(
              height: 156 * textScale,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cards.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
                itemBuilder: (context, index) => SizedBox(
                  width: 278 * textScale,
                  child: cards[index],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _StaffPulseData {
  const _StaffPulseData({this.event, this.post, this.reel});

  final EventItem? event;
  final FeedPost? post;
  final Reel? reel;
}

class _PulseCard extends StatelessWidget {
  const _PulseCard({
    required this.icon,
    required this.label,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SaleebCard(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.wine),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  color: AppColors.wine,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const DirectionalIcon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3),
        const SizedBox(height: AppSpace.xs),
        Expanded(
          child: Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption,
          ),
        ),
      ],
    ),
  );
}
