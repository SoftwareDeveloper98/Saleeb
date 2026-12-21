import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Where a floating widget rests inside its area, as fractions (0..1) of the
/// free space (area minus the widget's own size). Fractions, not pixels, so a
/// rotation or a window resize keeps it fully on screen with no extra code.
@immutable
class FloatingPos {
  const FloatingPos(this.fx, this.fy);

  final double fx;
  final double fy;

  static FloatingPos? fromJson(Object? j) {
    if (j is! Map) return null;
    final x = j['x'];
    final y = j['y'];
    if (x is! num || y is! num) return null;
    return FloatingPos(x.toDouble().clamp(0.0, 1.0), y.toDouble().clamp(0.0, 1.0));
  }

  Map<String, dynamic> toJson() => {'x': fx, 'y': fy};
}

/// Remembers floating positions: in memory (survives navigation inside the
/// session) and, when [save] is given, on the device (survives restarts).
class FloatingPosStore {
  FloatingPosStore._();

  static final Map<String, FloatingPos> _memory = {};

  static FloatingPos? read(String key, {Object? Function(String)? load}) {
    final m = _memory[key];
    if (m != null) return m;
    final p = FloatingPos.fromJson(load?.call(key));
    if (p != null) _memory[key] = p;
    return p;
  }

  static void write(String key, FloatingPos p, {void Function(String, Object)? save}) {
    _memory[key] = p;
    save?.call(key, p.toJson());
  }

  @visibleForTesting
  static void clearMemory() => _memory.clear();
}

/// Lets the user drag [child] anywhere inside the available area (all four
/// directions, touch or mouse), keeps it fully visible, and remembers where it
/// was left. A tap on [child] still reaches the child's own tap handler: the
/// pan only wins once the pointer moves past the touch slop.
///
/// [defaultPos] receives the area and the child's size and returns the first
/// position (used until the user moves it).
class FloatingDraggable extends StatefulWidget {
  const FloatingDraggable({
    required this.child,
    required this.defaultPos,
    this.storageKey,
    this.load,
    this.save,
    this.onMoved,
    super.key,
  });

  final Widget child;
  final FloatingPos Function(Size area, Size child) defaultPos;
  final String? storageKey;
  final Object? Function(String key)? load;
  final void Function(String key, Object json)? save;
  final ValueChanged<FloatingPos>? onMoved;

  @override
  State<FloatingDraggable> createState() => _FloatingDraggableState();
}

class _FloatingDraggableState extends State<FloatingDraggable> {
  final _childKey = GlobalKey();
  FloatingPos? _pos;
  bool _dragging = false;
  Size _area = Size.zero;

  FloatingPos? get _stored {
    final k = widget.storageKey;
    return k == null ? _pos : (_pos ?? FloatingPosStore.read(k, load: widget.load));
  }

  Size get _childSize => (_childKey.currentContext?.findRenderObject() as RenderBox?)?.size ?? Size.zero;

  void _update(DragUpdateDetails d) {
    final cs = _childSize;
    final rx = math.max(1.0, _area.width - cs.width);
    final ry = math.max(1.0, _area.height - cs.height);
    final cur = _pos ?? widget.defaultPos(_area, cs);
    final next = FloatingPos(
      (cur.fx + d.delta.dx / rx).clamp(0.0, 1.0),
      (cur.fy + d.delta.dy / ry).clamp(0.0, 1.0),
    );
    setState(() => _pos = next);
  }

  void _end([Object? _]) {
    final p = _pos;
    setState(() => _dragging = false);
    if (p == null) return;
    final k = widget.storageKey;
    if (k != null) FloatingPosStore.write(k, p, save: widget.save);
    widget.onMoved?.call(p);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        _area = box.biggest;
        return CustomSingleChildLayout(
          delegate: _PosDelegate(
            resolve: (childSize) => _stored ?? widget.defaultPos(box.biggest, childSize),
          ),
          child: MouseRegion(
            cursor: _dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onPanStart: (_) => setState(() => _dragging = true),
              onPanUpdate: _update,
              onPanEnd: _end,
              onPanCancel: _end,
              child: AnimatedScale(
                scale: _dragging ? 1.07 : 1,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                child: KeyedSubtree(key: _childKey, child: widget.child),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PosDelegate extends SingleChildLayoutDelegate {
  _PosDelegate({required this.resolve});

  final FloatingPos Function(Size childSize) resolve;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => c.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final p = resolve(childSize);
    return Offset(
      p.fx.clamp(0.0, 1.0) * math.max(0.0, size.width - childSize.width),
      p.fy.clamp(0.0, 1.0) * math.max(0.0, size.height - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_PosDelegate old) => true;
}

/// Plays a short entrance when [visible] turns true and an exit when it turns
/// false; [onExited] fires once the exit has finished so the caller can drop
/// the child from the tree. Rebuilds with an unchanged [visible] never restart
/// it. Honours "reduce motion" (no animation, instant).
class PromoPresenter extends StatefulWidget {
  const PromoPresenter({
    required this.visible,
    required this.child,
    this.onExited,
    this.rolling = true,
    this.enter = const Duration(milliseconds: 520),
    this.exit = const Duration(milliseconds: 260),
    super.key,
  });

  final bool visible;
  final Widget child;
  final VoidCallback? onExited;

  /// Adds the small roll-and-rise to the entrance (off for edge-docked UI).
  final bool rolling;
  final Duration enter;
  final Duration exit;

  @override
  State<PromoPresenter> createState() => _PromoPresenterState();
}

class _PromoPresenterState extends State<PromoPresenter> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.enter, reverseDuration: widget.exit)
    ..addStatusListener((s) {
      if (s == AnimationStatus.dismissed && !widget.visible) widget.onExited?.call();
    });
  bool _started = false;

  late final Animation<double> _scaleIn = Tween<double>(begin: 0.35, end: 1).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic));
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: const Interval(0, 0.6, curve: Curves.easeOut), reverseCurve: Curves.easeIn);
  // A quarter turn that settles: the wheel "rolls in".
  late final Animation<double> _turn = Tween<double>(begin: widget.rolling ? -0.18 : 0, end: 0).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn));
  late final Animation<double> _rise = Tween<double>(begin: widget.rolling ? 18 : 0, end: 0).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    _c.duration = reduce ? Duration.zero : widget.enter;
    _c.reverseDuration = reduce ? Duration.zero : widget.exit;
    if (!_started) {
      _started = true;
      if (widget.visible) _c.forward();
    }
  }

  @override
  void didUpdateWidget(PromoPresenter old) {
    super.didUpdateWidget(old);
    if (widget.visible == old.visible) return;
    if (widget.visible) {
      if (_c.status != AnimationStatus.forward && _c.status != AnimationStatus.completed) _c.forward();
    } else {
      if (_c.status != AnimationStatus.reverse && _c.status != AnimationStatus.dismissed) {
        _c.reverse();
      } else if (_c.status == AnimationStatus.dismissed) {
        widget.onExited?.call();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      // Not tappable while leaving.
      ignoring: !widget.visible,
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _fade.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, _rise.value),
            child: Transform.rotate(
              angle: _turn.value * 2 * math.pi,
              child: Transform.scale(scale: _scaleIn.value, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
