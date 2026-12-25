import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_decorations.dart';

/// Full-screen ambient effects (snow, lights, sparkles, petals, dust, stars,
/// confetti, rain, leaves, lanterns, doves, bokeh and floating icons).
///
/// Cheap by design: one [Ticker], one [CustomPainter] (repainting through
/// `repaint:`, no widget rebuilds), a hard total particle cap, no touch
/// handling (wrap in `IgnorePointer`), and it stops the ticker when the app is
/// in the background or [enabled] is false, so it costs nothing while idle.
///
/// Low-power phones: the overlay watches frame timings. If frames stay slow,
/// it lowers the particle budget (`lowPowerBudget`); when frames are fast
/// again, it restores the normal budget.
class SeasonEffectsOverlay extends StatefulWidget {
  const SeasonEffectsOverlay({required this.effects, required this.enabled, super.key});

  final List<ThemeEffect> effects;
  final bool enabled;

  /// The most particles drawn at once on a normal device.
  static const normalBudget = 90;

  /// The particle budget used when the device renders slowly.
  static const lowPowerBudget = 32;

  @override
  State<SeasonEffectsOverlay> createState() => _SeasonEffectsOverlayState();
}

class _SeasonEffectsOverlayState extends State<SeasonEffectsOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _time = ValueNotifier(0);
  bool _foreground = true;
  int _budget = SeasonEffectsOverlay.normalBudget;
  int _slowFrames = 0;
  int _fastFrames = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  /// Low-power guard: slow frames lower the particle budget; a long run of
  /// fast frames restores it. Uses frame timings only (no plugins, no state).
  void _onTimings(List<FrameTiming> timings) {
    if (timings.isEmpty || !mounted) return;
    var totalMs = 0.0;
    var count = 0;
    var slow = false;
    for (final f in timings) {
      final ms = f.totalSpan.inMicroseconds / 1000.0;
      if (ms <= 0) continue;
      totalMs += ms;
      count++;
      if (ms > 22) slow = true;
    }
    if (count == 0) return;
    final avg = totalMs / count;
    if (slow || avg > 22) {
      _slowFrames++;
      _fastFrames = 0;
    } else if (avg < 14) {
      _fastFrames++;
      _slowFrames = 0;
    }
    if (_slowFrames >= 20 && _budget != SeasonEffectsOverlay.lowPowerBudget) {
      _slowFrames = 0;
      setState(() => _budget = SeasonEffectsOverlay.lowPowerBudget);
    } else if (_fastFrames >= 90 && _budget != SeasonEffectsOverlay.normalBudget) {
      _fastFrames = 0;
      setState(() => _budget = SeasonEffectsOverlay.normalBudget);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SeasonEffectsOverlay old) {
    super.didUpdateWidget(old);
    _sync();
  }

  bool get _shouldRun {
    if (!widget.enabled || widget.effects.isEmpty) return false;
    if (!_foreground) return false;
    // Accessibility: the OS "remove animations" switch turns effects off.
    return !MediaQuery.disableAnimationsOf(context);
  }

  void _sync() {
    if (_shouldRun) {
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration d) => _time.value = d.inMicroseconds / 1e6;

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.effects.isEmpty || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: _EffectsPainter(widget.effects, _time, _budget),
        size: Size.infinite,
        isComplex: true,
      ),
    );
  }
}

/// Deterministic pseudo-random in [0,1) from an integer seed (no state).
double _rnd(int seed) {
  var x = seed * 374761393 + 668265263;
  x = (x ^ (x >> 13)) * 1274126177;
  x = x ^ (x >> 16);
  return (x & 0xFFFFFF) / 0x1000000;
}

class _EffectsPainter extends CustomPainter {
  _EffectsPainter(this.effects, this.time, this.budget) : super(repaint: time);

  final List<ThemeEffect> effects;
  final ValueListenable<double> time;

  /// The most particles drawn in one frame across all effects.
  final int budget;

  final Map<String, TextPainter> _glyphs = {};

  /// Small, shared palettes for festive effects (fixed brand colours).
  static final _confettiColors = [
    AppColors.danger,
    AppColors.gold,
    AppColors.info,
    AppColors.success,
    AppColors.purple,
    AppColors.love,
  ];
  static final _leafColors = [
    AppColors.angry,
    AppColors.goldDeep,
    AppColors.bronze,
    AppColors.gold,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || effects.isEmpty) return;
    final t = time.value;
    // Share the total budget between the active effects so many effects on
    // one theme can never multiply the cost.
    final active = effects.where((e) => e.type != 'none' && e.type != 'lights').length;
    final share = active == 0 ? budget : (budget / active).floor().clamp(1, budget);
    for (var i = 0; i < effects.length; i++) {
      final e = effects[i];
      final n = (share * e.intensity).round().clamp(0, share);
      switch (e.type) {
        case 'snow':
          _snow(canvas, size, e, n, t, i);
        case 'lights':
          _lights(canvas, size, e, t);
        case 'sparkles':
          _sparkles(canvas, size, e, (n * 0.5).round(), t, i);
        case 'petals':
          _petals(canvas, size, e, (n * 0.5).round(), t, i);
        case 'dust':
          _dust(canvas, size, e, (n * 0.6).round(), t, i);
        case 'stars':
          _stars(canvas, size, e, n, t, i);
        case 'confetti':
          _confetti(canvas, size, e, n, t, i);
        case 'rain':
          _rain(canvas, size, e, n, t, i);
        case 'leaves':
          _leaves(canvas, size, e, n, t, i);
        case 'lanterns':
          _lanterns(canvas, size, e, (n * 0.35).round().clamp(0, 12), t, i);
        case 'doves':
          _doves(canvas, size, e, (n * 0.25).round().clamp(0, 8), t, i);
        case 'bokeh':
          _bokeh(canvas, size, e, (n * 0.25).round().clamp(0, 12), t, i);
        case 'icons':
          _icons(canvas, size, e, (n * 0.4).round().clamp(0, 14), t, i);
      }
    }
  }

  void _snow(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final p = Paint()..color = (e.color != null ? Color(e.color!) : AppColors.white).withValues(alpha: 0.85);
    for (var k = 0; k < n; k++) {
      final r = _rnd(k * 7 + salt);
      final speed = (28 + 40 * _rnd(k * 13 + 1)) * e.speed;
      final x0 = _rnd(k * 3 + 2) * s.width;
      final y = ((t * speed) + _rnd(k * 5 + 3) * s.height) % (s.height + 10) - 5;
      final x = x0 + math.sin(t * 0.8 + k) * 14;
      c.drawCircle(Offset(x, y), 1.2 + 2.2 * r, p);
    }
  }

  void _lights(Canvas c, Size s, ThemeEffect e, double t) {
    // A garland along the very top edge; bulbs gently twinkle.
    final palette = [AppColors.danger, AppColors.gold, AppColors.success, AppColors.info];
    final count = (s.width / 34).floor().clamp(6, 40);
    final wire = Paint()
      ..color = AppColors.scrim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()..moveTo(0, 2);
    for (var k = 0; k <= count; k++) {
      final x = s.width * k / count;
      path.quadraticBezierTo(x - s.width / count / 2, 14, x, 4);
    }
    c.drawPath(path, wire);
    for (var k = 0; k < count; k++) {
      final x = s.width * (k + 0.5) / count;
      final base = e.color != null ? Color(e.color!) : palette[k % palette.length];
      final glow = 0.55 + 0.45 * math.sin(t * 2.2 * e.speed + k * 1.3);
      final y = 11.0;
      c.drawCircle(Offset(x, y), 7, Paint()..color = base.withValues(alpha: 0.18 * glow * (0.5 + e.intensity)));
      c.drawCircle(Offset(x, y), 3.2, Paint()..color = base.withValues(alpha: 0.6 + 0.4 * glow));
    }
  }

  void _sparkles(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.goldSheen;
    for (var k = 0; k < n; k++) {
      final x = _rnd(k * 11 + salt) * s.width;
      final y = _rnd(k * 17 + 5) * s.height;
      final phase = _rnd(k * 19 + 7) * 6.28;
      final a = (0.5 + 0.5 * math.sin(t * 1.6 * e.speed + phase)).clamp(0.0, 1.0);
      final r = 1.5 + 2.5 * a;
      final p = Paint()
        ..color = base.withValues(alpha: 0.75 * a)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      c.drawLine(Offset(x - r, y), Offset(x + r, y), p);
      c.drawLine(Offset(x, y - r), Offset(x, y + r), p);
    }
  }

  void _petals(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.petal;
    final p = Paint()..color = base.withValues(alpha: 0.7);
    for (var k = 0; k < n; k++) {
      final speed = (16 + 22 * _rnd(k * 13 + 1)) * e.speed;
      final x = _rnd(k * 3 + 2) * s.width + math.sin(t * 0.6 + k) * 22;
      final y = ((t * speed) + _rnd(k * 5 + 3) * s.height) % (s.height + 20) - 10;
      c.save();
      c.translate(x, y);
      c.rotate(t * 0.5 + k);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 7, height: 4), p);
      c.restore();
    }
  }

  void _dust(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.dust;
    for (var k = 0; k < n; k++) {
      final x = (_rnd(k * 3 + 2) * s.width + t * 4 * e.speed * (0.5 + _rnd(k))) % s.width;
      final y = _rnd(k * 5 + 3) * s.height + math.sin(t * 0.3 + k) * 8;
      c.drawCircle(Offset(x, y), 1 + 1.4 * _rnd(k * 9), Paint()..color = base.withValues(alpha: 0.28));
    }
  }

  void _stars(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.goldSheen;
    for (var k = 0; k < n; k++) {
      final x = _rnd(k * 11 + salt) * s.width;
      final y = _rnd(k * 17 + 5) * s.height * 0.85;
      final phase = _rnd(k * 19 + 7) * 6.28;
      final a = (0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 1.8 * e.speed + phase))).clamp(0.0, 1.0);
      final r = 2.2 + 3.4 * _rnd(k * 23 + 3) * a;
      c.drawCircle(Offset(x, y), r * 2.4, Paint()..color = base.withValues(alpha: 0.12 * a));
      final p = Paint()
        ..color = base.withValues(alpha: 0.95 * a)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      c.drawLine(Offset(x - r, y), Offset(x + r, y), p);
      c.drawLine(Offset(x, y - r), Offset(x, y + r), p);
    }
  }

  void _confetti(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    for (var k = 0; k < n; k++) {
      final r = _rnd(k * 7 + salt);
      final speed = (55 + 70 * _rnd(k * 13 + 1)) * e.speed;
      final x = _rnd(k * 3 + 2) * s.width + math.sin(t * 1.4 + k) * 18;
      final y = ((t * speed) + _rnd(k * 5 + 3) * s.height) % (s.height + 24) - 12;
      final base = e.color != null ? Color(e.color!) : _confettiColors[k % _confettiColors.length];
      c.save();
      c.translate(x, y);
      c.rotate(t * (1.2 + r) + k);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 4 + 3 * r, height: 8 + 4 * _rnd(k * 29)),
          const Radius.circular(1.5),
        ),
        Paint()..color = base.withValues(alpha: 0.85),
      );
      c.restore();
    }
  }

  void _rain(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.info;
    final p = Paint()
      ..color = base.withValues(alpha: 0.30)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < n; k++) {
      final speed = (300 + 220 * _rnd(k * 13 + 1)) * e.speed;
      final len = 10 + 14 * _rnd(k * 7 + salt);
      final x0 = _rnd(k * 3 + 2) * s.width;
      final y = ((t * speed) + _rnd(k * 5 + 3) * s.height) % (s.height + 40) - 20;
      final x = x0 - (y * 0.22) + s.width * 0.11;
      c.drawLine(Offset(x, y), Offset(x - len * 0.22, y + len), p);
    }
  }

  void _leaves(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    for (var k = 0; k < n; k++) {
      final r = _rnd(k * 7 + salt);
      final speed = (22 + 26 * _rnd(k * 13 + 1)) * e.speed;
      final x = _rnd(k * 3 + 2) * s.width + math.sin(t * 0.9 + k) * 26;
      final y = ((t * speed) + _rnd(k * 5 + 3) * s.height) % (s.height + 24) - 12;
      final base = e.color != null ? Color(e.color!) : _leafColors[k % _leafColors.length];
      final w = 4.5 + 3 * r;
      final leaf = Path()
        ..moveTo(0, -w * 1.7)
        ..quadraticBezierTo(w * 1.5, 0, 0, w * 1.7)
        ..quadraticBezierTo(-w * 1.5, 0, 0, -w * 1.7)
        ..close();
      c.save();
      c.translate(x, y);
      c.rotate(t * (0.6 + r) + k);
      c.drawPath(leaf, Paint()..color = base.withValues(alpha: 0.72));
      c.restore();
    }
  }

  void _lanterns(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.goldDeep;
    for (var k = 0; k < n; k++) {
      final r = _rnd(k * 7 + salt);
      final speed = (14 + 14 * _rnd(k * 13 + 1)) * e.speed;
      final x = (0.12 + 0.76 * _rnd(k * 3 + 2)) * s.width + math.sin(t * 0.7 + k) * 16;
      final y = s.height * 1.05 - ((t * speed + _rnd(k * 5 + 3) * s.height * 1.2) % (s.height * 1.3));
      final w = 10 + 4 * r;
      final h = w * 1.35;
      final glow = 0.65 + 0.35 * math.sin(t * 1.5 * e.speed + k * 1.7);
      c.drawCircle(Offset(x, y), w * 2.4, Paint()..color = base.withValues(alpha: 0.13 * glow));
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: w, height: h), Radius.circular(w * 0.36)),
        Paint()..color = base.withValues(alpha: 0.88),
      );
      final core = Paint()..color = AppColors.goldSheen.withValues(alpha: 0.80 * glow);
      c.drawCircle(Offset(x, y), w * 0.26, core);
      final cap = Paint()..color = base.withValues(alpha: 0.95);
      c.drawRect(Rect.fromCenter(center: Offset(x, y - h / 2), width: w * 0.62, height: 2.4), cap);
      c.drawRect(Rect.fromCenter(center: Offset(x, y + h / 2), width: w * 0.62, height: 2.4), cap);
    }
  }

  void _doves(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.white;
    final p = Paint()
      ..color = base.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < n; k++) {
      final dir = (k + salt).isEven ? 1.0 : -1.0;
      final speed = (26 + 22 * _rnd(k * 13 + 1)) * e.speed;
      final span = ((t * speed + _rnd(k * 3 + 2) * s.width) % (s.width + 90)) - 45;
      final x = dir > 0 ? span : s.width - span;
      final y = (0.12 + 0.5 * _rnd(k * 5 + 3)) * s.height + math.sin(t * 0.8 + k) * 10;
      final flap = math.sin(t * 5 * e.speed + k) * 2.6;
      final wing = 7.5 + 3 * _rnd(k * 7 + salt);
      final path = Path()
        ..moveTo(x - wing, y + flap)
        ..quadraticBezierTo(x - wing * 0.45, y - 4 - flap, x, y)
        ..quadraticBezierTo(x + wing * 0.45, y - 4 - flap, x + wing, y + flap);
      c.save();
      if (dir < 0) {
        c.translate(x, y);
        c.scale(-1, 1);
        c.translate(-x, -y);
      }
      c.drawPath(path, p);
      c.restore();
    }
  }

  void _bokeh(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final base = e.color != null ? Color(e.color!) : AppColors.goldSheen;
    for (var k = 0; k < n; k++) {
      final r = 12 + 24 * _rnd(k * 7 + salt);
      final speed = (5 + 7 * _rnd(k * 13 + 1)) * e.speed;
      final x = (_rnd(k * 3 + 2) * s.width + t * speed * 2) % s.width;
      final y = s.height - ((t * speed + _rnd(k * 5 + 3) * s.height) % (s.height + 60)) + 30;
      final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [base.withValues(alpha: 0.16), base.withValues(alpha: 0.05), base.withValues(alpha: 0)],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(rect);
      c.drawCircle(rect.center, r, paint);
    }
  }

  void _icons(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final key = e.value ?? 'auto_awesome';
    final icon = seasonIcons[key] ?? Icons.auto_awesome_rounded;
    final base = e.color != null ? Color(e.color!) : AppColors.goldSheen;
    final size = 16 + 8 * e.intensity;
    final tp = _glyphs.putIfAbsent(
      '$key|$size|${base.toARGB32()}',
      () => TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: size,
            color: base.withValues(alpha: 0.55),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    for (var k = 0; k < n; k++) {
      final speed = (16 + 16 * _rnd(k * 13 + 1)) * e.speed;
      final x = _rnd(k * 3 + 2) * s.width + math.sin(t * 0.6 + k) * 20;
      final y = s.height + 24 - ((t * speed + _rnd(k * 5 + 3) * (s.height + 40)) % (s.height + 60));
      c.save();
      c.translate(x, y);
      c.rotate(math.sin(t * 0.7 + k) * 0.35);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_EffectsPainter old) => old.effects != effects || old.budget != budget;
}
