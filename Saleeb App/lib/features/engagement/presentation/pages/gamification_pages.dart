import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/animated_counter.dart';
import 'package:saleeb_app/core/widgets/celebration.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/engagement/domain/engagement_domain.dart';
import 'package:saleeb_app/features/engagement/presentation/engagement_cubits.dart';


class SpinPage extends StatefulWidget {
  const SpinPage({super.key});

  @override
  State<SpinPage> createState() => _SpinPageState();
}

class _SpinPageState extends State<SpinPage> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late Animation<double> _turn = const AlwaysStoppedAnimation(0);
  SpinResult? _result;
  bool _spinning = false;
  double _rest = 0;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _spin(SpinCubit cubit, int segments) async {
    setState(() => _spinning = true);
    final r = await sl<EngagementRepository>().spin(cubit.userId);
    if (!mounted) return;
    final res = r.valueOrNull;
    if (res == null) {
      setState(() => _spinning = false);
      showFailure(context, r.failureOrNull!);
      return;
    }
    final seg = 2 * math.pi / segments;
    final target = 5 * 2 * math.pi + (2 * math.pi - (res.segmentIndex + .5) * seg);
    _turn = Tween<double>(begin: 0, end: target).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.reset();
    await _anim.forward();
    if (!mounted) return;
    _rest = target;
    setState(() {
      _spinning = false;
      _result = res;
    });
    cubit.load();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SpinCubit(sl<EngagementRepository>(), context.me.id)..load(),
    child: SaleebPage(
      title: context.t('spin.title'),
      onBack: context.backOrHome,
      child: AsyncView<SpinCubit, SpinStatus>(
        builder: (context, s, _) {
          final student = context.me.isStudent;
          final cubit = context.read<SpinCubit>();
          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: SizedBox(
                      width: 280,
                      height: 300,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: AnimatedBuilder(
                              animation: _anim,
                              builder: (_, _) => Transform.rotate(
                                angle: _anim.isAnimating || _anim.isCompleted ? _turn.value : _rest,
                                child: CustomPaint(size: const Size(280, 280), painter: _WheelPainter(s.segments)),
                              ),
                            ),
                          ),
                          Icon(Icons.arrow_drop_down_rounded, size: 52, color: AppColors.wineDark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_result != null)
                    PopIn(
                      child: Center(
                        child: _result!.points > 0
                            ? AnimatedCounter(
                                value: _result!.points,
                                prefix: '+',
                                suffix: ' ${context.t('common.stafro')}',
                                style: AppText.h1.copyWith(color: AppColors.wine),
                              )
                            : Text(context.t('spin.nothing'), style: AppText.h2),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (!student)
                    Center(child: Text(context.t('spin.studentsOnly'), style: AppText.bodyMuted))
                  else if (s.canSpin)
                    PrimaryButton(
                      gold: true,
                      icon: Icons.casino_outlined,
                      loading: _spinning,
                      label: context.t('spin.spin'),
                      onPressed: _spinning ? null : () => _spin(cubit, s.segments.length),
                    )
                  else
                    Center(
                      child: Text(
                        context.t('spin.comeBack', {'time': s.nextAt == null ? '' : context.l10n.dayMonth(s.nextAt!)}),
                        style: AppText.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
              if (_result != null && _result!.points > 0) const IgnorePointer(child: CelebrationLayer()),
            ],
          );
        },
      ),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.points);

  final List<int> points;

  static final _colors = [AppColors.wine, AppColors.gold, AppColors.purple, AppColors.goldLight];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final seg = 2 * math.pi / points.length;
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < points.length; i++) {
      final start = -math.pi / 2 + i * seg;
      canvas.drawArc(rect, start, seg, true, Paint()..color = _colors[i % _colors.length]);
      final tp = TextPainter(
        text: TextSpan(
          text: '${points[i]}',
          style: TextStyle(
            color: i % 4 == 1 || i % 4 == 3 ? AppColors.wineDark : AppColors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final a = start + seg / 2;
      final p = c + Offset(math.cos(a), math.sin(a)) * (r * .68);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = AppColors.wineDark);
    canvas.drawCircle(c, 14, Paint()..color = AppColors.wineDark);
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.points != points;
}
