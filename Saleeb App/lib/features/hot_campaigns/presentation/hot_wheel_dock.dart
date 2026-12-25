import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/floating_draggable.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_look.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_wheel_widget.dart';

/// The Hot Wheel docked to the left or right screen edge.
///
/// Collapsed (default): a compact ~30dp peek of the wheel sits at the edge with
/// a restrained purple/gold/orange glow and a small chevron. The small footprint
/// keeps the dashboard content visible and tappable; expand it to see the full
/// campaign details.
/// Expanded: one tap slides the whole wheel in (with label, countdown, close
/// button); the close button slides it back. It is the same [HotWheelBadge]
/// in both states, so the wheel engine and the campaign screen are untouched:
/// tapping the expanded wheel calls [onOpen] (the existing spin page).
///
/// Dragging moves it up and down the edge; releasing past the middle of the
/// screen switches the edge. The edge and height are remembered via [storageKey].
class HotWheelDock extends StatefulWidget {
  const HotWheelDock({
    required this.appearance,
    required this.look,
    required this.size,
    required this.defaultPos,
    required this.onOpen,
    this.storageKey,
    this.load,
    this.save,
    this.label,
    this.badge,
    this.countdown,
    this.dimmed = false,
    this.animate = true,
    this.semanticLabel,
    this.closeLabel,
    super.key,
  });

  final HotAppearance appearance;
  final HotLook look;
  final double size;

  /// Used until the user moves it: fx 0 = left edge, 1 = right edge; fy 0..1.
  final FloatingPos defaultPos;
  final VoidCallback onOpen;
  final String? storageKey;
  final Object? Function(String key)? load;
  final void Function(String key, Object json)? save;
  final String? label;
  final String? badge;
  final Widget? countdown;
  final bool dimmed;
  final bool animate;
  final String? semanticLabel;
  final String? closeLabel;

  @override
  State<HotWheelDock> createState() => _HotWheelDockState();
}

class _HotWheelDockState extends State<HotWheelDock> with TickerProviderStateMixin {
  /// 0 = collapsed, 1 = expanded.
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 560), reverseDuration: const Duration(milliseconds: 340));
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
  late final AnimationController _edgeC = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final Animation<double> _slide = CurvedAnimation(parent: _t, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
  late final Animation<double> _edgeCurve = CurvedAnimation(parent: _edgeC, curve: Curves.easeOutCubic);

  late double _fx; // current edge 0/1 (target)
  late double _fromFx;
  late double _fy;
  bool _expanded = false;
  bool _dragging = false;
  double _dragGlobalX = 0;
  bool _motion = true;

  @override
  void initState() {
    super.initState();
    final saved = widget.storageKey == null ? null : FloatingPosStore.read(widget.storageKey!, load: widget.load);
    final p = saved ?? widget.defaultPos;
    _fx = p.fx >= 0.5 ? 1 : 0;
    _fromFx = _fx;
    _fy = p.fy;
    _edgeC.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion = !MediaQuery.disableAnimationsOf(context);
    final want = _motion;
    if (want && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!want && _pulse.isAnimating) {
      _pulse.stop();
    }
    _t.duration = _motion ? const Duration(milliseconds: 560) : Duration.zero;
    _t.reverseDuration = _motion ? const Duration(milliseconds: 340) : Duration.zero;
  }

  @override
  void dispose() {
    _t.dispose();
    _pulse.dispose();
    _edgeC.dispose();
    super.dispose();
  }

  void _toggle(bool open) {
    if (_expanded == open) return;
    setState(() => _expanded = open);
    open ? _t.forward() : _t.reverse();
  }

  void _persist() {
    final k = widget.storageKey;
    if (k == null) return;
    FloatingPosStore.write(k, FloatingPos(_fx, _fy), save: widget.save);
  }

  void _dragUpdate(DragUpdateDetails d, double freeY) {
    _dragGlobalX = d.globalPosition.dx;
    setState(() {
      _dragging = true;
      _fy = (_fy + d.delta.dy / math.max(1.0, freeY)).clamp(0.0, 1.0);
    });
  }

  void _dragEnd(double screenW) {
    if (!_dragging) return; // a cancelled tap is not a drag
    final nx = _dragGlobalX > screenW / 2 ? 1.0 : 0.0;
    setState(() {
      _dragging = false;
      if (nx != _fx) {
        _fromFx = _fx;
        _fx = nx;
        _edgeC.forward(from: 0);
      }
    });
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final s = widget.size;
        final cw = math.max(s, 120.0) + 16; // content width when expanded
        final ch = s + 70; // wheel + label + countdown
        final freeY = math.max(1.0, h - ch);
        // Keep the collapsed tab deliberately compact: large configured wheels
        // otherwise obscure home shortcuts and compete with the navigation bar.
        final sc = math.min(s * 0.85, 64.0);
        return AnimatedBuilder(
          animation: Listenable.merge([_t, _edgeC]),
          builder: (context, _) {
            final t = _slide.value.clamp(0.0, 1.2);
            final tt = t.clamp(0.0, 1.0);
            final e = _fromFx + (_fx - _fromFx) * _edgeCurve.value;
            // Wheel centre when collapsed (≈45% visible) and when expanded.
            final cxC = (1 - e) * (-0.05 * sc) + e * (w + 0.05 * sc);
            final cxE = (1 - e) * (8 + cw / 2) + e * (w - cw / 2 - 8);
            final cx = cxC + (cxE - cxC) * t;
            final wheelSize = sc + (s - sc) * tt;
            final top = _fy * freeY;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: cx - cw / 2,
                  top: top,
                  width: cw,
                  height: ch,
                  child: _body(context, cw: cw, wheel: wheelSize, t: tt, e: e, w: w, freeY: freeY),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _body(BuildContext context, {required double cw, required double wheel, required double t, required double e, required double w, required double freeY}) {
    final look = widget.look;
    final collapsed = t < 0.5;
    // Chevron points toward the screen (the direction the wheel will come out).
    final chevron = e >= 0.5 ? Icons.chevron_left_rounded : Icons.chevron_right_rounded;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Glow + sparkles behind the wheel (redrawn by the pulse only).
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: wheel + 40,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) => CustomPaint(
                  painter: _DockGlowPainter(
                    phase: _motion ? _pulse.value : 0.25,
                    burst: math.sin(math.pi * t),
                    wheel: wheel,
                    glow: look.glow,
                    gold: look.border,
                    expanded: t,
                    still: !_motion,
                  ),
                ),
              ),
            ),
          ),
        ),
        // The wheel (and, once open, its label / countdown / badge).
        Positioned.fill(
          child: Center(
            child: Align(
              alignment: Alignment.topCenter,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanUpdate: (d) => _dragUpdate(d, freeY),
                onPanEnd: (_) => _dragEnd(w),
                onPanCancel: () => _dragEnd(w),
                onTap: collapsed ? () => _toggle(true) : null,
                child: AnimatedScale(
                  scale: _dragging ? 1.06 : 1,
                  duration: const Duration(milliseconds: 140),
                  child: Opacity(
                    opacity: (0.75 + 0.25 * t).clamp(0.0, 1.0),
                    child: IgnorePointer(
                      // Collapsed: the whole tap goes to the dock (expand);
                      // expanded: the badge's own tap opens the spin page.
                      ignoring: collapsed,
                      child: HotWheelBadge(
                        appearance: widget.appearance,
                        look: look,
                        size: wheel,
                        badge: t > 0.4 ? widget.badge : null,
                        label: t > 0.6 ? widget.label : null,
                        countdown: t > 0.6 && widget.countdown != null ? Opacity(opacity: ((t - 0.6) / 0.4).clamp(0.0, 1.0), child: widget.countdown) : null,
                        dimmed: widget.dimmed,
                        animate: widget.animate,
                        semanticLabel: widget.semanticLabel,
                        onTap: widget.onOpen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Collapsed: a small hint that it can be pulled out.
        if (t < 0.9)
          Positioned(
            top: wheel / 2 - 11,
            left: e >= 0.5 ? cw / 2 - wheel / 2 + 4 : null,
            right: e >= 0.5 ? null : cw / 2 - wheel / 2 + 4,
            child: IgnorePointer(
              child: Opacity(
                opacity: (1 - t * 1.4).clamp(0.0, 1.0),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.black.withValues(alpha: 0.35)),
                  child: DirectionalIcon(chevron, size: 18, color: AppColors.white),
                ),
              ),
            ),
          ),
        // Expanded: close button.
        if (t > 0.5)
          Positioned(
            top: -4,
            left: e >= 0.5 ? 0 : null,
            right: e >= 0.5 ? null : 0,
            child: Opacity(
              opacity: ((t - 0.5) / 0.5).clamp(0.0, 1.0),
              child: Tooltip(
                message: widget.closeLabel ?? '',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _toggle(false),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: look.background, border: Border.all(color: look.border, width: 1.5), boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 4, offset: Offset(0, 2))]),
                    child: Icon(Icons.close_rounded, size: 16, color: look.icon),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Soft purple / gold / warm-orange halo with a few twinkling stars. Painted
/// around the wheel centre; the burst term gives the short flare on open.
class _DockGlowPainter extends CustomPainter {
  _DockGlowPainter({required this.phase, required this.burst, required this.wheel, required this.glow, required this.gold, required this.expanded, required this.still});

  final double phase;
  final double burst;
  final double wheel;
  final Color glow;
  final Color gold;
  final double expanded;
  final bool still;

  static const _purple = AppColors.purple;
  static const _orange = AppColors.warning;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, wheel / 2);
    final pulse = 0.5 + 0.5 * math.sin(2 * math.pi * phase);
    final r = wheel * (0.62 + 0.10 * pulse + 0.25 * burst);
    final strength = (0.55 + 0.30 * pulse + 0.35 * burst) * (1 - 0.35 * expanded);
    final shader = RadialGradient(colors: [
      gold.withValues(alpha: 0.55 * strength),
      _orange.withValues(alpha: 0.38 * strength),
      _purple.withValues(alpha: 0.26 * strength),
      _purple.withValues(alpha: 0),
    ], stops: const [0.5, 0.68, 0.85, 1]).createShader(Rect.fromCircle(center: c, radius: r * 1.45));
    canvas.drawCircle(c, r * 1.45, Paint()..shader = shader);

    if (still) return;
    // Eight stars on a ring, each twinkling on its own phase.
    const n = 8;
    for (var i = 0; i < n; i++) {
      final ph = (phase * 1.0 + i / n) % 1.0;
      final a = (i * 2.399963) % (2 * math.pi); // golden angle spread
      final rr = wheel * (0.52 + 0.22 * ((i * 37) % 10) / 10);
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      final tw = math.pow(math.max(0, math.sin(math.pi * ph)), 4).toDouble();
      final alpha = (tw * (0.85 - 0.4 * expanded) + 0.35 * burst).clamp(0.0, 1.0);
      if (alpha < 0.03) continue;
      _star(canvas, p, 2.2 + 2.6 * tw, AppColors.white.withValues(alpha: alpha));
    }
  }

  void _star(Canvas canvas, Offset p, double r, Color color) {
    final path = Path()
      ..moveTo(p.dx, p.dy - r)
      ..quadraticBezierTo(p.dx, p.dy, p.dx + r, p.dy)
      ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + r)
      ..quadraticBezierTo(p.dx, p.dy, p.dx - r, p.dy)
      ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - r);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DockGlowPainter o) => o.phase != phase || o.burst != burst || o.wheel != wheel || o.expanded != expanded || o.glow != glow || o.gold != gold || o.still != still;
}
