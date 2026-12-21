import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Icon names a theme may reference (a whitelist, so JSON can never name an
/// arbitrary glyph).
const seasonIcons = <String, IconData>{
  'ac_unit': Icons.ac_unit_rounded,
  'star': Icons.star_rounded,
  'water_drop': Icons.water_drop_rounded,
  'eco': Icons.eco_rounded,
  'wb_sunny': Icons.wb_sunny_rounded,
  'spa': Icons.spa_rounded,
  'auto_awesome': Icons.auto_awesome_rounded,
  'light_mode': Icons.light_mode_rounded,
  'local_fire_department': Icons.local_fire_department_rounded,
};

AlignmentGeometry _align(String a) => switch (a) {
  'topStart' => AlignmentDirectional.topStart,
  'bottomStart' => AlignmentDirectional.bottomStart,
  'bottomEnd' => AlignmentDirectional.bottomEnd,
  'center' => Alignment.center,
  _ => AlignmentDirectional.topEnd,
};

/// Soft seasonal ornaments (corner icons, a cross, a seasonal image) drawn
/// behind the content. Purely decorative: ignores touches and is excluded
/// from accessibility.
class SeasonDecorationLayer extends StatelessWidget {
  const SeasonDecorationLayer({required this.decorations, super.key});

  final List<ThemeDecoration> decorations;

  @override
  Widget build(BuildContext context) {
    if (decorations.isEmpty) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            children: [
              for (final d in decorations)
                Align(
                  alignment: _align(d.alignment),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Opacity(opacity: d.opacity, child: _one(d)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _one(ThemeDecoration d) {
    final color = d.color != null ? Color(d.color!) : AppColors.gold;
    switch (d.kind) {
      case 'cross':
        return CustomPaint(size: Size.square(d.size), painter: _CrossPainter(color));
      case 'image':
        if (d.value.isEmpty) return const SizedBox.shrink();
        Widget err(BuildContext _, Object _, StackTrace? _) => const SizedBox.shrink();
        if (d.value.startsWith('assets/')) {
          return Image.asset(d.value, width: d.size, height: d.size, fit: BoxFit.contain, errorBuilder: err);
        }
        if (!kIsWeb && !d.value.startsWith('http')) {
          return Image.file(File(d.value), width: d.size, height: d.size, fit: BoxFit.contain, errorBuilder: err);
        }
        return Image.network(d.value, width: d.size, height: d.size, fit: BoxFit.contain, errorBuilder: err);
      default:
        return Icon(seasonIcons[d.value] ?? Icons.auto_awesome_rounded, size: d.size, color: color);
    }
  }
}

/// A plain Coptic-style equal-armed cross (a generic ornament; the app logo is
/// never redrawn).
class _CrossPainter extends CustomPainter {
  const _CrossPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    final w = s.width * 0.22;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: s.center(Offset.zero), width: w, height: s.height), Radius.circular(w / 4)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: s.center(Offset.zero), width: s.width, height: w), Radius.circular(w / 4)), p);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => old.color != color;
}
