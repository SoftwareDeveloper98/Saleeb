import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Full-screen ambient effects (snow, lights, sparkles, petals, dust).
///
/// Cheap by design: one [Ticker], one [CustomPainter] (repainting through
/// `repaint:`, no widget rebuilds), a hard particle cap, no touch handling
/// (wrap in `IgnorePointer`), and it stops the ticker when the app is in the
/// background or [enabled] is false, so it costs nothing while idle.
class SeasonEffectsOverlay extends StatefulWidget {
  const SeasonEffectsOverlay({required this.effects, required this.enabled, super.key});

  final List<ThemeEffect> effects;
  final bool enabled;

  @override
  State<SeasonEffectsOverlay> createState() => _SeasonEffectsOverlayState();
}

class _SeasonEffectsOverlayState extends State<SeasonEffectsOverlay> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _time = ValueNotifier(0);
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
        painter: _EffectsPainter(widget.effects, _time),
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
  _EffectsPainter(this.effects, this.time) : super(repaint: time);

  final List<ThemeEffect> effects;
  final ValueListenable<double> time;

  static const _maxParticles = 70;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    for (var i = 0; i < effects.length; i++) {
      final e = effects[i];
      final n = (_maxParticles * e.intensity).round().clamp(0, _maxParticles);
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
      }
    }
  }

  void _snow(Canvas c, Size s, ThemeEffect e, int n, double t, int salt) {
    final p = Paint()..color = (e.color != null ? Color(e.color!) : Colors.white).withValues(alpha: 0.85);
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
    const palette = [Color(0xFFE53935), Color(0xFFFFC107), Color(0xFF43A047), Color(0xFF1E88E5)];
    final count = (s.width / 34).floor().clamp(6, 40);
    final wire = Paint()
      ..color = const Color(0x66000000)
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
    final base = e.color != null ? Color(e.color!) : const Color(0xFFFFD54F);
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
    final base = e.color != null ? Color(e.color!) : const Color(0xFFF8BBD0);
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
    final base = e.color != null ? Color(e.color!) : const Color(0xFFBDBDBD);
    for (var k = 0; k < n; k++) {
      final x = (_rnd(k * 3 + 2) * s.width + t * 4 * e.speed * (0.5 + _rnd(k))) % s.width;
      final y = _rnd(k * 5 + 3) * s.height + math.sin(t * 0.3 + k) * 8;
      c.drawCircle(Offset(x, y), 1 + 1.4 * _rnd(k * 9), Paint()..color = base.withValues(alpha: 0.28));
    }
  }

  @override
  bool shouldRepaint(_EffectsPainter old) => old.effects != effects;
}
