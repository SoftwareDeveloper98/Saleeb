import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';

/// Shimmering placeholder block used while data loads.
///
/// The shimmer takes its colours from the active [SaleebPalette] so it follows
/// the season and dark mode, and it stops its ticker when the app goes to the
/// background or animations are disabled.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    this.width,
    this.height = 16,
    this.radius = 14,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  bool? _reduceMotion;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0.5;
    } else {
      _syncTicker();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    _syncTicker();
  }

  void _syncTicker() {
    final shouldAnimate = _foreground && _reduceMotion == false;
    if (shouldAnimate) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final base = palette.lavender.withValues(alpha: palette.isDark ? 0.55 : 0.60);
    final highlight = Color.lerp(palette.lavender, palette.surface, 0.78)
            ?.withValues(alpha: 0.92) ??
        palette.surface;
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final t = _controller.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + 3 * t, 0),
              end: Alignment(-0.5 + 3 * t, 0),
              colors: [base, highlight, base],
            ),
          ),
        );
      },
    );
  }
}

/// Finite vertical placeholders for page-level loading states. Unlike a
/// ListView, this remains safe inside cards, dialogs, and other scrollables.
class SkeletonScreen extends StatelessWidget {
  const SkeletonScreen({
    this.count = 2,
    this.itemHeight = 96,
    this.padding = const EdgeInsets.all(16),
    this.spacing = 12,
    super.key,
  });

  final int count;
  final double itemHeight;
  final EdgeInsetsGeometry padding;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final resolved = padding.resolve(Directionality.of(context));
      var effectiveCount = count;
      var effectiveHeight = itemHeight;
      var effectiveSpacing = spacing;
      var effectivePadding = resolved;

      if (constraints.hasBoundedHeight) {
        final height = constraints.maxHeight;
        final verticalPadding = math.min(resolved.vertical, height).toDouble();
        effectivePadding = EdgeInsets.fromLTRB(
          resolved.left,
          math.min(resolved.top, verticalPadding / 2).toDouble(),
          resolved.right,
          math.min(resolved.bottom, verticalPadding / 2).toDouble(),
        );
        final available = math.max(0.0, height - effectivePadding.vertical).toDouble();
        effectiveCount = count
            .clamp(
              1,
              math.max(
                1,
                ((available + spacing) / (itemHeight + spacing)).floor(),
              ),
            )
            .toInt();
        effectiveSpacing = effectiveCount > 1 ? spacing : 0;
        effectiveHeight = math
            .min(
              itemHeight,
              math.max(
                0.0,
                (available - effectiveSpacing * (effectiveCount - 1)) /
                    effectiveCount,
              ),
            )
            .toDouble();
      }

      return Padding(
        padding: effectivePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < effectiveCount; i++) ...[
              SkeletonBox(height: effectiveHeight, radius: 22),
              if (i < effectiveCount - 1) SizedBox(height: effectiveSpacing),
            ],
          ],
        ),
      );
    },
  );
}

/// A column of skeleton cards (list loading state).
class SkeletonList extends StatelessWidget {
  const SkeletonList({this.count = 5, this.itemHeight = 84, super.key});

  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => SkeletonBox(height: itemHeight, radius: 22),
    );
  }
}
