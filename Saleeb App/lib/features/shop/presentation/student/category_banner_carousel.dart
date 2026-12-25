import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_page.dart';

/// A promotional section tied to one category: a title row, then a carousel of
/// that category's eligible products that switches by itself.
///
/// * Auto-switching every [CategoryBanner.intervalSeconds] while idle; it
///   pauses as soon as a finger / mouse is on it and resumes shortly after.
/// * Swipe can be turned off per banner; arrows show on wide screens.
/// * Reduced-motion (system accessibility setting): no auto-switching and no
///   animated transitions, the user pages manually.
/// * Every card opens ITS product (`ShopRoutes.product(id)`).
class CategoryBannerSection extends StatefulWidget {
  const CategoryBannerSection({required this.view, required this.currency, required this.onCta, this.onOfferEnded, super.key});

  final BannerView view;
  final ShopCurrency currency;
  final void Function(CategoryBanner banner) onCta;

  /// An offer shown in the carousel just ended: reload so prices are right.
  final VoidCallback? onOfferEnded;

  @override
  State<CategoryBannerSection> createState() => _CategoryBannerSectionState();
}

class _CategoryBannerSectionState extends State<CategoryBannerSection> {
  late final PageController _pc = PageController();
  LifecyclePeriodicTimer? _timer;
  Timer? _resume;
  bool _touching = false;
  int _index = 0;
  bool _reduced = false;

  CategoryBanner get _b => widget.view.banner;
  int get _n => widget.view.items.length;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (r != _reduced) {
      _reduced = r;
      _arm();
    }
  }

  @override
  void didUpdateWidget(covariant CategoryBannerSection old) {
    super.didUpdateWidget(old);
    if (_index >= _n) _index = 0;
    if (old.view.banner.intervalSeconds != _b.intervalSeconds || old.view.banner.autoPlay != _b.autoPlay || old.view.items.length != _n) _arm();
  }

  @override
  void dispose() {
    _timer?.dispose();
    _timer = null;
    _resume?.cancel();
    _pc.dispose();
    super.dispose();
  }

  void _arm() {
    _timer?.dispose();
    _timer = null;
    if (!_b.autoPlay || _n < 2 || _reduced) return;
    _timer = LifecyclePeriodicTimer(
      interval: Duration(seconds: _b.intervalSeconds),
      tickOnResume: false,
      onTick: () {
        if (_touching || !mounted || !_pc.hasClients) return;
        _go((_index + 1) % _n);
      },
    );
  }

  void _go(int i) {
    if (!_pc.hasClients) return;
    if (_reduced) {
      _pc.jumpToPage(i);
    } else {
      _pc.animateToPage(i, duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);
    }
  }

  void _hold() {
    _touching = true;
    _resume?.cancel();
  }

  void _release() {
    _resume?.cancel();
    // Give the user a moment to look before the carousel moves again.
    _resume = Timer(const Duration(seconds: 2), () => _touching = false);
  }

  String _ctaText(BuildContext context) {
    final custom = _b.ctaLabel(context.isArabic);
    if (custom.isNotEmpty) return custom;
    return context.t('shop.banner.cta.${_b.cta.name}');
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final sub = _b.subtitle(ar);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_b.title(ar), style: AppText.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (sub.isNotEmpty) Text(sub, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (_b.cta != BannerCta.none) TextButton(onPressed: () => widget.onCta(_b), child: Text(_ctaText(context), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 600;
              // These cards contain several text rows. Scale their height with
              // accessibility text so Arabic/large-text layouts get real room
              // instead of overflowing inside the fixed-height PageView.
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final cardHeight = (wide ? 190.0 : 168.0) *
                  (textScale > 1 ? textScale : 1);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Listener(
                    onPointerDown: (_) => _hold(),
                    onPointerUp: (_) => _release(),
                    onPointerCancel: (_) => _release(),
                    child: MouseRegion(
                      onEnter: (_) => _hold(),
                      onExit: (_) => _release(),
                      child: SizedBox(
                        height: cardHeight,
                        child: PageView.builder(
                          key: PageStorageKey('banner-${_b.id}'),
                          controller: _pc,
                          physics: _b.swipe ? const PageScrollPhysics() : const NeverScrollableScrollPhysics(),
                          itemCount: _n,
                          onPageChanged: (i) => setState(() => _index = i),
                          itemBuilder: (context, i) => AnimatedBuilder(
                            animation: _pc,
                            builder: (context, child) {
                              if (_b.animation != BannerAnimation.fade || !_pc.hasClients || !_pc.position.haveDimensions) return child!;
                              final page = _pc.page ?? _index.toDouble();
                              return Opacity(opacity: (1 - (page - i).abs()).clamp(0.0, 1.0), child: child);
                            },
                            child: _Slide(item: widget.view.items[i], banner: _b, currency: widget.currency, onOfferEnded: widget.onOfferEnded),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (wide && _n > 1) ...[
                    PositionedDirectional(start: 4, child: _Arrow(icon: Icons.chevron_left, onTap: () => _go((_index - 1 + _n) % _n))),
                    PositionedDirectional(end: 4, child: _Arrow(icon: Icons.chevron_right, onTap: () => _go((_index + 1) % _n))),
                  ],
                ],
              );
            },
          ),
          if (_n > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _n; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(color: i == _index ? AppColors.wine : AppColors.wine.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(3)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The directional icon keeps the logical previous/next meaning in RTL.
    return Material(
      color: AppColors.black45,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(6), child: DirectionalIcon(icon, color: AppColors.white, size: 22)),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.item, required this.banner, required this.currency, this.onOfferEnded});

  final BannerItem item;
  final CategoryBanner banner;
  final ShopCurrency currency;
  final VoidCallback? onOfferEnded;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final p = item.product;
    final q = item.quote;
    final end = banner.showCountdown ? item.offerEnd : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(ShopRoutes.product(p.id)),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    p.images.isEmpty ? Container(color: AppColors.lavender, child: const Icon(Icons.card_giftcard, size: 40)) : AppImage(p.images.first, fit: BoxFit.cover),
                    if (q.discounted)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(10)),
                          child: Text('-${context.l10n.number(q.percentOff)}%', style: const TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(p.name(ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.h3),
                      if (p.desc(ar).isNotEmpty && MediaQuery.textScalerOf(context).scale(1) <= 1.2)
                        Text(p.desc(ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption),
                      const SizedBox(height: 6),
                      PriceLine(currency: currency, quote: q),
                      if (end != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.timer_outlined, size: 14, color: AppColors.danger),
                              const SizedBox(width: 4),
                              Flexible(child: OfferCountdown(end: end, onDone: onOfferEnded, style: AppText.caption.copyWith(color: AppColors.danger, fontWeight: FontWeight.w800))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
