import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Animated check (success) or cross (failure) inside a growing circle.
class AnimatedResultIcon extends StatelessWidget {
  const AnimatedResultIcon({
    required this.success,
    this.color,
    this.size = 110,
    super.key,
  });

  final bool success;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? (success ? AppColors.success : AppColors.danger);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 800),
      curve: Curves.easeOut,
      builder: (_, t, _) => CustomPaint(
        size: Size.square(size),
        painter: _ResultPainter(progress: t, success: success, color: tint),
      ),
    );
  }
}

class _ResultPainter extends CustomPainter {
  const _ResultPainter({
    required this.progress,
    required this.success,
    required this.color,
  });

  final double progress;
  final bool success;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final grow = Curves.elasticOut.transform((progress / 0.55).clamp(0.0, 1.0));
    canvas.drawCircle(
      center,
      radius * grow,
      Paint()..color = color.withValues(alpha: 0.16),
    );
    canvas.drawCircle(center, radius * 0.78 * grow, Paint()..color = color);

    final strokeProgress = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
    final stroke = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (success) {
      path
        ..moveTo(size.width * 0.30, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.66)
        ..lineTo(size.width * 0.72, size.height * 0.36);
    } else {
      path
        ..moveTo(size.width * 0.36, size.height * 0.36)
        ..lineTo(size.width * 0.64, size.height * 0.64)
        ..moveTo(size.width * 0.64, size.height * 0.36)
        ..lineTo(size.width * 0.36, size.height * 0.64);
    }
    for (final ui.PathMetric metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * strokeProgress),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ResultPainter old) =>
      old.progress != progress || old.success != success || old.color != color;
}
