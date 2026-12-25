import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter/services.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:video_player/video_player.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Full-screen viewer for photos and videos: pinch to zoom, double-tap to zoom
/// in/out, drag to pan, swipe sideways between items, swipe down / Esc / the
/// close button to leave. Videos have play/pause and a scrubbing bar.
Future<void> openMediaViewer(BuildContext context, List<String> items, {int initial = 0}) {
  if (items.isEmpty) return Future.value();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: AppColors.black,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => MediaViewerPage(items: items, initial: initial.clamp(0, items.length - 1)),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
    ),
  );
}

class MediaViewerPage extends StatefulWidget {
  const MediaViewerPage({required this.items, this.initial = 0, super.key});

  final List<String> items;
  final int initial;

  @override
  State<MediaViewerPage> createState() => _MediaViewerPageState();
}

class _MediaViewerPageState extends State<MediaViewerPage> {
  late final PageController _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    return Focus(
      autofocus: true,
      onKeyEvent: (_, e) {
        if (e is KeyDownEvent) {
          if (e.logicalKey == LogicalKeyboardKey.escape) {
            _close();
            return KeyEventResult.handled;
          }
          if (e.logicalKey == LogicalKeyboardKey.arrowRight && _index < widget.items.length - 1) {
            _pages.nextPage(duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
            return KeyEventResult.handled;
          }
          if (e.logicalKey == LogicalKeyboardKey.arrowLeft && _index > 0) {
            _pages.previousPage(duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: Stack(
          children: [
            Dismissible(
              key: const ValueKey('viewer-dismiss'),
              direction: _zoomed ? DismissDirection.none : DismissDirection.down,
              onDismissed: (_) => _close(),
              child: PageView.builder(
                controller: _pages,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
                itemCount: widget.items.length,
                onPageChanged: (i) => setState(() {
                  _index = i;
                  _zoomed = false;
                }),
                itemBuilder: (_, i) {
                  final ref = widget.items[i];
                  return MediaRef.isVideo(ref)
                      ? _ZoomBox(
                          onZoomChanged: (z) => setState(() => _zoomed = z),
                          child: _VideoPane(source: MediaRef.source(ref), active: i == _index),
                        )
                      : _ZoomBox(
                          onZoomChanged: (z) => setState(() => _zoomed = z),
                          child: Center(child: AppImage(ref, fit: BoxFit.contain)),
                        );
                },
              ),
            ),
            PositionedDirectional(
              top: MediaQuery.paddingOf(context).top + 8,
              start: 8,
              child: IconButton.filledTonal(
                tooltip: context.t('media.close'),
                style: IconButton.styleFrom(backgroundColor: AppColors.black54, foregroundColor: AppColors.white),
                onPressed: _close,
                icon: const Icon(Icons.close),
              ),
            ),
            if (widget.items.length > 1)
              PositionedDirectional(
                top: MediaQuery.paddingOf(context).top + 18,
                end: 16,
                child: Text(
                  '${context.l10n.number(_index + 1)} / ${context.l10n.number(widget.items.length)}',
                  style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
                ),
              ),
            if (wide && widget.items.length > 1) ...[
              if (_index > 0)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    color: AppColors.white,
                    iconSize: 40,
                    onPressed: () => _pages.previousPage(duration: const Duration(milliseconds: 200), curve: Curves.easeOut),
                    icon: const DirectionalIcon(Icons.chevron_left),
                  ),
                ),
              if (_index < widget.items.length - 1)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IconButton(
                    color: AppColors.white,
                    iconSize: 40,
                    onPressed: () => _pages.nextPage(duration: const Duration(milliseconds: 200), curve: Curves.easeOut),
                    icon: const DirectionalIcon(Icons.chevron_right),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pinch / double-tap zoom and pan around any child.
class _ZoomBox extends StatefulWidget {
  const _ZoomBox({required this.child, required this.onZoomChanged});

  final Widget child;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomBox> createState() => _ZoomBoxState();
}

class _ZoomBoxState extends State<_ZoomBox> with SingleTickerProviderStateMixin {
  final _controller = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));
  Offset _tap = Offset.zero;
  bool _lastZoomed = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final z = _controller.value.getMaxScaleOnAxis() > 1.02;
      if (z != _lastZoomed) {
        _lastZoomed = z;
        widget.onZoomChanged(z);
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final zoomedIn = _controller.value.getMaxScaleOnAxis() > 1.02;
    final end = zoomedIn
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-_tap.dx * 1.5, -_tap.dy * 1.5, 0, 1)
            ..scaleByDouble(2.5, 2.5, 1, 1));
    final tween = Matrix4Tween(begin: _controller.value, end: end);
    _anim
      ..reset()
      ..addListener(() => _controller.value = tween.evaluate(CurvedAnimation(parent: _anim, curve: Curves.easeOut)));
    _anim.forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _tap = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: 1,
        maxScale: 6,
        child: SizedBox.expand(child: widget.child),
      ),
    );
  }
}

class _VideoPane extends StatefulWidget {
  const _VideoPane({required this.source, required this.active});

  final String source;
  final bool active;

  @override
  State<_VideoPane> createState() => _VideoPaneState();
}

class _VideoPaneState extends State<_VideoPane> {
  late final VideoPlayerController _c = _create();
  bool _failed = false;

  VideoPlayerController _create() {
    if (MediaRef.isNetwork(widget.source)) return VideoPlayerController.networkUrl(Uri.parse(widget.source));
    if (MediaRef.isAsset(widget.source)) return VideoPlayerController.asset(widget.source);
    return VideoPlayerController.file(File(widget.source));
  }

  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      if (widget.active) _c.play();
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void didUpdateWidget(_VideoPane old) {
    super.didUpdateWidget(old);
    if (!widget.active) _c.pause();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || _c.value.hasError) {
      return Center(child: Text(context.t('reels.videoError'), style: const TextStyle(color: AppColors.white)));
    }
    if (!_c.value.isInitialized) {
      return const ColoredBox(
        color: AppColors.black,
        child: Center(child: SkeletonBox(width: 280, height: 180, radius: 18)),
      );
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _c,
      builder: (_, v, _) => Stack(
        alignment: Alignment.center,
        children: [
          Center(child: AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(_c))),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => v.isPlaying ? _c.pause() : _c.play(),
            child: AnimatedOpacity(
              opacity: v.isPlaying ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.play_circle_fill_rounded, color: AppColors.white70, size: 72),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: VideoProgressIndicator(_c, allowScrubbing: true),
          ),
        ],
      ),
    );
  }
}
