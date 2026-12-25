import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/floating_draggable.dart' show FloatingPos, PromoPresenter;
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaign_cubit.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_countdown.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_look.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_wheel_dock.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// The animated wheel button itself. Pure presentation: it knows nothing
/// about schedules or users, so the home screen, the admin live preview and
/// the campaign page all use this one component.
class HotWheelBadge extends StatefulWidget {
  const HotWheelBadge({
    required this.appearance,
    required this.look,
    this.size,
    this.label,
    this.badge,
    this.countdown,
    this.animate = true,
    this.dimmed = false,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  final HotAppearance appearance;
  final HotLook look;

  /// Overrides `appearance.size` (responsive scaling).
  final double? size;

  /// Short promotional label under the wheel.
  final String? label;

  /// The corner badge ("HOT"). Null hides it (normal appearance).
  final String? badge;

  /// A countdown (or any small widget) shown under the wheel.
  final Widget? countdown;
  final bool animate;

  /// A calmer look (teaser / normal shortcut).
  final bool dimmed;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<HotWheelBadge> createState() => _HotWheelBadgeState();
}

class _HotWheelBadgeState extends State<HotWheelBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _period);
  bool _running = false;

  Duration get _period => Duration(milliseconds: (2400 / widget.appearance.speed).round());

  bool _wantsMotion(BuildContext context) => widget.animate && !widget.dimmed && widget.appearance.animation != HotAnimation.none && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(HotWheelBadge old) {
    super.didUpdateWidget(old);
    _c.duration = _period;
    _sync();
  }

  void _sync() {
    final want = _wantsMotion(context);
    if (want && !_running) {
      _c.repeat();
      _running = true;
    } else if (!want && _running) {
      _c.stop();
      _running = false;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool _has(HotAnimation kind) => widget.appearance.animation == HotAnimation.all || widget.appearance.animation == kind;

  @override
  Widget build(BuildContext context) {
    final a = widget.appearance;
    final look = widget.look;
    final size = widget.size ?? a.size;
    final wheel = AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _running ? _c.value : 0.0;
        final s = math.sin(2 * math.pi * t);
        final g = _has(HotAnimation.glow) || _has(HotAnimation.pulse) ? (0.5 + 0.5 * s) : 0.5;
        final scale = _has(HotAnimation.pulse) && _running ? 1 + 0.05 * s : 1.0;
        final dy = _has(HotAnimation.bounce) && _running ? -5 * s.abs() : 0.0;
        final spin = _has(HotAnimation.rotate) && _running ? t * 2 * math.pi : 0.0;
        final glowAlpha = widget.dimmed ? 0.18 : 0.30 + 0.45 * g;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: look.background,
                border: Border.all(color: look.border, width: math.max(2.5, size / 28)),
                boxShadow: [
                  BoxShadow(color: look.glow.withValues(alpha: glowAlpha), blurRadius: 12 + 16 * g, spreadRadius: 1 + 3 * g),
                  if (a.elevation > 0) BoxShadow(color: AppColors.black.withValues(alpha: 0.28), blurRadius: a.elevation * 1.5, offset: Offset(0, a.elevation / 2)),
                ],
              ),
              child: ClipOval(
                child: a.image != null && a.image!.isNotEmpty
                    ? AppImage(a.image!, width: size, height: size)
                    : Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.rotate(angle: spin, child: CustomPaint(size: Size.square(size), painter: _MiniWheelPainter(look.segments, look.icon, dimmed: widget.dimmed))),
                          Container(
                            width: size * 0.22,
                            height: size * 0.22,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: look.border, border: Border.all(color: look.icon, width: 2)),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );

    final pill = widget.countdown;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: math.max(size, 120)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  wheel,
                  if (widget.badge != null && widget.badge!.isNotEmpty)
                    PositionedDirectional(
                      top: -4,
                      end: -8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppColors.danger, AppColors.warning]),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.white, width: 1.5),
                          boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 4, offset: Offset(0, 2))],
                        ),
                        child: Text(widget.badge!, style: const TextStyle(color: AppColors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
                      ),
                    ),
                ],
              ),
              if (pill != null)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: look.background.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(12), border: Border.all(color: look.border, width: 1.2)),
                  child: DefaultTextStyle(style: AppText.caption.copyWith(color: look.icon, fontWeight: FontWeight.w800), child: pill),
                ),
              if (widget.label != null && widget.label!.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: look.icon.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(10)),
                  child: Text(widget.label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: look.text, fontWeight: FontWeight.w700, fontSize: 11)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniWheelPainter extends CustomPainter {
  _MiniWheelPainter(this.colors, this.line, {required this.dimmed});

  final List<Color> colors;
  final Color line;
  final bool dimmed;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const n = 8;
    final rect = Rect.fromCircle(center: c, radius: r * 0.9);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < n; i++) {
      paint.color = colors[i % colors.length].withValues(alpha: dimmed ? 0.75 : 1);
      canvas.drawArc(rect, i * 2 * math.pi / n - math.pi / 2, 2 * math.pi / n, true, paint);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = line.withValues(alpha: 0.7);
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n - math.pi / 2;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r * 0.9, stroke);
    }
  }

  @override
  bool shouldRepaint(_MiniWheelPainter old) => old.colors != colors || old.line != line || old.dimmed != dimmed;
}

/// Floats the campaign widget over the Home Screen. Drop it in a `Stack`
/// (`Positioned.fill(child: HotWheelFloatingHost(user: …))`); it is the only
/// place that decides *whether* to show, and everything it needs comes from
/// [HotCampaignCubit]. It sits above page content and is not part of the
/// bottom navigation (the shell draws that below the page).
class HotWheelFloatingHost extends StatefulWidget {
  const HotWheelFloatingHost({required this.user, super.key});

  final AppUser user;

  @override
  State<HotWheelFloatingHost> createState() => _HotWheelFloatingHostState();
}

class _HotWheelFloatingHostState extends State<HotWheelFloatingHost> with WidgetsBindingObserver {
  late final HotCampaignCubit _cubit = HotCampaignCubit(sl<HotCampaignRepository>(), widget.user)..start();

  /// Kept while the exit animation plays, then dropped.
  Widget? _lastChild;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Returning from the background re-checks immediately: time passed while
  /// the app slept is real time (the trusted clock is monotonic), so a
  /// campaign that ended meanwhile disappears and one that started appears.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _cubit.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit.close();
    super.dispose();
  }

  /// First position (until the user drags it): the admin's configured corner,
  /// as a fraction of the free area. The old fixed offsets are honoured.
  FloatingPos _default(HotAppearance a, TextDirection d, Size area, Size child) {
    final rtl = d == TextDirection.rtl;
    final end = a.position == HotPosition.bottomEnd || a.position == HotPosition.centerEnd || a.position == HotPosition.topEnd;
    final rx = math.max(1.0, area.width - child.width);
    final ry = math.max(1.0, area.height - child.height);
    final right = end != rtl;
    final fx = right ? 1 - a.offsetX / rx : a.offsetX / rx;
    final fy = switch (a.position) {
      HotPosition.topEnd || HotPosition.topStart => (a.offsetY + 56) / ry,
      HotPosition.centerEnd || HotPosition.centerStart => 0.5,
      _ => 1 - a.offsetY / ry,
    };
    return FloatingPos(fx.clamp(0.0, 1.0), fy.clamp(0.0, 1.0));
  }

  void _open(HotCampaignView? v) {
    if (v != null) {
      _cubit.clicked(v);
      context.push('${AppRoutes.spin}?hot=${Uri.encodeQueryComponent(v.campaign.id)}');
    } else {
      context.push(AppRoutes.spin); // the normal wheel
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HotCampaignCubit, HotCampaignState>(
      bloc: _cubit,
      builder: (context, st) {
        final f = st.floating;
        final now = _cubit.now();
        // Hide at the exact end even if the refresh has not run yet.
        final active = f.active != null && f.active!.activeAt(now) ? f.active : null;
        final teaser = active == null && f.teaser?.window != null && f.teaser!.window!.start.isAfter(now) ? f.teaser : null;
        final lingering = active == null && teaser == null ? f.lingering : null;
        final v = active ?? teaser ?? lingering;
        if (v == null) {
          final last = _lastChild;
          if (last == null) return const SizedBox.shrink();
          return SafeArea(
            left: false,
            right: false,
            child: PromoPresenter(visible: false, rolling: false, onExited: () => mounted ? setState(() => _lastChild = null) : null, child: last),
          );
        }
        final c = v.campaign;
        final a = c.appearance;
        final season = context.watch<SeasonCubit>().state;
        final look = HotLook.resolve(a, season);
        final mq = MediaQuery.of(context);
        final dir = Directionality.of(context);
        final w = mq.size.width;
        final scale = (mq.size.height < 480 ? 0.8 : 1.0) * (w >= 1000 ? 1.2 : (w >= 700 ? 1.1 : 1.0));
        final size = a.size * scale;
        final isActive = active != null;
        final isTeaser = teaser != null;

        Widget? pill;
        if (isActive && a.showCountdown) {
          pill = HotCountdown(target: v.window!.end, now: _cubit.now, onDone: _cubit.refresh);
        } else if (isTeaser) {
          pill = FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${context.t('hot.startsIn')} '),
                HotCountdown(target: v.window!.start, now: _cubit.now, onDone: _cubit.refresh),
              ],
            ),
          );
        }
        final promo = c.subtitle(context).isNotEmpty ? c.subtitle(context) : c.title(context);
        final dock = HotWheelDock(
          key: ValueKey('dock-${c.id}'),
          appearance: a,
          look: look,
          size: math.min(size, math.min(mq.size.width, mq.size.height) * 0.36),
          defaultPos: _default(a, dir, Size(mq.size.width, mq.size.height), Size(size, size)),
          storageKey: 'hot_wheel_dock_${widget.user.id}',
          load: sl<LocalStorage>().readJson,
          save: (k, j) => sl<LocalStorage>().writeJson(k, j),
          badge: isActive ? a.badgeText : (isTeaser ? context.t('hot.soon') : null),
          label: isActive ? promo : (isTeaser ? c.title(context) : context.t('hot.wheelShortcut')),
          countdown: pill,
          dimmed: !isActive,
          animate: season.effectsOn || isActive,
          semanticLabel: '${c.title(context)} ${a.badgeText}',
          closeLabel: context.t('common.close'),
          onOpen: () => _open(lingering != null ? null : v),
        );
        _lastChild = dock;
        return SafeArea(
          left: false,
          right: false,
          child: PromoPresenter(visible: true, rolling: false, child: dock),
        );
      },
    );
  }

}
