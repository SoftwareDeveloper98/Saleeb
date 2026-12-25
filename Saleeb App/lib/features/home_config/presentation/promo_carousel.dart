import 'dart:async';

import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/features/home_config/domain/carousel_math.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';

/// Horizontal promotional banner carousel. Shows [items] exactly as given
/// (the caller already filtered schedule / audience / priority), so it is
/// pure presentation: one banner renders as a plain card without controls.
class PromoCarousel extends StatefulWidget {
  const PromoCarousel({required this.items, required this.ar, required this.nav, this.autoSlide = true, this.interval = const Duration(seconds: 5), this.arrows = true, this.dots = true, this.aspect = 'wide', super.key});

  final List<HomeItem> items;
  final bool ar;
  final void Function(String? route) nav;
  final bool autoSlide;
  final Duration interval;
  final bool arrows;
  final bool dots;
  final String aspect;

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  PageController? _ctl;
  double _fraction = 0;
  int _i = 0;
  LifecyclePeriodicTimer? _timer;
  bool _touching = false;
  Map<String, Color> _tints = const {};

  @override
  void initState() {
    super.initState();
    _loadTints();
  }

  Future<void> _loadTints() async {
    if (!sl.isRegistered<SeasonRepository>() || !widget.items.any((e) => e.themeId != null)) return;
    final cat = (await sl<SeasonRepository>().load()).valueOrNull;
    if (cat == null || !mounted) return;
    final out = <String, Color>{};
    for (final i in widget.items) {
      final p = i.themeId == null ? null : cat.themeById(i.themeId!)?.palette['primary'];
      if (p != null) out[i.themeId!] = Color(p);
    }
    setState(() => _tints = out);
  }

  @override
  void didUpdateWidget(PromoCarousel old) {
    super.didUpdateWidget(old);
    if (old.items.length != widget.items.length) _i = _i.clamp(0, widget.items.isEmpty ? 0 : widget.items.length - 1);
    if (old.autoSlide != widget.autoSlide || old.interval != widget.interval) _restart();
  }

  @override
  void dispose() {
    _timer?.dispose();
    _timer = null;
    _ctl?.dispose();
    super.dispose();
  }

  void _restart() {
    _timer?.dispose();
    _timer = null;
    if (!mounted || !widget.autoSlide || widget.items.length < 2 || MediaQuery.disableAnimationsOf(context)) return;
    _timer = LifecyclePeriodicTimer(
      interval: widget.interval,
      tickOnResume: false,
      onTick: () {
        if (_touching || !mounted || _ctl == null || !_ctl!.hasClients) return;
        _go(nextBannerIndex(_i, widget.items.length));
      },
    );
  }

  void _go(int to) {
    final c = _ctl;
    if (c == null || !c.hasClients) return;
    c.animateToPage(to, duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth.isFinite ? box.maxWidth : MediaQuery.sizeOf(context).width;
        final single = items.length == 1;
        final frac = single ? 1.0 : carouselFraction(w);
        if (_ctl == null || _fraction != frac) {
          _ctl?.dispose();
          _fraction = frac;
          _ctl = PageController(viewportFraction: frac, initialPage: _i);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _restart();
          });
        }
        final h = (w * frac) / bannerRatio(widget.aspect);
        final wide = w >= 700 && !single && widget.arrows;
        return Column(
          children: [
            SizedBox(
              height: h.clamp(120.0, 340.0),
              child: Stack(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n is ScrollStartNotification && n.dragDetails != null) _touching = true;
                      if (n is ScrollEndNotification) _touching = false;
                      return false;
                    },
                    child: PageView.builder(
                      controller: _ctl,
                      itemCount: items.length,
                      padEnds: single,
                      onPageChanged: (i) => setState(() => _i = i),
                      itemBuilder: (context, k) => Padding(
                        padding: EdgeInsets.symmetric(horizontal: single ? 0 : 5),
                        child: BannerCard(item: items[k], ar: widget.ar, nav: widget.nav, tint: _tints[items[k].themeId]),
                      ),
                    ),
                  ),
                  if (wide) ...[
                    PositionedDirectional(start: 4, top: 0, bottom: 0, child: Center(child: _Arrow(icon: Icons.chevron_left, label: context.t('home.prev'), onTap: _i > 0 ? () => _go(_i - 1) : null))),
                    PositionedDirectional(end: 4, top: 0, bottom: 0, child: Center(child: _Arrow(icon: Icons.chevron_right, label: context.t('home.next'), onTap: _i < items.length - 1 ? () => _go(_i + 1) : null))),
                  ],
                ],
              ),
            ),
            if (!single && widget.dots)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var k = 0; k < items.length; k++)
                      GestureDetector(
                        onTap: () => _go(k),
                        child: AnimatedContainer(duration: const Duration(milliseconds: 250), width: k == _i ? 20 : 7, height: 7, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: k == _i ? AppColors.wine : AppColors.textMuted.withValues(alpha: 0.4))),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: onTap == null ? 0.25 : 1,
    duration: const Duration(milliseconds: 200),
    child: Material(color: AppColors.black45, shape: const CircleBorder(), child: IconButton(tooltip: label, icon: DirectionalIcon(icon, color: AppColors.white), onPressed: onTap)),
  );
}

/// One promotional banner: artwork, title, subtitle, description and an
/// optional call-to-action button.
class BannerCard extends StatelessWidget {
  const BannerCard({required this.item, required this.ar, required this.nav, this.tint, super.key});

  final HomeItem item;
  final bool ar;
  final void Function(String? route) nav;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final i = item;
    final cta = i.cta(ar);
    final accent = tint ?? AppColors.wine;
    return Semantics(
      button: i.route != null,
      label: i.title(ar),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: GestureDetector(
          onTap: i.route == null ? null : () => nav(i.route),
          child: Stack(
            fit: StackFit.expand,
            children: [
              i.image == null ? Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, Color.lerp(accent, AppColors.gold, 0.5)!]))) : AppImage(i.image!),
              Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, AppColors.black.withValues(alpha: 0.68)]))),
              LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1);
                  // Wide banners can become quite shallow on phones. Keep the
                  // title and CTA visible, but hide supporting copy before the
                  // stacked text can overflow at large accessibility scales.
                  // Scale the compact stack down only when its text metrics are
                  // taller than the remaining banner space.
                  final compact = constraints.maxHeight <
                      (textScale > 1.2 ? 270.0 : 200.0);
                  final content = Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!compact && i.occasion != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            context.t('home.occ.${i.occasion}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.black87,
                            ),
                          ),
                        ),
                      Text(
                        i.title(ar),
                        maxLines: compact ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: (compact ? AppText.h3 : AppText.h2).copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      if (!compact && i.subtitle(ar).isNotEmpty)
                        Text(
                          i.subtitle(ar),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(color: AppColors.white),
                        ),
                      if (!compact && i.description(ar).isNotEmpty)
                        Text(
                          i.description(ar),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(
                            color: AppColors.white70,
                          ),
                        ),
                      if (cta.isNotEmpty && i.route != null)
                        Padding(
                          padding: EdgeInsets.only(top: compact ? 4 : 8),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 10 : 14,
                              vertical: compact ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              cta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                  return Padding(
                    padding: EdgeInsets.all(compact ? 10 : 16),
                    child: compact
                        ? FittedBox(
                            alignment: AlignmentDirectional.bottomStart,
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: constraints.maxWidth > 20
                                  ? constraints.maxWidth - 20
                                  : 0,
                              child: content,
                            ),
                          )
                        : content,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
