import 'package:flutter/material.dart';
import 'package:saleeb_app/core/utils/arabic.dart';

/// Counts up to [value] (Arabic digits) and animates every later change.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    required this.value,
    this.style,
    this.suffix = '',
    this.prefix = '',
    super.key,
  });

  final int value;
  final TextStyle? style;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('$prefix${ar(value)}$suffix', style: style);
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, current, _) =>
          Text('$prefix${ar(current)}$suffix', style: style),
    );
  }
}
