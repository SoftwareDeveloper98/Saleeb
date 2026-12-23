import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

/// Gold title pill flanked by little "sparkle" rays (header / section titles).
class GoldPill extends StatelessWidget {
  const GoldPill(this.text, {this.rays = true, this.large = true, super.key});

  final String text;
  final bool rays;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 26 : 16,
        vertical: large ? 6 : 4,
      ),
      decoration: BoxDecoration(
        gradient: AppColors.goldGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        text,
        style: (large ? AppText.h2 : AppText.chip).copyWith(
          color: AppColors.onGoldGradient,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (!rays) return pill;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Rays(mirrored: false),
        const SizedBox(width: 6),
        Flexible(child: pill),
        const SizedBox(width: 6),
        const _Rays(mirrored: true),
      ],
    );
  }
}

class _Rays extends StatelessWidget {
  const _Rays({required this.mirrored});

  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(22, 30),
      painter: _RaysPainter(mirrored: mirrored),
    );
  }
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter({required this.mirrored});

  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final origin = Offset(mirrored ? 0 : size.width, size.height / 2);
    final dir = mirrored ? 1.0 : -1.0;
    for (final angle in const [-0.7, 0.0, 0.7]) {
      final start =
          origin + Offset(dir * 5 * math.cos(angle), 5 * math.sin(angle) * 1.4);
      final end =
          origin +
          Offset(dir * 17 * math.cos(angle), 17 * math.sin(angle) * 1.4);
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter oldDelegate) =>
      oldDelegate.mirrored != mirrored;
}

/// Clear section heading with a compact brand accent and optional action.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.text, {
    this.trailing,
    this.preferInlineTrailing = false,
    super.key,
  });

  final String text;
  final Widget? trailing;

  /// Keep a compact action beside the heading on standard text scales. Large
  /// accessibility text still stacks to avoid squeezing either control.
  final bool preferInlineTrailing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      final stackAction = trailing != null &&
          (largeText || (!preferInlineTrailing && constraints.maxWidth < 440));
      final heading = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                gradient: AppColors.wineGradient,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      );
      if (stackAction) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading,
            const SizedBox(height: AppSpace.xs),
            Align(alignment: AlignmentDirectional.centerEnd, child: trailing!),
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: heading),
          if (trailing != null) ...[
            const SizedBox(width: AppSpace.sm),
            trailing!,
          ],
        ],
      );
    },
  );
}
