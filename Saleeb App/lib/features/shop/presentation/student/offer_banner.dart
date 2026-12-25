import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_page.dart';

/// "Limited-time offer" card for the student dashboard. It shows only offers
/// of the student's OWN family that are active right now and include the
/// student (the repository filters), counts down from the trusted clock, and
/// removes itself the moment the offer ends (then the list is reloaded, so the
/// regular price is what the shop shows).
class ShopOfferBanner extends StatefulWidget {
  const ShopOfferBanner({this.title, this.maxItems = 6, this.featuredIds = const [], this.showCountdown = true, this.showViewAll = false, this.list = false, this.preview = false, super.key});

  /// Section heading; null = the default "Limited offer".
  final String? title;

  /// At most this many offers are shown.
  final int maxItems;

  /// Only these offers (ids of the family's own offers); empty = all eligible.
  /// An id of another family can never match: the Shop only returns the
  /// student's own family's offers.
  final List<String> featuredIds;
  final bool showCountdown;
  final bool showViewAll;

  /// Stack the cards vertically instead of a horizontal carousel.
  final bool list;

  /// Management preview: no student behind it, so a sample card is drawn.
  final bool preview;

  @override
  State<ShopOfferBanner> createState() => _ShopOfferBannerState();
}

class _ShopOfferBannerState extends State<ShopOfferBanner> with SingleTickerProviderStateMixin {
  List<DashOffer> _offers = const [];
  late final AnimationController _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  final _page = PageController(viewportFraction: 0.96);
  int _i = 0;
  LifecyclePeriodicTimer? _refresh;

  @override
  void initState() {
    super.initState();
    if (!widget.preview) _startRefreshing();
  }

  void _startRefreshing() {
    _load();
    // A cheap safety net: offers can also START while the page is open.
    _refresh ??= LifecyclePeriodicTimer(
      interval: const Duration(seconds: 60),
      skipWhileBusy: true,
      onTick: _load,
    );
  }

  @override
  void didUpdateWidget(covariant ShopOfferBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preview == widget.preview) return;
    if (widget.preview) {
      _refresh?.dispose();
      _refresh = null;
    } else {
      _startRefreshing();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _glow.stop();
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _refresh?.dispose();
    _glow.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final me = context.me;
    if (!me.isStudent) return;
    final r = await sl<ShopRepository>().dashboardOffers(me);
    if (!mounted) return;
    var next = r.valueOrNull ?? const <DashOffer>[];
    if (widget.featuredIds.isNotEmpty) next = [for (final o in next) if (widget.featuredIds.contains(o.offer.id)) o];
    if (next.length > widget.maxItems) next = next.sublist(0, widget.maxItems);
    final same = next.length == _offers.length && [for (var k = 0; k < next.length; k++) next[k].offer.id == _offers[k].offer.id && next[k].quote.unit == _offers[k].quote.unit].every((e) => e);
    if (!same) setState(() => _i = _i.clamp(0, next.isEmpty ? 0 : next.length - 1)); // keep the page in range
    if (!same) setState(() => _offers = next);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.preview) return _PreviewOffers(title: widget.title ?? context.t('shop.limitedOffer'), countdown: widget.showCountdown, viewAll: widget.showViewAll);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final cardHeight = 168.0 * (textScale > 1 ? textScale : 1);
    return AnimatedSize(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, -0.08), end: Offset.zero).animate(a), child: c)),
        child: _offers.isEmpty
            ? const SizedBox(key: ValueKey('none'), width: double.infinity)
            : Padding(
                key: const ValueKey('offers'),
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.bolt, color: AppColors.danger, size: 20),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.title ?? context.t('shop.limitedOffer'),
                            style: AppText.h3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (widget.showViewAll)
                          TextButton(
                            onPressed: () => context.go(ShopRoutes.home),
                            child: Text(
                              context.t('home.viewAll'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (widget.list)
                      for (final o in _offers) SizedBox(height: cardHeight, child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _OfferCard(offer: o, glow: _glow, onDone: _load, countdown: widget.showCountdown)))
                    else
                      SizedBox(
                        height: cardHeight,
                        child: PageView.builder(
                          controller: _page,
                          itemCount: _offers.length,
                          onPageChanged: (i) => setState(() => _i = i),
                          itemBuilder: (context, k) => Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: _OfferCard(offer: _offers[k], glow: _glow, onDone: _load, countdown: widget.showCountdown)),
                        ),
                      ),
                    if (_offers.length > 1 && !widget.list)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var k = 0; k < _offers.length; k++) Container(width: k == _i ? 18 : 7, height: 7, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: k == _i ? AppColors.wine : AppColors.textMuted.withValues(alpha: 0.4)))]),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.glow, required this.onDone, this.countdown = true});

  final bool countdown;
  final DashOffer offer;
  final Animation<double> glow;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final p = offer.product;
    final o = offer.offer;
    final accent = hexColor(offer.config.accent, AppColors.wine);
    return AnimatedBuilder(
      animation: glow,
      builder: (context, child) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(colors: [accent, Color.lerp(accent, AppColors.danger, 0.45)!]),
          boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.18 + 0.22 * glow.value), blurRadius: 10 + 12 * glow.value, spreadRadius: 0.5 + glow.value)],
        ),
        child: child,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => context.push(ShopRoutes.product(p.id)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      if (p.images.isNotEmpty) AppImage(o.image ?? p.images.first, width: 110, height: double.infinity) else Container(width: 110, color: AppColors.white24, child: const Icon(Icons.card_giftcard, color: AppColors.white, size: 40)),
                      if (offer.quote.discounted) PositionedDirectional(top: 6, start: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(10)), child: Text('-${context.l10n.number(offer.quote.percentOff)}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)))),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(p.name(ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3.copyWith(color: AppColors.white)),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          CurrencyAmount(offer.config.currency, offer.quote.unit, size: 22, style: AppText.h2.copyWith(color: AppColors.white, fontWeight: FontWeight.w900)),
                          Text(context.l10n.number(offer.quote.regular), style: AppText.caption.copyWith(color: AppColors.white70, decoration: TextDecoration.lineThrough)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (countdown) ...[
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined, size: 16, color: AppColors.white),
                            const SizedBox(width: 4),
                            OfferCountdown(end: o.end!, onDone: onDone, style: AppText.h3.copyWith(color: AppColors.white, fontWeight: FontWeight.w800)),
                          ],
                        ),
                        Text(localizeDigits('${ShopTime.hhmm(o.start!)} – ${ShopTime.hhmm(o.end!)}'), style: AppText.caption.copyWith(color: AppColors.white70)),
                      ] else
                        // Offer ends silently: onDone still fires through a hidden countdown.
                        Offstage(child: OfferCountdown(end: o.end!, onDone: onDone)),
                      const SizedBox(height: 4),
                      Align(alignment: AlignmentDirectional.centerEnd, child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14)), child: Text(context.t('shop.shopNow'), style: AppText.caption.copyWith(color: accent, fontWeight: FontWeight.w900)))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// Stand-in used by the management preview.
class _PreviewOffers extends StatelessWidget {
  const _PreviewOffers({required this.title, required this.countdown, required this.viewAll});

  final String title;
  final bool countdown;
  final bool viewAll;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final previewHeight = 120.0 * (textScale > 1 ? textScale : 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt, color: AppColors.danger, size: 20),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                style: AppText.h3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (viewAll)
              Text(
                context.t('home.viewAll'),
                style: AppText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: previewHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: [AppColors.wine, AppColors.danger],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_offer_outlined, color: AppColors.white),
              Text(
                context.t('home.offersPreview'),
                style: AppText.body.copyWith(color: AppColors.white),
              ),
              if (countdown)
                Text('02:30:15', style: AppText.h3.copyWith(color: AppColors.white)),
            ],
          ),
        ),
      ],
    );
  }
}
