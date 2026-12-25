import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';

/// The student's own quick links, stored per account on this device. The
/// family-published home remains authoritative for shared content and order.
class StudentHomeFavorites extends StatefulWidget {
  const StudentHomeFavorites({super.key});

  @override
  State<StudentHomeFavorites> createState() => _StudentHomeFavoritesState();
}

class _StudentHomeFavoritesState extends State<StudentHomeFavorites> {
  static const _defaults = ['community', 'events', 'reels', 'chat', 'bible'];
  static const _limit = 6;

  String? _userId;
  List<String> _selected = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = context.me.id;
    if (_userId == id && _loaded) return;
    _userId = id;
    _loaded = false;
    _load(id);
  }

  void _load(String userId) {
    final raw = sl<LocalStorage>().readJson('student_home_favorites_$userId');
    final allowed = _favoriteModules.map((item) => item.id).toSet();
    final ids = raw is List
        ? raw.whereType<String>().where(allowed.contains).toSet().toList()
        : [..._defaults];
    if (!mounted || _userId != userId) return;
    setState(() {
      _selected = ids;
      _loaded = true;
    });
  }

  Future<void> _editFavorites() async {
    var draft = [..._selected];
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.sm,
              AppSpace.lg,
              AppSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('home.favorites'), style: AppText.h2),
                const SizedBox(height: AppSpace.xs),
                Text(context.t('home.favoritesHint'), style: AppText.bodyMuted),
                const SizedBox(height: AppSpace.md),
                Expanded(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: AppSpace.sm,
                      runSpacing: AppSpace.sm,
                      children: [
                        for (final item in _favoriteModules)
                          FilterChip(
                            avatar: Icon(item.icon, size: 18),
                            label: Text(context.t(item.labelKey)),
                            selected: draft.contains(item.id),
                            onSelected: (selected) {
                              if (selected && draft.length >= _limit) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        context.t('home.favoritesLimit', {
                                          'n': context.l10n.number(_limit),
                                        }),
                                      ),
                                    ),
                                  );
                                return;
                              }
                              setSheetState(() {
                                if (selected) {
                                  draft = [...draft, item.id];
                                } else {
                                  draft = draft.where((id) => id != item.id).toList();
                                }
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: Text(context.t('common.cancel')),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, draft),
                        child: Text(context.t('common.save')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (result == null || !mounted) return;
    final id = _userId;
    if (id == null) return;
    setState(() => _selected = result);
    await sl<LocalStorage>().writeJson('student_home_favorites_$id', result);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(1.0, 1.6)
        .toDouble();
    final byId = {for (final item in _favoriteModules) item.id: item};
    final favorites = <_FavoriteModule>[
      for (final id in _selected)
        if (byId[id] != null) byId[id]!,
    ];
    return ReadableWidth(
      maxWidth: 1120,
      child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        0,
        AppSpace.lg,
        AppSpace.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            context.t('home.favorites'),
            preferInlineTrailing: true,
            trailing: TextButton.icon(
              onPressed: _editFavorites,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(context.t('home.customize')),
            ),
          ),
          if (favorites.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(context.t('home.favoritesEmpty'), style: AppText.bodyMuted),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 10.0;
                  final columns = ((constraints.maxWidth + gap) / (118 + gap))
                      .floor()
                      .clamp(3, 8)
                      .toInt();
                  final tileWidth =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  final iconSize = tileWidth >= 120 ? 38.0 : 32.0;
                  final tileHeight =
                      (iconSize + 14 + 16 + 4 + 2 * 15 * textScale + 8)
                          .clamp(100.0, 210.0)
                          .toDouble();
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: favorites.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: tileHeight,
                    ),
                    itemBuilder: (context, index) {
                      final item = favorites[index];
                      return SaleebCard(
                        onTap: () => openHomeRoute(context, item.route),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: iconSize + 14,
                              height: iconSize + 14,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: AlignmentDirectional.topStart,
                                  end: AlignmentDirectional.bottomEnd,
                                  colors: [
                                    context.palette.primaryLight,
                                    context.palette.primary,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.control,
                                ),
                              ),
                              child: Icon(
                                item.icon,
                                size: iconSize * 0.7,
                                color: AppColors.onWineGradient,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Flexible(
                              child: Text(
                                context.t(item.labelKey),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppText.chip.copyWith(
                                  color: AppColors.textDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
        ),
    );
  }
}

class _FavoriteModule {
  const _FavoriteModule(this.id, this.labelKey, this.route, this.icon);

  final String id;
  final String labelKey;
  final String route;
  final IconData icon;
}

const _favoriteModules = <_FavoriteModule>[
  _FavoriteModule('community', 'home.route.community', 'community', Icons.forum_rounded),
  _FavoriteModule('events', 'home.route.events', 'events', Icons.event_rounded),
  _FavoriteModule('bible', 'home.route.bible', 'bible', Icons.menu_book_rounded),
  _FavoriteModule('reels', 'home.route.reels', 'reels', Icons.movie_creation_rounded),
  _FavoriteModule('competition', 'home.route.competition', 'competition', Icons.emoji_events_rounded),
  _FavoriteModule('challenges', 'home.route.challenges', 'challenges', Icons.flag_rounded),
  _FavoriteModule('agpeya', 'home.route.agpeya', 'agpeya', Icons.volunteer_activism_rounded),
  _FavoriteModule('friends', 'home.route.friends', 'friends', Icons.people_alt_rounded),
  _FavoriteModule('chat', 'home.route.chat', 'chat', Icons.chat_bubble_rounded),
  _FavoriteModule('shop', 'home.route.shop', 'shop', Icons.shopping_bag_rounded),
];

/// A small, personalized pulse of upcoming events, the latest family post and
/// the student's Bible resume point. Failures in any one source do not block
/// the other cards or the main home page.
class StudentHomeSpotlights extends StatefulWidget {
  const StudentHomeSpotlights({
    required this.data,
    required this.refreshVersion,
    super.key,
  });

  final StudentHomeData data;
  final int refreshVersion;

  @override
  State<StudentHomeSpotlights> createState() => _StudentHomeSpotlightsState();
}

class _StudentHomeSpotlightsState extends State<StudentHomeSpotlights> {
  late Future<_SpotlightData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant StudentHomeSpotlights oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshVersion != widget.refreshVersion ||
        oldWidget.data != widget.data) {
      _future = _load();
    }
  }

  Future<_SpotlightData> _load() async {
    final me = context.me;
    final postsFuture = _loadLatestPost(me);
    final bibleFuture = _loadBibleHome(me.id);
    final reelFuture = _loadLatestReel(me);
    final posts = await postsFuture;
    final bible = await bibleFuture;
    final reel = await reelFuture;
    final now = sl<TrustedClock>().now();
    final eventAt = widget.data.upcomingEventStartsAt?.toUtc();
    final eventIsCurrent = eventAt == null || !eventAt.isBefore(now);
    return _SpotlightData(
      post: posts,
      reel: reel,
      bible: bible,
      showEvent:
          (widget.data.upcomingEventId != null ||
              (widget.data.announcementTitle?.isNotEmpty ?? false) ||
              widget.data.announcementTitleEn.trim().isNotEmpty) &&
          eventIsCurrent,
    );
  }

  Future<FeedPost?> _loadLatestPost(AppUser user) async {
    try {
      final page = await sl<FeedRepository>().getFeedPage(
        user,
        const PageRequest(size: 1),
      );
      return page.valueOrNull?.items.firstOrNull;
    } on Object {
      return null;
    }
  }

  Future<BibleHome?> _loadBibleHome(String userId) async {
    try {
      return (await sl<BibleRepository>().home(userId)).valueOrNull;
    } on Object {
      return null;
    }
  }

  Future<Reel?> _loadLatestReel(AppUser user) async {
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
  Widget build(BuildContext context) => FutureBuilder<_SpotlightData>(
    future: _future,
    builder: (context, snapshot) {
      final loaded = snapshot.data;
      final textScale = MediaQuery.textScalerOf(context)
          .scale(1)
          .clamp(1.0, 2.0)
          .toDouble();
      if (loaded == null) {
        return const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpace.lg,
            0,
            AppSpace.lg,
            AppSpace.lg,
          ),
          child: SkeletonBox(height: 156, radius: 22),
        );
      }
      final cards = <Widget>[];
      if (loaded.showEvent) {
        final title = _localizedHomeText(
          context.isArabic,
          widget.data.announcementTitle,
          widget.data.announcementTitleEn,
        );
        final body = _localizedHomeText(
          context.isArabic,
          widget.data.announcementBody,
          widget.data.announcementBodyEn,
        );
        final detail = <String>[
          if (widget.data.upcomingEventStartsAt != null)
            context.l10n.date(widget.data.upcomingEventStartsAt!.toLocal()),
          if ((widget.data.upcomingEventLocation ?? '').trim().isNotEmpty)
            widget.data.upcomingEventLocation!.trim(),
        ].join(' · ');
        cards.add(
          _SpotlightCard(
            icon: Icons.event_available_rounded,
            label: context.t('home.highlight.event'),
            title: title.isEmpty ? context.t('home.route.events') : title,
            detail: detail.isEmpty
                ? (body.isNotEmpty ? body : context.t('home.highlight.eventHint'))
                : detail,
            onTap: () => context.pushGuarded(
              widget.data.upcomingEventId == null
                  ? AppRoutes.events
                  : AppRoutes.event(widget.data.upcomingEventId!),
            ),
          ),
        );
      }

      final post = loaded.post;
      if (post != null) {
        final text = post.text.trim().replaceAll(RegExp(r'\s+'), ' ');
        cards.add(
          _SpotlightCard(
            icon: Icons.forum_rounded,
            label: context.t('home.highlight.community'),
            title: post.author.displayName,
            detail: text.isEmpty ? context.t('home.highlight.sharedMedia') : text,
            onTap: () => context.pushGuarded(AppRoutes.post(post.id)),
          ),
        );
      }

      final reel = loaded.reel;
      if (reel != null) {
        final title = reel.title.trim().isNotEmpty
            ? reel.title.trim()
            : reel.author?.displayName ?? context.t('home.route.reels');
        final subtitle = reel.subtitle.trim();
        cards.add(
          _SpotlightCard(
            icon: Icons.movie_creation_rounded,
            label: context.t('home.highlight.reel'),
            title: title,
            detail: subtitle.isEmpty
                ? context.t('home.highlight.sharedMedia')
                : subtitle,
            onTap: () => context.pushGuarded(AppRoutes.reel(reel.id)),
          ),
        );
      }

      final bible = loaded.bible;
      final last = bible?.lastRead;
      final book = last == null
          ? null
          : bible!.books.where((item) => item.code == last.bookCode).firstOrNull;
      if (last != null &&
          book != null &&
          bible != null &&
          bible.available.contains(last.bookCode)) {
        cards.add(
          _SpotlightCard(
            icon: Icons.menu_book_rounded,
            label: context.t('home.highlight.continue'),
            title: book.name(context.isArabic),
            detail: '${context.l10n.number(last.chapter)}:${context.l10n.number(last.verse)}',
            onTap: () => context.pushGuarded(
              AppRoutes.bibleChapter(
                last.bookCode,
                last.chapter,
                verse: last.verse,
              ),
            ),
          ),
        );
      }

      if (cards.isEmpty) return const SizedBox.shrink();
      return ReadableWidth(
        maxWidth: 1120,
        child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.lg,
          0,
          AppSpace.lg,
          AppSpace.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(context.t('home.forYou')),
            const SizedBox(height: AppSpace.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 760) {
                  return SizedBox(
                    height: 156 * textScale,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var index = 0; index < cards.length; index++) ...[
                          if (index > 0) const SizedBox(width: AppSpace.sm),
                          Expanded(child: cards[index]),
                        ],
                      ],
                    ),
                  );
                }
                return SizedBox(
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
                );
              },
            ),
          ],
        ),
            ),
      );
    },
  );
}

String _localizedHomeText(bool arabic, String? arabicText, String englishText) {
  final preferred = (arabic ? arabicText : englishText)?.trim() ?? '';
  if (preferred.isNotEmpty) return preferred;
  return (arabic ? englishText : arabicText)?.trim() ?? '';
}

class _SpotlightData {
  const _SpotlightData({this.post, this.reel, this.bible, this.showEvent = false});

  final FeedPost? post;
  final Reel? reel;
  final BibleHome? bible;
  final bool showEvent;
}

class _SpotlightCard extends StatelessWidget {
  const _SpotlightCard({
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
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [
                    context.palette.primaryLight,
                    context.palette.primary,
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Icon(icon, size: 19, color: AppColors.onWineGradient),
            ),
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
            DirectionalIcon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.h3,
        ),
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
