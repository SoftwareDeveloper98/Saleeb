import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';

/// Everything the viewer saved, split into posts and Reels. Only the viewer's
/// own rows are read, and an item that is no longer visible (deleted, or in
/// another family) is left out.
class SavedPage extends StatefulWidget {
  const SavedPage({super.key});

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  List<FeedPost>? _posts;
  List<Reel>? _reels;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = context.me;
    final saved = await sl<InteractionRepository>().saved(me);
    final refs = saved.valueOrNull;
    if (refs == null) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    final feedFuture = sl<FeedRepository>().getFeed(me);
    final reelsFuture = sl<ReelsRepository>().feed(me);
    await Future.wait([feedFuture, reelsFuture]);
    final feed = await feedFuture;
    final reels = await reelsFuture;
    if (!mounted) return;
    final postIds = [for (final r in refs) if (r.kind == ContentKind.community) r.contentId];
    final reelIds = [for (final r in refs) if (r.kind == ContentKind.reel) r.contentId];
    final postById = {for (final p in feed.valueOrNull ?? const <FeedPost>[]) p.id: p};
    final reelById = {for (final r in reels.valueOrNull ?? const <Reel>[]) r.id: r};
    setState(() {
      _posts = [for (final id in postIds) if (postById[id] != null) postById[id]!];
      _reels = [for (final id in reelIds) if (reelById[id] != null) reelById[id]!];
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: SaleebPage(
        title: context.t('comm.saved'),
        onBack: context.backOrHome,
        child: _failed
            ? Center(child: TextButton(onPressed: _load, child: Text(context.t('common.retry'))))
            : _posts == null
            ? const SkeletonScreen()
            : Column(
                children: [
                  TabBar(
                    labelColor: AppColors.wine,
                    tabs: [Tab(text: context.t('comm.savedPosts')), Tab(text: context.t('comm.savedReels'))],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _list(
                          _posts!.length,
                          (i) => _tile(Icons.forum_outlined, _posts![i].author.displayName, _posts![i].text, () => context.push(AppRoutes.post(_posts![i].id))),
                        ),
                        _list(
                          _reels!.length,
                          (i) => _tile(Icons.smart_display_outlined, _reels![i].title, _reels![i].subtitle, () => context.push(AppRoutes.reel(_reels![i].id))),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _list(int count, Widget Function(int) item) {
    if (count == 0) return Center(child: Text(context.t('comm.savedEmpty'), style: AppText.bodyMuted));
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => item(i),
    );
  }

  Widget _tile(IconData icon, String title, String body, VoidCallback onTap) => SaleebCard(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: AppColors.wine),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (body.isNotEmpty) Text(body, style: AppText.bodyMuted, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    ),
  );
}
