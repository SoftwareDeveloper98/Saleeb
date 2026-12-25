import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:go_router/go_router.dart';

/// Fades and slides a child in; stagger lists with [index].
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    required this.child,
    this.index = 0,
    this.offset = 18,
    super.key,
  });

  final Widget child;
  final int index;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = (index.clamp(0, 8)) * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * offset), child: c),
      ),
      child: child,
    );
  }
}

/// Scale "pop" used when a reaction or badge appears.
class PopIn extends StatelessWidget {
  const PopIn({required this.child, this.duration = 420, super.key});

  final Widget child;
  final int duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: Duration(milliseconds: duration),
      curve: Curves.elasticOut,
      builder: (context, t, c) => Transform.scale(scale: t, child: c),
      child: child,
    );
  }
}

/// Shows [child] with a quick scale bounce each time [trigger] changes.
class BounceOnChange extends StatefulWidget {
  const BounceOnChange({required this.trigger, required this.child, super.key});

  final Object? trigger;
  final Widget child;

  @override
  State<BounceOnChange> createState() => _BounceOnChangeState();
}

class _BounceOnChangeState extends State<BounceOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void didUpdateWidget(BounceOnChange old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger &&
        !MediaQuery.disableAnimationsOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOut.transform(_c.value);
        final scale = 1 + 0.35 * (1 - (2 * t - 1).abs());
        return Transform.scale(scale: scale, child: child);
      },
      child: widget.child,
    );
  }
}

/// Staggers a list of children in, one after another.
class Stagger extends StatelessWidget {
  const Stagger({
    required this.children,
    this.offset = 18,
    this.start = 0,
    super.key,
  });

  final List<Widget> children;
  final double offset;
  final int start;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < children.length; i++)
        FadeSlideIn(index: start + i, offset: offset, child: children[i]),
    ],
  );
}

/// Gives any tappable surface a springy press-in / release motion.
///
/// The scale is driven by a real [SpringSimulation]: a firm, well-damped
/// spring on press-in and a slightly bouncier settle on release. With
/// animations disabled it becomes a plain tap target with no motion.
class TapScale extends StatefulWidget {
  const TapScale({
    required this.child,
    this.onTap,
    this.pressedScale = 0.94,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final String? semanticLabel;

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  bool _down = false;

  static const _pressSpring = SpringDescription(
    mass: 0.5,
    stiffness: 700,
    damping: 38,
  );
  static const _releaseSpring = SpringDescription(
    mass: 0.55,
    stiffness: 520,
    damping: 25,
  );

  void _set(bool value) {
    if (widget.onTap == null || _down == value) return;
    _down = value;
    _animateTo(
      value ? widget.pressedScale : 1.0,
      spring: value ? _pressSpring : _releaseSpring,
    );
  }

  void _animateTo(double target, {required SpringDescription spring}) {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = target;
      return;
    }
    _controller.animateWith(
      SpringSimulation(spring, _controller.value, target, _controller.velocity),
    );
  }

  @override
  void didUpdateWidget(TapScale old) {
    super.didUpdateWidget(old);
    if (widget.onTap == null && _down) {
      _down = false;
      _animateTo(1.0, spring: _releaseSpring);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final child = widget.onTap == null
        ? widget.child
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _set(true),
            onTapUp: (_) => _set(false),
            onTapCancel: () => _set(false),
            onTap: widget.onTap,
            child: widget.child,
          );
    final labelled = widget.semanticLabel == null
        ? child
        : Semantics(label: widget.semanticLabel, button: true, child: child);
    if (reduceMotion) {
      return labelled;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: labelled,
      builder: (_, c) => Transform.scale(
        scale: _controller.value.clamp(0.8, 1.03),
        child: c,
      ),
    );
  }
}

/// Shared-axis route transition (fade + horizontal slide) used by every pushed
/// page. The slide follows the reading direction (RTL slides from the start
/// edge) and the outgoing page drifts slightly the other way.
///
/// With animations disabled the route appears instantly without motion.
Page<void> fadeSlidePage(Widget child, {required LocalKey key, String? name}) {
  return CustomTransitionPage<void>(
    key: key,
    name: name,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondary, c) {
      if (MediaQuery.disableAnimationsOf(context)) return c;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final dir = rtl ? -1.0 : 1.0;
      final incoming = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final outgoing = CurvedAnimation(
        parent: secondary,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: incoming,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0.075 * dir, 0),
            end: Offset.zero,
          ).animate(incoming),
          child: SlideTransition(
            position: Tween(
              begin: Offset.zero,
              end: Offset(-0.03 * dir, 0),
            ).animate(outgoing),
            child: FadeTransition(
              opacity: Tween(begin: 1.0, end: 0.86).animate(outgoing),
              child: c,
            ),
          ),
        ),
      );
    },
  );
}
