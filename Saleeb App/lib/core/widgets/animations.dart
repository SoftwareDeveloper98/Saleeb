import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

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

/// Fade + slide route transition used by every pushed page.
Page<void> fadeSlidePage(Widget child, {required LocalKey key, String? name}) {
  return CustomTransitionPage<void>(
    key: key,
    name: name,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (context, animation, secondary, c) {
      if (MediaQuery.disableAnimationsOf(context)) return c;
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(curved),
          child: c,
        ),
      );
    },
  );
}
