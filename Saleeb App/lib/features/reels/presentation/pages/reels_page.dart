import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/media/media_viewer.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/student_text_entry.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart' show ContentKind;
import 'package:saleeb_app/features/community/presentation/widgets/interaction_widgets.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';
import 'package:saleeb_app/features/reels/presentation/cubit/reels_cubit.dart';
import 'package:video_player/video_player.dart';
import 'package:saleeb_app/app/injection_container.dart';

/// Reports whether the Reels branch is the selected tab in the student shell.
/// Standalone Reels routes default to visible.
class ReelsTabVisibility extends InheritedWidget {
  const ReelsTabVisibility({required this.active, required super.child, super.key});

  final bool active;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ReelsTabVisibility>()?.active ?? true;

  @override
  bool updateShouldNotify(ReelsTabVisibility oldWidget) => active != oldWidget.active;
}

/// Full-screen vertical reels with in-app video playback.
///
/// [asTab] is true inside the student shell (no back button / header).
class ReelsPage extends StatefulWidget {
  const ReelsPage({this.initialId, this.asTab = false, super.key});

  final String? initialId;
  final bool asTab;

  @override
  State<ReelsPage> createState() => _ReelsPageState();
}

class _ReelsPageState extends State<ReelsPage> {
  PageController? _pages;
  int _index = 0;
  String? _currentReelId;
  bool _suspended = false;
  bool _hintVisible = false;
  Timer? _hintTimer;
  final ValueNotifier<bool> _muted = ValueNotifier(false);

  LocalStorage? get _storage => sl.isRegistered<LocalStorage>() ? sl<LocalStorage>() : null;

  void _dismissHint() {
    _hintTimer?.cancel();
    _hintTimer = null;
    _storage?.writeJson('reels_swipe_hint_seen', true);
    if (_hintVisible && mounted) setState(() => _hintVisible = false);
  }

  Future<void> _pushAndPause(String route) async {
    setState(() => _suspended = true);
    await context.push(route);
    if (mounted) setState(() => _suspended = false);
  }

  @override
  void initState() {
    super.initState();
    // A short "swipe up" hint the first time the person opens Reels.
    final seen = _storage?.readJson('reels_swipe_hint_seen') == true;
    if (!seen) {
      _hintVisible = true;
      _hintTimer = Timer(const Duration(milliseconds: 3200), _dismissHint);
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _pages?.dispose();
    _muted.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabVisible = ReelsTabVisibility.of(context);
    return ColoredBox(
      color: AppColors.black,
      child: Stack(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AsyncView<ReelsCubit, List<Reel>>(
            isEmpty: (d) => d.isEmpty,
            emptyTitle: context.t('reels.empty'),
            emptyIcon: Icons.movie_outlined,
            builder: (context, reels, busy) {
              if (_pages == null) {
                final requestedIndex = reels.indexWhere((r) => r.id == widget.initialId);
                _index = requestedIndex < 0 ? 0 : requestedIndex;
                _currentReelId = reels[_index].id;
                _pages = PageController(initialPage: _index);
              } else if (_currentReelId != null) {
                final preservedIndex = reels.indexWhere((r) => r.id == _currentReelId);
                if (preservedIndex >= 0 && preservedIndex != _index) {
                  _index = preservedIndex;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _pages?.hasClients == true) _pages!.jumpToPage(preservedIndex);
                  });
                }
              }
              return PageView.builder(
                scrollDirection: Axis.vertical,
                allowImplicitScrolling: true,
                controller: _pages,
                itemCount: reels.length,
                onPageChanged: (i) {
                  if (_hintVisible) _dismissHint();
                  setState(() {
                    _index = i;
                    _currentReelId = reels[i].id;
                  });
                  // Fetch the next batch while the viewer is still 3 reels away.
                  if (i >= reels.length - 3) context.read<ReelsCubit>().loadMore();
                },
                itemBuilder: (context, i) => _ReelItem(
                  key: ValueKey(reels[i].id),
                  reel: reels[i],
                  active: tabVisible && !_suspended && i == _index,
                  shouldPrepare:
                      tabVisible && !_suspended && (i == _index || i == _index + 1),
                  retain: i == _index ||
                      (tabVisible && !_suspended && i == _index + 1),
                  muted: _muted,
                ),
              );
            },
          ),
            ),
          ),
          if (_hintVisible && !MediaQuery.disableAnimationsOf(context))
            Positioned(
              left: 16,
              right: 16,
              bottom: 110 + MediaQuery.paddingOf(context).bottom,
              child: IgnorePointer(
                child: ExcludeSemantics(child: Center(child: _SwipeHint())),
              ),
            ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  if (!widget.asTab)
                    IconButton(
                      onPressed: context.backOrHome,
                      icon: const DirectionalIcon(Icons.arrow_back_rounded, color: AppColors.white),
                    ),
                  const Spacer(),
                  PublishGate(
                    kind: ContentKind.reel,
                    child: IconButton(
                      tooltip: context.t('reels.upload'),
                      onPressed: () async {
                        await _pushAndPause(AppRoutes.reelUpload);
                        if (context.mounted) context.read<ReelsCubit>().load();
                      },
                      icon: const Icon(Icons.add_box_outlined, color: AppColors.white),
                    ),
                  ),
                  IconButton(
                    tooltip: context.t('comm.saved'),
                    onPressed: () => _pushAndPause(AppRoutes.saved),
                    icon: const Icon(Icons.bookmarks_outlined, color: AppColors.white),
                  ),
                ],
              ),
            ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.keyboard_double_arrow_up_rounded, color: AppColors.white, size: 20),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.t('reels.swipeHint'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: AppColors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelItem extends StatefulWidget {
  const _ReelItem({
    required this.reel,
    required this.active,
    required this.shouldPrepare,
    required this.retain,
    required this.muted,
    super.key,
  });

  final Reel reel;
  final bool active;
  final bool shouldPrepare;
  final bool retain;
  final ValueNotifier<bool> muted;

  @override
  State<_ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<_ReelItem> with WidgetsBindingObserver {
  VideoPlayerController? _video;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.muted.addListener(_applyMute);
    if (widget.shouldPrepare && widget.reel.isVideo) _init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _video;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.resumed && widget.active) {
      controller.play();
    } else if (state != AppLifecycleState.resumed) {
      controller.pause();
    }
  }

  void _playIfVisible() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (widget.active && (lifecycle == null || lifecycle == AppLifecycleState.resumed)) _video?.play();
  }

  void _applyMute() {
    final controller = _video;
    if (controller != null && controller.value.isInitialized) {
      controller.setVolume(widget.muted.value ? 0 : 1);
    }
  }

  void _releaseVideo() {
    final controller = _video;
    _video = null;
    if (controller != null) controller.dispose();
  }

  VideoPlayerController _controllerFor(String ref) {
    final src = MediaRef.source(ref);
    if (MediaRef.isNetwork(ref)) return VideoPlayerController.networkUrl(Uri.parse(src));
    if (MediaRef.isAsset(ref)) return VideoPlayerController.asset(src);
    return VideoPlayerController.file(File(src));
  }

  Future<void> _init() async {
    if (_video != null) return;
    final c = _controllerFor(widget.reel.videoUrl);
    _video = c;
    _failed = false;
    try {
      await c.initialize();
      if (!mounted || !identical(_video, c)) return;
      await c.setLooping(true);
      await c.setVolume(widget.muted.value ? 0 : 1);
      if (!mounted || !identical(_video, c)) return;
      setState(() {});
      _playIfVisible();
    } on Object {
      if (mounted && identical(_video, c)) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(_ReelItem old) {
    super.didUpdateWidget(old);
    if (!identical(old.muted, widget.muted)) {
      old.muted.removeListener(_applyMute);
      widget.muted.addListener(_applyMute);
    }

    final sourceChanged =
        old.reel.id != widget.reel.id || old.reel.videoUrl != widget.reel.videoUrl;
    if (sourceChanged) {
      _releaseVideo();
      _failed = false;
    } else if (old.active && !widget.active && widget.retain) {
      _video?.pause();
    }

    if (_video == null &&
        widget.reel.isVideo &&
        widget.shouldPrepare &&
        (sourceChanged || !old.shouldPrepare)) {
      _init();
    } else if (!widget.retain && old.retain) {
      _releaseVideo();
    } else if (widget.active && !old.active) {
      if (_video == null) {
        _init();
      } else {
        _playIfVisible();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.muted.removeListener(_applyMute);
    _releaseVideo();
    super.dispose();
  }

  void _retry() {
    _releaseVideo();
    setState(() => _failed = false);
    _init();
  }

  void _togglePlay() {
    if (!widget.reel.isVideo) {
      openMediaViewer(context, [widget.reel.videoUrl]);
      return;
    }
    final v = _video;
    if (v == null || !v.value.isInitialized) return;
    v.value.isPlaying ? v.pause() : v.play();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reel;
    final v = _video;
    final isVideo = r.isVideo;
    final ready = isVideo && v != null && v.value.isInitialized;
    final cubit = context.read<ReelsCubit>();
    return GestureDetector(
      onTap: _togglePlay,
      onDoubleTap: isVideo
          ? () async {
              final failure = await cubit.react(r.id, 'love');
              if (failure != null && context.mounted) {
                showFailure(context, failure);
              }
            }
          : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!isVideo)
            AppImage(r.videoUrl, fit: BoxFit.cover)
          else if (r.thumbnail != null)
            AppImage(r.thumbnail!, fit: BoxFit.cover),
          if (ready)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: v.value.size.width,
                height: v.value.size.height,
                child: VideoPlayer(v),
              ),
            ),
          if (isVideo && !ready && !_failed && widget.active && r.thumbnail == null) const SkeletonBox(height: 260, radius: 0),
          if (_failed && isVideo)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, color: AppColors.white, size: 40),
                  const SizedBox(height: 8),
                  Text(context.t('reels.videoError'), style: AppText.body.copyWith(color: AppColors.white)),
                  const SizedBox(height: 8),
                  PrimaryButton(label: context.t('common.retry'), onPressed: _retry, dense: true),
                ],
              ),
            ),
          if (ready)
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: v,
              builder: (context, value, _) => value.isPlaying
                  ? const SizedBox.shrink()
                  : const Center(child: Icon(Icons.play_arrow_rounded, color: AppColors.white70, size: 80)),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.transparent, AppColors.scrimStrong],
              ),
            ),
          ),
          PositionedDirectional(
            start: 16,
            end: 90,
            bottom: 28 + MediaQuery.paddingOf(context).bottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (r.badge.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(12)),
                    child: Text(r.badge, style: AppText.caption.copyWith(color: AppColors.textDark)),
                  ),
                const SizedBox(height: 6),
                Text(
                  r.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h2.copyWith(color: AppColors.white),
                ),
                if (r.subtitle.isNotEmpty)
                  Text(
                    r.subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(color: AppColors.white70),
                  ),
                if (r.author != null)
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.profile(r.author!.id)),
                    child: Text('@${r.author!.displayName}', style: AppText.caption.copyWith(color: AppColors.white70)),
                  ),
                if (ready) ...[
                  const SizedBox(height: 8),
                  VideoProgressBar(controller: v),
                ],
              ],
            ),
          ),
          PositionedDirectional(
            end: 10,
            bottom: 40 + MediaQuery.paddingOf(context).bottom,
            child: Column(
              children: [
                StudentInteractionGate(
                  kind: ContentKind.reel,
                  action: 'react',
                  child: _Action(
                    icon: r.liked ? Icons.favorite : Icons.favorite_border,
                    color: r.liked ? AppColors.love : AppColors.white,
                    emoji: r.myReaction == null ? null : emojiOfReaction(r.myReaction!),
                    label: context.l10n.number(r.likes),
                    // Tap: love / remove. Long press: the family's reaction catalog.
                    onTap: () async {
                      final f = await cubit.react(r.id, r.myReaction == null ? 'love' : null);
                      if (f != null && context.mounted) showFailure(context, f);
                    },
                    onLongPress: () async {
                      final choice = await pickReaction(context, ContentKind.reel);
                      if (choice == null) return;
                      final f = await cubit.react(r.id, choice);
                      if (f != null && context.mounted) showFailure(context, f);
                    },
                  ),
                ),
                StudentInteractionGate(
                  kind: ContentKind.reel,
                  action: 'comment',
                  child: _Action(
                    icon: Icons.mode_comment_outlined,
                    label: context.t('feed.comments'),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: AppColors.ivory,
                      builder: (_) => _ReelComments(reelId: r.id),
                    ),
                  ),
                ),
                StudentInteractionGate(
                  kind: ContentKind.reel,
                  action: 'share',
                  child: _Action(
                    icon: Icons.share_outlined,
                    label: context.l10n.number(r.shares),
                    onTap: () async {
                      final f = await cubit.share(r.id);
                      if (!context.mounted) return;
                      if (f != null) {
                        showFailure(context, f);
                      } else {
                        await copyLink(context, AppRoutes.reel(r.id));
                      }
                    },
                  ),
                ),
                StudentInteractionGate(
                  kind: ContentKind.reel,
                  action: 'save',
                  child: _Action(
                    icon: r.saved ? Icons.bookmark : Icons.bookmark_border,
                    color: r.saved ? AppColors.gold : AppColors.white,
                    label: context.t(r.saved ? 'common.saved' : 'common.save'),
                    onTap: () async {
                      final f = await cubit.save(r.id);
                      if (!context.mounted) return;
                      if (f != null) {
                        showFailure(context, f);
                      } else {
                        TouchFeedback.alert();
                        showAppSnack(
                          context,
                          context.t(r.saved ? 'comm.unsavedNow' : 'comm.savedNow'),
                        );
                      }
                    },
                  ),
                ),
                if (isVideo)
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.muted,
                    builder: (context, muted, _) {
                      final label = context.t(
                        muted ? 'reels.unmute' : 'reels.mute',
                      );
                      return Tooltip(
                        message: label,
                        child: _Action(
                          icon: muted ? Icons.volume_off : Icons.volume_up,
                          label: '',
                          onTap: () => widget.muted.value = !muted,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VideoProgressBar extends StatelessWidget {
  const VideoProgressBar({required this.controller, super.key});

  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final total = value.duration.inMilliseconds;
        final fraction = total == 0
            ? 0.0
            : (value.position.inMilliseconds / total)
                .clamp(0.0, 1.0)
                .toDouble();
        void seek(double dx, double width) {
          if (total <= 0 || width <= 0) return;
          final target = (dx / width).clamp(0.0, 1.0).toDouble();
          controller.seekTo(
            Duration(milliseconds: (total * target).round()),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) => Semantics(
            slider: true,
            label: context.t('reels.progress'),
            value: '${(fraction * 100).round()}%',
            onIncrease: () => seek(
              (fraction + 0.05) * constraints.maxWidth,
              constraints.maxWidth,
            ),
            onDecrease: () => seek(
              (fraction - 0.05) * constraints.maxWidth,
              constraints.maxWidth,
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) =>
                  seek(details.localPosition.dx, constraints.maxWidth),
              onTap: () {},
              onHorizontalDragUpdate: (details) =>
                  seek(details.localPosition.dx, constraints.maxWidth),
              child: SizedBox(
                height: 28,
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 3,
                      backgroundColor: AppColors.white24,
                      valueColor: AlwaysStoppedAnimation(AppColors.gold),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.color = AppColors.white, this.emoji, this.onLongPress});

  final IconData icon;
  final String? emoji;
  final VoidCallback? onLongPress;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        enableFeedback: false,
        onTap: () {
          TouchFeedback.selection();
          onTap();
        },
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(30),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BounceOnChange(
                trigger: emoji ?? color,
                child: emoji != null
                    ? Text(emoji!, style: const TextStyle(fontSize: 28))
                    : Icon(icon, color: color, size: 30),
              ),
              if (label.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 74),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppText.caption.copyWith(color: AppColors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Comments of a reel (re-uses the community comment store).
class _ReelComments extends StatefulWidget {
  const _ReelComments({required this.reelId});

  final String reelId;

  @override
  State<_ReelComments> createState() => _ReelCommentsState();
}

class _ReelCommentsState extends State<_ReelComments> {
  final _repo = sl<FeedRepository>();
  final _text = TextEditingController();
  List<FeedComment>? _items;
  Object? _error;
  int _shown = 20;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _repo.comments(context.me, 'reel', widget.reelId);
    if (!mounted) return;
    setState(() {
      _items = r.valueOrNull;
      _error = r.failureOrNull;
    });
  }

  Future<void> _send() async {
    final r = await _repo.addComment(context.me, 'reel', widget.reelId, _text.text);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      showFailure(context, f);
    } else {
      _text.clear();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            Padding(padding: const EdgeInsets.all(14), child: Text(context.t('feed.comments'), style: AppText.h2)),
            Expanded(
              child: _error != null
                  ? failureView(context, null, _load)
                  : _items == null
                  ? const SkeletonScreen(count: 3, itemHeight: 64, padding: EdgeInsets.all(12))
                  : _items!.isEmpty
                  ? Center(child: Text(context.t('feed.noComments'), style: AppText.bodyMuted))
                  : ListView(
                      children: [
                        for (final c in _items!.take(_shown))
                          ListTile(
                            title: Text(c.author.displayName, style: AppText.chip),
                            subtitle: Text(c.predefined && !context.isArabic ? (c.textEn ?? c.text) : c.text, style: AppText.body),
                          ),
                        if (_items!.length > _shown)
                          TextButton(onPressed: () => setState(() => _shown += 20), child: Text(context.t('common.loadMore'))),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: context.me.isStudent
                  // No text field and no keyboard for students.
                  ? StudentCommentBar(kind: ContentKind.reel, contentId: widget.reelId, onPosted: _load)
                  : Row(
                      children: [
                        Expanded(child: TextField(controller: _text, maxLength: 300, decoration: InputDecoration(hintText: context.t('feed.commentHint'), counterText: ''))),
                        IconButton(onPressed: _send, icon: Icon(Icons.send_rounded, color: AppColors.wine)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// API-backed reel upload with transfer progress and server-side permission checks.
class ReelUploadPage extends StatefulWidget {
  const ReelUploadPage({super.key});

  @override
  State<ReelUploadPage> createState() => _ReelUploadPageState();
}

class _ReelUploadPageState extends State<ReelUploadPage> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  String _media = '';

  Future<void> _pick() async {
    final ref = await pickMedia(context, videos: true);
    if (ref != null && mounted) setState(() => _media = ref);
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('reels.upload'),
      onBack: context.backOrHome,
      child: BlocConsumer<UploadCubit, UploadState>(
        listener: (context, s) {
          if (s.failure != null) showFailure(context, s.failure!);
          if (s.done) context.pop();
        },
        builder: (context, s) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(context.t('reels.uploadNote'), style: AppText.caption),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: s.uploading ? null : (_media.isEmpty ? _pick : () => openMediaViewer(context, [_media])),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 180,
                  child: _media.isEmpty
                      ? ColoredBox(
                          color: AppColors.blush,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined, color: AppColors.wine, size: 36),
                              const SizedBox(height: 6),
                              Text(context.t('reels.choosePhotoOrVideo'), style: AppText.caption),
                            ],
                          ),
                        )
                      : MediaRef.isVideo(_media)
                      ? ColoredBox(
                          color: AppColors.black,
                          child: Center(child: Icon(Icons.play_circle_fill_rounded, color: AppColors.white70, size: 64)),
                        )
                      : AppImage(_media, width: double.infinity, height: 180),
                ),
              ),
            ),
            if (_media.isNotEmpty && !s.uploading)
              TextButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.swap_horiz),
                label: Text(context.t('reels.changeMedia')),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _title,
              enabled: !s.uploading,
              maxLength: 80,
              enableInteractiveSelection: studentTextSelectionEnabled(context),
              contextMenuBuilder: studentPasteRestrictedContextMenu(context),
              decoration: InputDecoration(
                labelText: context.t('reels.titleLabel'),
                helperText: context.me.isStudent ? context.t('input.typeYourself') : null,
              ),
            ),
            TextField(
              controller: _desc,
              enabled: !s.uploading,
              maxLength: 200,
              enableInteractiveSelection: studentTextSelectionEnabled(context),
              contextMenuBuilder: studentPasteRestrictedContextMenu(context),
              decoration: InputDecoration(
                labelText: context.t('reels.descLabel'),
                helperText: context.me.isStudent ? context.t('input.typeYourself') : null,
              ),
            ),
            const SizedBox(height: 16),
            if (s.uploading) ...[
              LinearProgressIndicator(value: s.fraction, minHeight: 8, color: AppColors.wine, backgroundColor: AppColors.goldSoft),
              const SizedBox(height: 6),
              Text('${(s.fraction * 100).round()}%', style: AppText.caption),
            ] else
              PublishGate(
                kind: ContentKind.reel,
                child: PrimaryButton(
                  label: context.t('reels.publish'),
                  onPressed: () => context.read<UploadCubit>().start(_title.text, _desc.text, _media),
                ),
              ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}
