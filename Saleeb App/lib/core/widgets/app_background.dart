import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/theme/time_of_day_tint.dart';

/// Full-screen page background: a soft seasonal gradient with a light
/// "aurora" of blurred colour blobs. Static (no animation) and cheap: one
/// painter, one repaint boundary, no widgets rebuilt.
///
/// When an [AmbientTimeScope] is present the gradient also carries a faint
/// time-of-day tint (dawn, midday, evening, night...). Without the scope the
/// background is just the seasonal palette.
class AppBackground extends StatelessWidget {
  const AppBackground({required this.child, this.aurora = true, super.key});

  final Widget child;
  final bool aurora;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final p = palette.palette;
    final tint = AmbientTimeScope.maybeOf(context);
    Color wash(Color base) =>
        tint == null ? base : tint.apply(base, dark: palette.isDark);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wash(p.screenTop), wash(p.screenMid), wash(p.screenBottom)],
        ),
      ),
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (aurora && !MediaQuery.disableAnimationsOf(context))
              const Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(child: _AuroraPaint()),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class _AuroraPaint extends StatelessWidget {
  const _AuroraPaint();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CustomPaint(
      painter: _AuroraPainter(
        primary: palette.primary,
        accent: palette.accent,
        violet: AppColors.purple,
        strength: palette.isDark ? 0.20 : 0.10,
      ),
      size: Size.infinite,
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({
    required this.primary,
    required this.accent,
    required this.violet,
    required this.strength,
  });

  final Color primary;
  final Color accent;
  final Color violet;
  final double strength;

  void _blob(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: strength), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = (w * 0.62).clamp(180.0, 520.0);
    _blob(canvas, Offset(w * 0.12, h * 0.06), r, primary);
    _blob(canvas, Offset(w * 0.95, h * 0.22), r * 0.85, accent);
    _blob(canvas, Offset(w * 0.50, h * 0.75), r, violet);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.primary != primary ||
      old.accent != accent ||
      old.violet != violet ||
      old.strength != strength;
}
