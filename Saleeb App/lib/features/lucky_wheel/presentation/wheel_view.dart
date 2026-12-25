import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_icons.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_skin.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// The wheel itself: segments, labels, icons, border, centre hub and pointer.
///
/// It is a pure function of (prizes, style, [angle]). It never chooses a
/// result; callers rotate it to the angle that `WheelEngine.targetAngle`
/// computed for the prize the selection service already drew.
class WheelView extends StatelessWidget {
  const WheelView({required this.prizes, required this.style, required this.angle, required this.arabic, this.size = 300, this.now, super.key});

  final List<WheelPrize> prizes;
  final WheelStyle style;

  /// Rotation in radians (clockwise).
  final double angle;
  final bool arabic;
  final double size;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final s = size * style.sizeScale;
    final pointer = Color(style.pointerColor ?? 0xFFC9A227);
    return SizedBox(
      width: s,
      height: s + 18,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 18,
            child: Transform.rotate(
              angle: angle,
              child: CustomPaint(
                size: Size.square(s),
                painter: _WheelPainter(prizes: prizes, style: style, arabic: arabic, now: now ?? DateTime.now(), dir: Directionality.of(context)),
              ),
            ),
          ),
          // Centre hub (does not rotate).
          Positioned(
            top: 18 + s / 2 - 26,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(style.centerColor ?? 0xFF7A1650),
                border: Border.all(color: Color(style.borderColor ?? 0xFFC9A227), width: 4),
                boxShadow: const [BoxShadow(blurRadius: 6, color: AppColors.black26)],
              ),
              child: Icon(Icons.star_rounded, color: readableOn(Color(style.centerColor ?? 0xFF7A1650)), size: 24),
            ),
          ),
          // Pointer.
          Positioned(top: 0, child: CustomPaint(size: const Size(34, 40), painter: _PointerPainter(pointer))),
        ],
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width / 2, s.height)
      ..close();
    canvas.drawShadow(path, AppColors.black, 3, false);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, Paint()..color = AppColors.white..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.color != color;
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.prizes, required this.style, required this.arabic, required this.now, required this.dir});

  final List<WheelPrize> prizes;
  final WheelStyle style;
  final bool arabic;
  final DateTime now;
  final TextDirection dir;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.width / 2;
    final border = Color(style.borderColor ?? 0xFFC9A227);
    final bg = Color(style.backgroundColor ?? 0xFFFFF6EC);
    final n = prizes.length;
    canvas.drawCircle(c, radius, Paint()..color = border);
    final inner = radius - 10;
    canvas.drawCircle(c, inner, Paint()..color = bg);
    if (n == 0) return;
    final colors = (style.segmentColors.isEmpty ? defaultSegmentColors : style.segmentColors).map(Color.new).toList();
    final sweep = 2 * math.pi / n;
    final rect = Rect.fromCircle(center: c, radius: inner);
    for (var i = 0; i < n; i++) {
      var col = colors[i % colors.length];
      // Avoid the last and first segments sharing a colour.
      if (i == n - 1 && n > 1 && colors.length > 1 && col == colors[0] && n % colors.length == 1) {
        col = colors[(i + 1) % colors.length];
      }
      if (colors.length == 1 && i.isOdd) col = Color.lerp(col, AppColors.white, 0.25)!;
      // Segment 0 is centred under the pointer at angle 0, so offset by -90deg and half a sweep.
      final start = -math.pi / 2 + i * sweep;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = col);
      canvas.drawArc(rect, start, sweep, true, Paint()..color = AppColors.white.withValues(alpha: 0.55)..style = PaintingStyle.stroke..strokeWidth = 1.5);
      final prize = prizes[i];
      final soldOut = !prize.isTryAgain && !prize.winnable(now);
      final fg = readableOn(col, style.textColor == null ? null : Color(style.textColor!));
      _label(canvas, c, inner, start + sweep / 2, prize, fg.withValues(alpha: soldOut ? 0.5 : 1), sweep);
      if (soldOut) {
        canvas.drawArc(rect, start, sweep, true, Paint()..color = AppColors.black.withValues(alpha: 0.28));
      }
    }
    // Decorative dots on the rim.
    final dots = n * 2;
    for (var i = 0; i < dots; i++) {
      final a = i * 2 * math.pi / dots;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (radius - 5), 2.4, Paint()..color = AppColors.white.withValues(alpha: 0.9));
    }
  }

  void _label(Canvas canvas, Offset c, double r, double mid, WheelPrize prize, Color fg, double sweep) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(mid);
    // Icon near the rim, text towards the centre, both along the radius.
    final icon = wheelIcon(prize.icon);
    final iconSize = (r * 0.17).clamp(14.0, 30.0);
    final ip = TextPainter(
      text: TextSpan(text: String.fromCharCode(icon.codePoint), style: TextStyle(fontSize: iconSize, fontFamily: icon.fontFamily, package: icon.fontPackage, color: fg)),
      textDirection: TextDirection.ltr,
    )..layout();
    ip.paint(canvas, Offset(r * 0.80 - ip.width / 2, -ip.height / 2));
    final name = arabic ? (prize.nameAr.isEmpty ? prize.nameEn : prize.nameAr) : (prize.nameEn.isEmpty ? prize.nameAr : prize.nameEn);
    final maxW = r * 0.52;
    final fontSize = ((sweep * r * 0.30).clamp(9.0, 15.0)) * style.fontScale;
    final tp = TextPainter(
      text: TextSpan(text: name, style: TextStyle(fontSize: fontSize, color: fg, fontWeight: FontWeight.w800, fontFamily: 'Cairo')),
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
      textAlign: TextAlign.center,
    )..layout(maxWidth: maxW);
    tp.paint(canvas, Offset(r * 0.28 + (maxW - tp.width) / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.prizes != prizes || old.style != style || old.arabic != arabic || old.now.day != now.day;
}
