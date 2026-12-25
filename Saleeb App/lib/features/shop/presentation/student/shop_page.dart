import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';
import 'package:saleeb_app/features/shop/presentation/student/category_banner_carousel.dart';

/// The routes of the student shop (inside the bottom-navigation shell).
abstract final class ShopRoutes {
  static const home = AppRoutes.studentShop;
  static const wallet = '${AppRoutes.studentShop}/wallet';
  static const orders = '${AppRoutes.studentShop}/orders';
  static String product(String id) => AppRoutes.product(id);
}

/// A scrollable column no wider than a readable web layout.
class ShopBody extends StatelessWidget {
  const ShopBody({required this.children, this.maxWidth = 1100, super.key});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final gutter = MediaQuery.sizeOf(context).width >= 1000 ? 24.0 : 16.0;
    return ReadableWidth(
      maxWidth: maxWidth,
      child: ListView(
        padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 28),
        children: children,
      ),
    );
  }
}

/// Student → Shop. Everything on it comes from the student's OWN family: the
/// repository resolves the family from the account.
class FamilyShopPage extends StatefulWidget {
  const FamilyShopPage({super.key});

  @override
  State<FamilyShopPage> createState() => _FamilyShopPageState();
}

class _FamilyShopPageState extends State<FamilyShopPage> {
  String _q = '';
  String? _cat;
  bool _onlyOffers = false;
  int _gen = 0;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('shop.title'),
      subtitle: context.t('shop.subtitle'),
      child: ContentAsync<ShopHome>(
        key: ValueKey('shop-$_gen-${me.id}'),
        load: () => sl<ShopRepository>().home(me),
        builder: (context, h, reload) => _Home(
          home: h,
          q: _q,
          cat: _cat,
          onlyOffers: _onlyOffers,
          onQuery: (v) => setState(() => _q = v),
          onCat: (v) => setState(() => _cat = v),
          onOffers: (v) => setState(() => _onlyOffers = v),
          onRefresh: () async => setState(() => _gen++),
        ),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.home, required this.q, required this.cat, required this.onlyOffers, required this.onQuery, required this.onCat, required this.onOffers, required this.onRefresh});

  final ShopHome home;
  final String q;
  final String? cat;
  final bool onlyOffers;
  final ValueChanged<String> onQuery;
  final ValueChanged<String?> onCat;
  final ValueChanged<bool> onOffers;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final categoryChipHeight = 42.0 * (textScale > 1 ? textScale : 1);
    final cur = home.config.currency;
    final needle = q.trim().toLowerCase();
    final list = [
      for (final p in home.products)
        if ((cat == null || p.categoryId == cat) &&
            (!onlyOffers || home.quotes[p.id]?.discounted == true) &&
            (needle.isEmpty || p.nameAr.toLowerCase().contains(needle) || p.nameEn.toLowerCase().contains(needle) || p.descAr.toLowerCase().contains(needle) || p.descEn.toLowerCase().contains(needle)))
          p,
    ];
    final featured = home.products.where((p) => p.featured && p.purchasable).firstOrNull;
    return RevealMore(
      signature: '$q|$cat|$onlyOffers',
      total: list.length,
      builder: (context, shown) => SaleebRefresh(
      onRefresh: onRefresh,
      child: ShopBody(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [hexColor(home.config.accent), AppColors.wine],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.18), blurRadius: 22, offset: const Offset(0, 10))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('shop.discover'), style: AppText.caption.copyWith(color: AppColors.white.withValues(alpha: 0.82), fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(
                            home.config.title(ar),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.h2.copyWith(color: AppColors.white, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.auto_awesome_rounded, color: AppColors.white, size: 25),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _BalancePill(currency: cur, balance: home.balance, onTap: () => context.push(ShopRoutes.wallet), light: true),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.white, side: BorderSide(color: AppColors.white.withValues(alpha: 0.55)), backgroundColor: AppColors.white.withValues(alpha: 0.08)),
                      onPressed: () => context.push(ShopRoutes.orders),
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: Text(context.t('shop.myOrders')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (home.offers.isNotEmpty) _OffersRow(home: home),
          if (featured != null && home.offers.isEmpty) _Featured(product: featured, home: home),
          const SizedBox(height: 8),
          TextField(
            onChanged: onQuery,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('shop.search'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: categoryChipHeight,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _Chip(label: context.t('shop.all'), selected: cat == null && !onlyOffers, onTap: () {
                  onCat(null);
                  onOffers(false);
                }),
                if (home.quotes.values.any((x) => x.discounted)) _Chip(label: context.t('shop.offersOnly'), selected: onlyOffers, icon: Icons.local_offer_outlined, onTap: () => onOffers(!onlyOffers)),
                for (final c in home.categories) _Chip(label: c.name(ar), image: c.image, selected: cat == c.id, onTap: () => onCat(cat == c.id ? null : c.id)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Category promo carousels sit above the catalog; they are hidden while
          // the student searches or filters so the results stay in focus.
          if (needle.isEmpty && cat == null && !onlyOffers)
            for (final v in home.banners)
              CategoryBannerSection(
                key: ValueKey('cb-${v.banner.id}'),
                view: v,
                currency: cur,
                onOfferEnded: onRefresh,
                onCta: (b) {
                  switch (b.cta) {
                    case BannerCta.offers:
                      onOffers(true);
                    case BannerCta.allProducts:
                      onCat(null);
                      onOffers(false);
                    case BannerCta.viewCategory || BannerCta.featured:
                      onCat(b.categoryId);
                    case BannerCta.none:
                      break;
                  }
                },
              ),
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, bottom: 10),
            child: Row(
              children: [
                Expanded(child: Text(context.t('shop.browse'), style: AppText.h2.copyWith(fontWeight: FontWeight.w900))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: AppColors.lavender.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(20)),
                  child: Text(context.l10n.number(list.length), style: AppText.caption.copyWith(fontWeight: FontWeight.w800, color: AppColors.wine)),
                ),
              ],
            ),
          ),
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.all(40), child: Center(child: Text(context.t('shop.empty'), style: AppText.bodyMuted)))
          else
            LayoutBuilder(
              builder: (context, box) {
                // Phones: 2 columns. Tablets / web: as many ~210 px cards as fit.
                final cols = (box.maxWidth / 210).floor().clamp(2, 6);
                // Height follows the real tile width and the user's text size,
                // so large text never clips the price or the name.
                final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8);
                final tileWidth = (box.maxWidth - 12 * (cols - 1)) / cols;
                final extent = (tileWidth * 0.82 + 88 * scale).clamp(190.0, 440.0);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: shown,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: extent),
                  itemBuilder: (context, i) => ProductCard(product: list[i], quote: home.quotes[list[i].id]!, currency: cur, balance: home.balance),
                );
              },
            ),
        ],
      ),
    ));
  }
}

class _BalancePill extends StatelessWidget {
  const _BalancePill({required this.currency, required this.balance, required this.onTap, this.light = false});

  final ShopCurrency currency;
  final int balance;
  final VoidCallback onTap;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final c = hexColor(currency.color);
    final foreground = light ? AppColors.white : c;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: light ? AppColors.white.withValues(alpha: 0.16) : c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(24), border: Border.all(color: light ? AppColors.white.withValues(alpha: 0.45) : c)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CurrencyAmount(currency, balance, style: AppText.h3.copyWith(fontWeight: FontWeight.w800, color: foreground), size: 28),
            const SizedBox(width: 6),
            Icon(Icons.account_balance_wallet_outlined, size: 18, color: foreground),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.icon, this.image});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? image;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 6),
    child: ChoiceChip(
      avatar: image != null && image!.isNotEmpty ? ClipOval(child: AppImage(image!, width: 24, height: 24, variant: ImageVariant.thumb)) : (icon == null ? null : Icon(icon, size: 16)),
      label: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? AppColors.white : AppColors.textDark)),
      selected: selected,
      selectedColor: AppColors.wine,
      backgroundColor: AppColors.card,
      side: BorderSide(color: selected ? AppColors.wine : AppColors.wine.withValues(alpha: 0.12)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      onSelected: (_) => onTap(),
    ),
  );
}

/// A product tile: image, name, price (with the offer price and badge when one
/// applies), and a sold-out overlay.
class ProductCard extends StatelessWidget {
  const ProductCard({required this.product, required this.quote, required this.currency, required this.balance, super.key});

  final ShopProduct product;
  final PriceQuote quote;
  final ShopCurrency currency;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final out = !product.purchasable;
    final low = product.quantity != null && product.quantity! > 0 && product.quantity! <= 3;
    return Opacity(
      opacity: out ? 0.6 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        elevation: 2,
        shadowColor: AppColors.wine.withValues(alpha: 0.12),
        color: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: InkWell(
          onTap: () => context.push(ShopRoutes.product(product.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'shop-product-image-${product.id}',
                      child: product.images.isEmpty
                          ? Container(
                              decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.lavender, AppColors.goldSoft])),
                              child: Icon(Icons.redeem_rounded, size: 48, color: AppColors.wine.withValues(alpha: 0.78)),
                            )
                          : AppImage(product.images.first, fit: BoxFit.cover),
                    ),
                    if (quote.discounted) PositionedDirectional(top: 8, start: 8, child: _Badge('-${context.l10n.number(quote.percentOff)}%', AppColors.danger)),
                    if (out) Positioned.fill(child: Container(color: AppColors.black38, alignment: Alignment.center, child: Text(context.t('shop.soldOut'), style: AppText.h3.copyWith(color: AppColors.white)))),
                    if (low) PositionedDirectional(bottom: 8, end: 8, child: _Badge(context.t('shop.fewLeft', {'n': context.l10n.number(product.quantity!)}), AppColors.warning)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name(ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.h3.copyWith(fontSize: 14)),
                    const SizedBox(height: 4),
                    PriceLine(currency: currency, quote: quote),
                    if (!out && balance < quote.unit) Text(context.t('shop.notEnough'), style: AppText.caption.copyWith(color: AppColors.danger)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
    child: Text(text, style: const TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.w800)),
  );
}

/// "75 ⭐ استافرو" with the regular price struck through when discounted.
class PriceLine extends StatelessWidget {
  const PriceLine({required this.currency, required this.quote, this.large = false, super.key});

  final ShopCurrency currency;
  final PriceQuote quote;
  final bool large;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 6,
    children: [
      CurrencyAmount(currency, quote.unit, size: large ? 26 : 18, style: (large ? AppText.h2 : AppText.chip).copyWith(fontWeight: FontWeight.w800, color: quote.discounted ? AppColors.danger : AppColors.wine)),
      if (quote.discounted) Text(context.l10n.number(quote.regular), style: AppText.caption.copyWith(decoration: TextDecoration.lineThrough)),
    ],
  );
}

/// The countdown text, ticking from the trusted clock.
class OfferCountdown extends StatefulWidget {
  const OfferCountdown({required this.end, this.onDone, this.style, super.key});

  final DateTime end;
  final VoidCallback? onDone;
  final TextStyle? style;

  @override
  State<OfferCountdown> createState() => _OfferCountdownState();
}

class _OfferCountdownState extends State<OfferCountdown> {
  LifecyclePeriodicTimer? _t;
  late Duration _left = _calc();
  bool _done = false;

  Duration _calc() => widget.end.difference(sl<TrustedClock>().now());

  @override
  void initState() {
    super.initState();
    _t = LifecyclePeriodicTimer(
      interval: const Duration(seconds: 1),
      skipWhileBusy: true,
      onTick: _tick,
    );
  }

  void _tick() {
    if (!mounted) return;
    final d = _calc();
    if (d <= Duration.zero && !_done) {
      _done = true;
      _t?.dispose();
      _t = null;
      widget.onDone?.call();
    }
    setState(() => _left = d);
  }

  @override
  void dispose() {
    _t?.dispose();
    _t = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final txt = ShopPricing.countdown(_left);
    final digits = [for (final r in txt.runes) String.fromCharCode(r)].map((c) => RegExp(r'\d').hasMatch(c) ? context.l10n.number(int.parse(c)) : c).join();
    return Text(digits, style: widget.style ?? AppText.h3.copyWith(fontFeatures: const [FontFeature.tabularFigures()]));
  }
}

class _OffersRow extends StatelessWidget {
  const _OffersRow({required this.home});

  final ShopHome home;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final offerCardHeight = 96.0 * (textScale > 1 ? textScale : 1);
    final byId = {for (final p in home.products) p.id: p};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t('shop.activeOffers'), style: AppText.h3),
        const SizedBox(height: 6),
        SizedBox(
          height: offerCardHeight,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final o in home.offers)
                Builder(
                  builder: (context) {
                    final p = o.target == OfferTarget.product ? byId[o.targetId] : null;
                    return Container(
                      width: 280,
                      margin: const EdgeInsetsDirectional.only(end: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd, colors: [AppColors.wine, AppColors.purple]),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.16), blurRadius: 14, offset: const Offset(0, 6))],
                      ),
                      child: Row(
                        children: [
                          if (p != null && p.images.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(p.images.first, width: 64, height: 64)) else const Icon(Icons.local_offer_rounded, size: 40, color: AppColors.white),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(o.title(ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3.copyWith(color: AppColors.white)),
                                Text(p?.name(ar) ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: AppColors.white.withValues(alpha: 0.78))),
                                Row(children: [const Icon(Icons.timer_outlined, size: 14, color: AppColors.white), const SizedBox(width: 4), OfferCountdown(end: o.end!, style: AppText.caption.copyWith(color: AppColors.white, fontWeight: FontWeight.w800))]),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({required this.product, required this.home});

  final ShopProduct product;
  final ShopHome home;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final cardHeight = 110.0 * (textScale > 1 ? textScale : 1);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push(ShopRoutes.product(product.id)),
      child: Container(
        height: cardHeight,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(gradient: AppColors.cardGradient, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            if (product.images.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(14), child: AppImage(product.images.first, width: 86, height: 86)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(context.t('shop.featured'), style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w800)),
                  Text(product.name(ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h2),
                  PriceLine(currency: home.config.currency, quote: home.quotes[product.id]!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
