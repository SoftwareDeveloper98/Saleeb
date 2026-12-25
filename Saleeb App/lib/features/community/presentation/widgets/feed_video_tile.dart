import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/media/media_viewer.dart';
import 'package:video_player/video_player.dart';

/// Route visibility is used as well as viewport visibility: videos stop when a
/// post detail page is pushed above the feed and resume only after returning.
final RouteObserver<ModalRoute<void>> feedVideoRouteObserver =
    RouteObserver<ModalRoute<void>>();

/// The most visible eligible item wins; this keeps autoplay to one video even
/// when two video cards are partially on screen at once.
String? mostVisibleFeedVideo(
  Map<String, double> visibility, {
  double threshold = 0.55,
}) {
  String? winner;
  var best = threshold;
  for (final entry in visibility.entries) {
    if (entry.value >= best) {
      winner = entry.key;
      best = entry.value;
    }
  }
  return winner;
}

/// Inline feed video. It waits until scrolling settles, then auto-plays the
/// most-visible video muted. At most one feed video can play at a time.
class FeedVideoTile extends StatefulWidget {
  const FeedVideoTile({
    required this.postId,
    required this.media,
    required this.gallery,
    required this.index,
    this.radius = 16,
    super.key,
  });

  final String postId;
  final String media;
  final List<String> gallery;
  final int index;
  final double radius;

  String get playbackId => '$postId:$index';

  @override
  State<FeedVideoTile> createState() => _FeedVideoTileState();
}

class _FeedVideoTileState extends State<FeedVideoTile>
    with WidgetsBindingObserver, RouteAware {
  static const _autoPlayThreshold = 0.55;
  static const _settleDelay = Duration(milliseconds: 280);

  static final ValueNotifier<String?> _activeVideo = ValueNotifier(null);
  static final Map<String, double> _visibility = {};

  VideoPlayerController? _controller;
  ValueListenable<bool>? _scrolling;
  ModalRoute<void>? _route;
  Timer? _settleTimer;
  bool _failed = false;
  bool _muted = true;
  bool _userPaused = false;
  bool _wasActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeVideo.addListener(_syncPlayback);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final notifier = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (!identical(notifier, _scrolling)) {
      _scrolling?.removeListener(_onScrollChanged);
      _scrolling = notifier;
      _scrolling?.addListener(_onScrollChanged);
    }
    final route = ModalRoute.of(context);
    if (!identical(route, _route)) {
      if (_route != null) feedVideoRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) feedVideoRouteObserver.subscribe(this, route);
    }
    _scheduleVisibilityCheck();
  }

  @override
  void didPush() => _scheduleVisibilityCheck();

  @override
  void didPopNext() => _scheduleVisibilityCheck();

  @override
  void didPushNext() => _deactivate();

  @override
  void didPop() => _deactivate();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleVisibilityCheck();
    } else {
      _deactivate();
    }
  }

  void _onScrollChanged() {
    if (_scrolling?.value == true) {
      _settleTimer?.cancel();
      _reportVisibility(0);
    } else {
      _scheduleVisibilityCheck();
    }
  }

  void _scheduleVisibilityCheck() {
    _settleTimer?.cancel();
    _settleTimer = Timer(_settleDelay, () {
      if (!mounted || _scrolling?.value == true) return;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if ((lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
          _route?.isCurrent == false) {
        _reportVisibility(0);
        return;
      }
      _reportVisibility(_visibleFraction());
    });
  }

  double _visibleFraction() {
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.attached || object.size.isEmpty) return 0;
    RenderObject? parent = object;
    while (parent != null && parent is! RenderAbstractViewport) {
      parent = parent.parent;
    }
    if (parent is! RenderBox || !parent.attached) return 0;
    final tileRect = object.localToGlobal(Offset.zero) & object.size;
    final viewportRect = parent.localToGlobal(Offset.zero) & parent.size;
    if (!tileRect.overlaps(viewportRect)) return 0;
    final visible = tileRect.intersect(viewportRect);
    final area = tileRect.width * tileRect.height;
    return area <= 0
        ? 0
        : ((visible.width * visible.height) / area)
              .clamp(0.0, 1.0)
              .toDouble();
  }

  void _reportVisibility(double fraction) {
    if (fraction < _autoPlayThreshold || _userPaused) {
      _visibility.remove(widget.playbackId);
    } else {
      _visibility[widget.playbackId] = fraction;
    }
    _selectActiveVideo();
  }

  static void _selectActiveVideo() {
    final winner = mostVisibleFeedVideo(
      _visibility,
      threshold: _autoPlayThreshold,
    );
    if (_activeVideo.value != winner) _activeVideo.value = winner;
  }

  void _syncPlayback() {
    final active = _activeVideo.value == widget.playbackId && !_userPaused;
    if (active) {
      _ensureController();
      final c = _controller;
      if (c != null && c.value.isInitialized && !c.value.isPlaying) {
        unawaited(c.play());
      }
    } else {
      final c = _controller;
      if (c != null && c.value.isInitialized && c.value.isPlaying) {
        unawaited(c.pause());
      }
    }
    if (mounted && active != _wasActive) {
      _wasActive = active;
      setState(() {});
    }
  }

  VideoPlayerController _createController() {
    final source = MediaRef.source(widget.media);
    if (MediaRef.isNetwork(widget.media)) {
      return VideoPlayerController.networkUrl(Uri.parse(source));
    }
    if (MediaRef.isAsset(widget.media)) {
      return VideoPlayerController.asset(source);
    }
    if (MediaRef.isUploaded(widget.media)) {
      throw UnsupportedError('Uploaded video needs a playable media URL.');
    }
    return VideoPlayerController.file(File(source));
  }

  Future<void> _ensureController() async {
    if (_controller != null || !mounted) return;
    VideoPlayerController controller;
    try {
      controller = _createController();
    } on Object {
      if (mounted) setState(() => _failed = true);
      return;
    }
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || !identical(_controller, controller)) return;
      await controller.setLooping(true);
      await controller.setVolume(_muted ? 0 : 1);
      if (!mounted || !identical(_controller, controller)) return;
      setState(() {});
      _syncPlayback();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scheduleVisibilityCheck();
      });
    } on Object {
      if (mounted && identical(_controller, controller)) {
        setState(() => _failed = true);
      }
    }
  }

  void _deactivate() {
    _settleTimer?.cancel();
    _reportVisibility(0);
    final c = _controller;
    if (c != null && c.value.isInitialized && c.value.isPlaying) {
      unawaited(c.pause());
    }
  }

  Future<void> _togglePlayback() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) {
      _userPaused = false;
      _reportVisibility(1);
      await _ensureController();
      return;
    }
    if (c.value.isPlaying) {
      _userPaused = true;
      _reportVisibility(0);
      await c.pause();
    } else {
      _userPaused = false;
      _reportVisibility(1);
      await c.play();
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleMute() async {
    _muted = !_muted;
    final c = _controller;
    if (c != null && c.value.isInitialized) {
      await c.setVolume(_muted ? 0 : 1);
    }
    if (mounted) setState(() {});
  }

  Future<void> _openFullScreen() async {
    _deactivate();
    await openMediaViewer(context, widget.gallery, initial: widget.index);
    if (mounted) _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(covariant FeedVideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playbackId != widget.playbackId || oldWidget.media != widget.media) {
      _deactivate();
      _controller?.dispose();
      _controller = null;
      _failed = false;
      _userPaused = false;
      _wasActive = false;
      _scheduleVisibilityCheck();
    }
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _scrolling?.removeListener(_onScrollChanged);
    feedVideoRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _activeVideo.removeListener(_syncPlayback);
    _visibility.remove(widget.playbackId);
    _selectActiveVideo();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final active = _activeVideo.value == widget.playbackId;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 640.0;
          final aspect = controller != null && controller.value.isInitialized
              ? controller.value.aspectRatio.clamp(0.75, 1.78).toDouble()
              : 16 / 9;
          final height = math.min(width / aspect, 430.0).toDouble();
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _togglePlayback,
            child: SizedBox(
              width: double.infinity,
              height: height,
              child: ColoredBox(
                color: AppColors.black,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (controller != null && controller.value.isInitialized)
                      Center(
                        child: AspectRatio(
                          aspectRatio: controller.value.aspectRatio,
                          child: RepaintBoundary(
                            child: VideoPlayer(controller),
                          ),
                        ),
                      )
                    else if (_failed)
                      Center(
                        child: Text(
                          context.t('feed.videoUnavailable'),
                          style: const TextStyle(color: AppColors.white70),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      Icon(
                        active
                            ? Icons.hourglass_top_rounded
                            : Icons.play_circle_fill_rounded,
                        color: AppColors.white70,
                        size: active ? 38 : 58,
                      ),
                    if (controller != null && controller.value.isInitialized)
                      ValueListenableBuilder<VideoPlayerValue>(
                        valueListenable: controller,
                        builder: (context, value, _) => AnimatedOpacity(
                          opacity: value.isPlaying ? 0 : 1,
                          duration: const Duration(milliseconds: 180),
                          child: Icon(
                            value.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                            color: AppColors.white70,
                            size: 58,
                          ),
                        ),
                      ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Row(
                        children: [
                          _VideoControl(
                            tooltip: context.t(
                              _muted ? 'feed.videoUnmute' : 'feed.videoMute',
                            ),
                            icon: _muted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            onTap: _toggleMute,
                          ),
                          const SizedBox(width: 6),
                          _VideoControl(
                            tooltip: context.t('feed.videoFullScreen'),
                            icon: Icons.open_in_full_rounded,
                            onTap: _openFullScreen,
                          ),
                        ],
                      ),
                    ),
                    if (controller != null && controller.value.isInitialized)
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 8,
                        child: VideoProgressIndicator(
                          controller,
                          allowScrubbing: true,
                          colors: VideoProgressColors(
                            playedColor: AppColors.gold,
                            bufferedColor: AppColors.white38,
                            backgroundColor: AppColors.white24,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VideoControl extends StatelessWidget {
  const _VideoControl({required this.tooltip, required this.icon, required this.onTap});

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.black54,
    shape: const CircleBorder(),
    child: IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.white, size: 20),
    ),
  );
}
