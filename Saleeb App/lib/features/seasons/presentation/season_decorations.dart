import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Icon names a theme may reference (a whitelist, so JSON can never name an
/// arbitrary glyph). Used by `icon` decorations, `pattern`/`border` motifs and
/// the `icons` effect.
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
  'church': Icons.church_rounded,
  'celebration': Icons.celebration_rounded,
  'local_florist': Icons.local_florist_rounded,
  'favorite': Icons.favorite_rounded,
  'music_note': Icons.music_note_rounded,
  'auto_stories': Icons.auto_stories_rounded,
  'emoji_events': Icons.emoji_events_rounded,
  'nights_stay': Icons.nights_stay_rounded,
  'cloud': Icons.cloud_rounded,
  'redeem': Icons.redeem_rounded,
  'cake': Icons.cake_rounded,
  'bell': Icons.notifications_active_rounded,
  'crown': Icons.workspace_premium_rounded,
  'palm': Icons.park_rounded,
  'waves': Icons.waves_rounded,
  'lightbulb': Icons.lightbulb_rounded,
  'candle': Icons.emoji_objects_rounded,
};

/// Decoration kinds a theme may use.
const seasonDecorationKinds = ['icon', 'cross', 'image', 'pattern', 'border', 'ribbon'];

AlignmentGeometry _align(String a) => switch (a) {
  'topStart' => AlignmentDirectional.topStart,
  'bottomStart' => AlignmentDirectional.bottomStart,
  'bottomEnd' => AlignmentDirectional.bottomEnd,
  'center' => Alignment.center,
  _ => AlignmentDirectional.topEnd,
};

TextPainter _glyph(IconData icon, double size, Color color) => TextPainter(
  text: TextSpan(
    text: String.fromCharCode(icon.codePoint),
    style: TextStyle(
      fontFamily: icon.fontFamily,
      package: icon.fontPackage,
      fontSize: size,
      color: color,
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout();

/// Soft seasonal ornaments (corner icons, a cross, a seasonal image, repeating
/// patterns, edge borders and corner ribbons) drawn behind the content. Purely
/// decorative: ignores touches and is excluded from accessibility.
///
/// Ornaments scale with the available width so they never crowd a compact
/// phone or look lost on a wide screen.
class SeasonDecorationLayer extends StatelessWidget {
  const SeasonDecorationLayer({required this.decorations, super.key});

  final List<ThemeDecoration> decorations;

  @override
  Widget build(BuildContext context) {
    if (decorations.isEmpty) return const SizedBox.shrink();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
              final height = constraints.maxHeight.isFinite ? constraints.maxHeight : MediaQuery.sizeOf(context).height;
              final factor = (width / 420).clamp(0.55, 1.3).toDouble();
              return Stack(
                fit: StackFit.expand,
                children: [
                  for (final d in decorations) _buildOne(context, d, factor, width, height, rtl),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOne(BuildContext context, ThemeDecoration d, double factor, double width, double height, bool rtl) {
    final color = d.color != null ? Color(d.color!) : AppColors.gold;
    switch (d.kind) {
      case 'pattern':
        final icon = seasonIcons[d.value] ?? Icons.auto_awesome_rounded;
        return CustomPaint(
          painter: _PatternPainter(icon, color.withValues(alpha: d.opacity), d.size * factor, width, height),
        );
      case 'border':
        final icon = seasonIcons[d.value] ?? Icons.auto_awesome_rounded;
        return CustomPaint(
          painter: _BorderPainter(
            icon,
            color.withValues(alpha: d.opacity),
            d.size * factor,
            width,
            edges: switch (d.alignment) {
              'topStart' || 'topEnd' => _Edge.top,
              'bottomStart' || 'bottomEnd' => _Edge.bottom,
              _ => _Edge.both,
            },
          ),
        );
      case 'ribbon':
        final corner = _corner(d.alignment, rtl);
        final side = (width * 0.42).clamp(72.0, 220.0) * factor;
        return Align(
          alignment: Alignment(
            corner.right ? 1 : -1,
            corner.bottom ? 1 : -1,
          ),
          child: CustomPaint(
            size: Size.square(side),
            painter: _RibbonPainter(color.withValues(alpha: d.opacity.clamp(0.2, 0.9)), corner.right, corner.bottom),
          ),
        );
      default:
        return Align(
          alignment: _align(d.alignment),
          child: Padding(
            padding: EdgeInsets.all(10 * factor),
            child: Opacity(opacity: d.opacity, child: _one(d, factor)),
          ),
        );
    }
  }

  ({bool right, bool bottom}) _corner(String alignment, bool rtl) => switch (alignment) {
    'topStart' => (right: rtl, bottom: false),
    'bottomStart' => (right: rtl, bottom: true),
    'bottomEnd' => (right: !rtl, bottom: true),
    'center' => (right: false, bottom: false),
    _ => (right: !rtl, bottom: false),
  };

  Widget _one(ThemeDecoration d, double factor) {
    final color = d.color != null ? Color(d.color!) : AppColors.gold;
    final size = d.size * factor;
    switch (d.kind) {
      case 'cross':
        return CustomPaint(size: Size.square(size), painter: _CrossPainter(color));
      case 'glow':
        return CustomPaint(size: Size.square(size * 1.6), painter: _GlowPainter(color));
      case 'image':
        if (d.value.isEmpty) return const SizedBox.shrink();
        Widget err(BuildContext _, Object _, StackTrace? _) => const SizedBox.shrink();
        if (d.value.startsWith('assets/')) {
          return Image.asset(d.value, width: size, height: size, fit: BoxFit.contain, errorBuilder: err);
        }
        if (!kIsWeb && !d.value.startsWith('http')) {
          return Image.file(File(d.value), width: size, height: size, fit: BoxFit.contain, errorBuilder: err);
        }
        return Image.network(d.value, width: size, height: size, fit: BoxFit.contain, errorBuilder: err);
      default:
        return Icon(seasonIcons[d.value] ?? Icons.auto_awesome_rounded, size: size, color: color);
    }
  }
}

/// Repeats a small motif over the whole layer at low opacity (one painter).
class _PatternPainter extends CustomPainter {
  _PatternPainter(this.icon, this.color, this.size, this.width, this.height);

  final IconData icon;
  final Color color;
  final double size;
  final double width;
  final double height;

  static const _maxGlyphs = 180;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width.isFinite && s.width > 0 ? s.width : width;
    final h = s.height.isFinite && s.height > 0 ? s.height : height;
    final glyphSize = size.clamp(14.0, 80.0);
    final step = (glyphSize * 2.6).clamp(34.0, 180.0);
    final cols = (w / step).ceil().clamp(2, 14);
    final rows = (h / step).ceil().clamp(2, 16);
    final tp = _glyph(icon, glyphSize, color);
    var drawn = 0;
    for (var r = 0; r < rows && drawn < _maxGlyphs; r++) {
      for (var c = 0; c < cols && drawn < _maxGlyphs; c++) {
        final stagger = r.isOdd ? step / 2 : 0.0;
        final x = c * (w / cols) + (w / cols - glyphSize) / 2 + stagger - step / 4;
        final y = r * (h / rows) + (h / rows - glyphSize) / 2;
        tp.paint(canvas, Offset(x, y));
        drawn++;
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) =>
      old.icon != icon || old.color != color || old.size != size || old.width != width || old.height != height;
}

enum _Edge { top, bottom, both }

/// A repeating motif row along the top and/or bottom edge (one painter).
class _BorderPainter extends CustomPainter {
  _BorderPainter(this.icon, this.color, this.size, this.width, {required this.edges});

  final IconData icon;
  final Color color;
  final double size;
  final double width;
  final _Edge edges;

  @override
  void paint(Canvas canvas, Size s) {
    if (s.isEmpty && width <= 0) return;
    final w = s.width.isFinite && s.width > 0 ? s.width : width;
    final glyphSize = size.clamp(12.0, 48.0);
    final step = glyphSize * 1.9;
    final count = (w / step).floor().clamp(1, 60);
    final tp = _glyph(icon, glyphSize, color);
    final total = count * step;
    final start = (w - total) / 2 + (step - glyphSize) / 2;
    final pad = 6.0 + glyphSize * 0.15;
    void row(double y) {
      for (var k = 0; k < count; k++) {
        tp.paint(canvas, Offset(start + k * step, y));
      }
    }

    if (edges == _Edge.top || edges == _Edge.both) row(pad);
    if (edges == _Edge.bottom || edges == _Edge.both) row(s.height - glyphSize - pad);
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.icon != icon || old.color != color || old.size != size || old.width != width || old.edges != edges;
}

/// A diagonal corner ribbon band.
class _RibbonPainter extends CustomPainter {
  _RibbonPainter(this.color, this.right, this.bottom);

  final Color color;
  final bool right;
  final bool bottom;

  @override
  void paint(Canvas canvas, Size s) {
    final l = s.shortestSide;
    if (l <= 0) return;
    canvas.save();
    final dx = right ? s.width - l : 0.0;
    final dy = bottom ? s.height - l : 0.0;
    canvas.translate(dx, dy);
    if (right) {
      canvas.translate(l, 0);
      canvas.scale(-1, 1);
    }
    if (bottom) {
      canvas.translate(0, l);
      canvas.scale(1, -1);
    }
    // Outer band: a triangle hugging the top-left corner of the local square.
    final band = l * 0.62;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(band, 0)
      ..lineTo(0, band)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    // Thin inner highlight parallel to the cut edge.
    final inset = band * 0.16;
    canvas.drawLine(
      Offset(0, band - inset),
      Offset(band - inset, 0),
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.40)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.color != color || old.right != right || old.bottom != bottom;
}

/// A soft radial halo used as a warm seasonal light behind content.
class _GlowPainter extends CustomPainter {
  const _GlowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.shortestSide / 2;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: s.center(Offset.zero), radius: r));
    canvas.drawCircle(s.center(Offset.zero), r, paint);
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.color != color;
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
