import 'package:saleeb_app/core/widgets/paged_list_view.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_page.dart';

void _backToShop(BuildContext context) => context.canPop() ? context.pop() : context.go(AppRoutes.studentShop);

// ───────────────────────────── product

class ShopProductPage extends StatefulWidget {
  const ShopProductPage({required this.id, super.key});

  final String id;

  @override
  State<ShopProductPage> createState() => _ShopProductPageState();
}

class _ShopProductPageState extends State<ShopProductPage> {
  int _gen = 0;
  int _qty = 1;
  bool _busy = false;
  final _page = PageController();

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _buy(ShopProductView v) async {
    if (_busy) return;
    final me = context.me;
    final qty = _qty;
    final total = v.quote.unit * qty;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('shop.confirmTitle')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v.product.name(ctx.isArabic), style: AppText.h3),
            const SizedBox(height: 8),
            _row(ctx, ctx.t('shop.qty'), Text(ctx.l10n.number(qty))),
            _row(ctx, ctx.t('shop.unitPrice'), CurrencyAmount(v.config.currency, v.quote.unit)),
            _row(ctx, ctx.t('shop.total'), CurrencyAmount(v.config.currency, total, style: AppText.h3)),
            const Divider(),
            _row(ctx, ctx.t('shop.balanceNow'), CurrencyAmount(v.config.currency, v.balance)),
            _row(ctx, ctx.t('shop.balanceAfter'), CurrencyAmount(v.config.currency, v.balance - total)),
            const SizedBox(height: 8),
            Text(ctx.t('shop.priceNote'), style: AppText.caption),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('shop.confirmBuy'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    // ONE key per confirmed purchase: a repeated tap or retry cannot charge twice.
    final key = 'buy-${me.id}-${v.product.id}-${DateTime.now().microsecondsSinceEpoch}';
    final r = await sl<ShopRepository>().purchase(me, productId: v.product.id, qty: qty, key: key);
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) {
      showAppSnack(context, failText(context, f), error: true);
      setState(() => _gen++); // the price / stock may have changed
      return;
    }
    final receipt = r.valueOrNull!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: AppColors.success, size: 48),
        title: Text(ctx.t('shop.boughtTitle')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(receipt.order.productName(ctx.isArabic), style: AppText.h3, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            _row(ctx, ctx.t('shop.paid'), CurrencyAmount(receipt.config.currency, receipt.order.total)),
            _row(ctx, ctx.t('shop.balanceNow'), CurrencyAmount(receipt.config.currency, receipt.newBalance)),
            const SizedBox(height: 8),
            Text(ctx.t('shop.afterBuy'), style: AppText.caption, textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('shop.keepShopping'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(ShopRoutes.orders);
            },
            child: Text(ctx.t('shop.myOrders')),
          ),
        ],
      ),
    );
    if (mounted) {
      setState(() {
      _gen++;
      _qty = 1;
    });
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('shop.product'),
      onBack: () => _backToShop(context),
      child: ContentAsync<ShopProductView>(
        key: ValueKey('p-$_gen-${widget.id}'),
        load: () => sl<ShopRepository>().product(me, widget.id),
        builder: (context, v, _) {
          final ar = context.isArabic;
          final p = v.product;
          final cur = v.config.currency;
          final max = p.quantity == null ? maxShopQuantity : p.quantity!.clamp(1, maxShopQuantity);
          final qty = _qty.clamp(1, max);
          final total = v.quote.unit * qty;
          final canBuy = p.purchasable && v.balance >= total && !_busy;
          return ShopBody(
            maxWidth: 980,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 760;
                  final gallery = _Gallery(images: p.images, productId: p.id, controller: _page);
                  final info = _Info(view: v, ar: ar, qty: qty, max: max, onQty: (n) => setState(() => _qty = n), total: total);
                  return wide
                      ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: gallery), const SizedBox(width: 24), Expanded(child: info)])
                      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [gallery, const SizedBox(height: 14), info]);
                },
              ),
              const SizedBox(height: 14),
              if (p.purchasable && v.balance < total)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(context.t('shop.notEnoughFor', {'n': context.l10n.number(total - v.balance), 'cur': cur.name(ar, n: total - v.balance)}), style: AppText.body.copyWith(color: AppColors.danger))),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: canBuy ? () => _buy(v) : null,
                  icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.shopping_bag_outlined),
                  label: Text(p.purchasable ? context.t('shop.buy') : context.t('shop.soldOut')),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Widget _row(BuildContext c, String label, Widget value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 3),
  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: AppText.bodyMuted), const SizedBox(width: 12), Flexible(child: value)]),
);

class _Gallery extends StatefulWidget {
  const _Gallery({required this.images, required this.productId, required this.controller});

  final List<String> images;
  final String productId;
  final PageController controller;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final imgs = widget.images;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: imgs.isEmpty
                ? Container(color: AppColors.lavender, child: const Icon(Icons.card_giftcard, size: 56))
                : PageView(
                    controller: widget.controller,
                    onPageChanged: (i) => setState(() => _i = i),
                    children: [
                      for (var k = 0; k < imgs.length; k++)
                        k == 0 && imgs.length == 1
                            ? Hero(tag: 'shop-product-image-${widget.productId}', child: AppImage(imgs[k], fit: BoxFit.cover))
                            : AppImage(imgs[k], fit: BoxFit.cover),
                    ],
                  ),
          ),
        ),
        if (imgs.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var k = 0; k < imgs.length; k++) Container(width: 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(shape: BoxShape.circle, color: k == _i ? AppColors.wine : AppColors.textMuted.withValues(alpha: 0.4)))]),
          ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.view, required this.ar, required this.qty, required this.max, required this.onQty, required this.total});

  final ShopProductView view;
  final bool ar;
  final int qty;
  final int max;
  final ValueChanged<int> onQty;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = view.product;
    final cur = view.config.currency;
    final o = view.quote.offer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (view.category != null) Text(view.category!.name(ar), style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w800)),
        Text(p.name(ar), style: AppText.h1),
        const SizedBox(height: 8),
        PriceLine(currency: cur, quote: view.quote, large: true),
        if (o != null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const Icon(Icons.local_offer, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('${o.title(ar)} · ${context.t('shop.endsIn')}', style: AppText.caption.copyWith(fontWeight: FontWeight.w700))),
                OfferCountdown(end: o.end!, style: AppText.h3),
              ],
            ),
          ),
        if (o?.maxPerUser != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(context.t('shop.maxPerUser', {'n': context.l10n.number(o!.maxPerUser!)}), style: AppText.caption)),
        const SizedBox(height: 12),
        Text(p.desc(ar), style: AppText.body),
        if (p.specs.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(context.t('shop.specs'), style: AppText.h3),
          for (final e in p.specs.entries) _row(context, e.key, Text(e.value, style: AppText.body)),
        ],
        if (p.redeem(ar).isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(context.t('shop.redeemHow'), style: AppText.h3),
          Text(p.redeem(ar), style: AppText.bodyMuted),
        ],
        const SizedBox(height: 12),
        if (p.purchasable)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      context.t('shop.qty'),
                      style: AppText.bodyMuted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.outlined(onPressed: qty > 1 ? () => onQty(qty - 1) : null, icon: const Icon(Icons.remove)),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(context.l10n.number(qty), style: AppText.h2)),
                  IconButton.outlined(onPressed: qty < max ? () => onQty(qty + 1) : null, icon: const Icon(Icons.add)),
                ],
              ),
              CurrencyAmount(cur, total, style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${context.t('shop.yourBalance')}: ', style: AppText.caption),
            CurrencyAmount(cur, view.balance, size: 16, style: AppText.caption),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────────── wallet

class ShopWalletPage extends StatelessWidget {
  const ShopWalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('shop.wallet'),
      onBack: () => _backToShop(context),
      child: ContentAsync<WalletView>(
        load: () => sl<ShopRepository>().wallet(me),
        builder: (context, w, _) => WalletBody(wallet: w),
      ),
    );
  }
}

/// The wallet content; also shown to managers for a student in their scope.
class WalletBody extends StatelessWidget {
  const WalletBody({required this.wallet, super.key});

  final WalletView wallet;

  @override
  Widget build(BuildContext context) {
    final cur = wallet.config.currency;
    final c = hexColor(cur.color);
    final ar = context.isArabic;
    return ShopBody(
      maxWidth: 820,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [c.withValues(alpha: 0.22), c.withValues(alpha: 0.42)]), borderRadius: BorderRadius.circular(24), border: Border.all(color: c)),
          child: Column(
            children: [
              CurrencyIcon(cur, size: 52),
              const SizedBox(height: 8),
              Text(cur.name(ar, n: 2), style: AppText.h3),
              Text(context.l10n.number(wallet.balance), style: AppText.h1.copyWith(fontSize: 38, color: AppColors.wine)),
              if ((ar ? cur.descriptionAr : cur.descriptionEn).isNotEmpty) Text(ar ? cur.descriptionAr : cur.descriptionEn, style: AppText.caption, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _Stat(label: context.t('shop.earned'), value: '+${context.l10n.number(wallet.earned)}', color: AppColors.success)),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: context.t('shop.spent'), value: '-${context.l10n.number(wallet.spent)}', color: AppColors.danger)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(context.t('shop.history'), style: AppText.h3),
        const SizedBox(height: 6),
        if (wallet.transactions.isEmpty)
          Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.noTx'), style: AppText.bodyMuted)))
        else
          for (final t in wallet.transactions) TxTile(tx: t, currency: cur),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(14)),
    child: Column(children: [Text(label, style: AppText.caption), Text(value, style: AppText.h3.copyWith(color: color, fontWeight: FontWeight.w800))]),
  );
}

class TxTile extends StatelessWidget {
  const TxTile({required this.tx, required this.currency, this.showStudent = false, this.studentName, super.key});

  final CurrencyTransaction tx;
  final ShopCurrency currency;
  final bool showStudent;
  final String? studentName;

  @override
  Widget build(BuildContext context) {
    final plus = tx.amount > 0;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (plus ? AppColors.success : AppColors.danger).withValues(alpha: 0.12),
          child: Icon(switch (tx.type) { TxType.distribution => Icons.card_giftcard, TxType.purchase => Icons.shopping_bag_outlined, TxType.refund => Icons.undo, TxType.reversal => Icons.history, TxType.adjustment => Icons.tune }, color: plus ? AppColors.success : AppColors.danger),
        ),
        title: Text(tx.reason.isEmpty ? context.t('shop.tx.${tx.type.name}') : tx.displayReason(context.isArabic), maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text('${showStudent && studentName != null ? '$studentName · ' : ''}${context.t('shop.tx.${tx.type.name}')} · ${cairoStamp(context, tx.at)}', style: AppText.caption),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            CurrencyAmount(currency, tx.amount, signed: true, size: 16, style: AppText.chip.copyWith(fontWeight: FontWeight.w800), color: plus ? AppColors.success : AppColors.danger),
            Text('${context.l10n.inlineArrow} ${context.l10n.number(tx.newBalance)}', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── orders

class ShopOrdersPage extends StatefulWidget {
  const ShopOrdersPage({super.key});

  @override
  State<ShopOrdersPage> createState() => _ShopOrdersPageState();
}

class _ShopOrdersPageState extends State<ShopOrdersPage> {
  final int _gen = 0;
  PagedController<ShopOrder>? _ordersC;

  PagedController<ShopOrder> get _orders => _ordersC ??= PagedController<ShopOrder>(
    name: 'shop.myOrders',
    scope: sl<SessionScope>(),
    idOf: (o) => o.id,
    pageSize: 20,
    fetch: (r) => sl<ShopRepository>().myOrdersPage(context.me, r),
  );

  @override
  void dispose() {
    _ordersC?.dispose();
    super.dispose();
  }

  Future<void> _cancel(ShopOrder o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('shop.cancelTitle')),
        content: Text(ctx.t('shop.cancelBody')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.no'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('shop.cancelOrder')))],
      ),
    );
    if (ok != true || !mounted) return;
    final r = await sl<ShopRepository>().cancelMyOrder(context.me, o.id);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      showAppSnack(context, failText(context, f), error: true);
    } else {
      showAppSnack(context, context.t('shop.cancelled'));
    }
    await _orders.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('shop.myOrders'),
      onBack: () => _backToShop(context),
      child: ReadableWidth(
        maxWidth: 820,
        child: PagedListView<ShopOrder>(
            key: ValueKey('o-$_gen'),
            controller: _orders,
            separatorHeight: 8,
            empty: Padding(padding: const EdgeInsets.all(40), child: Center(child: Text(context.t('shop.noOrders'), style: AppText.bodyMuted))),
            itemBuilder: (context, o, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [Expanded(child: Text(o.productName(context.isArabic), style: AppText.h3)), _StatusPill(o.status)]),
                    const SizedBox(height: 4),
                    Text('${context.t('shop.qty')}: ${context.l10n.number(o.qty)} · ${cairoStamp(context, o.createdAt)}', style: AppText.caption),
                    if (o.note.isNotEmpty || o.noteEn.isNotEmpty) Text(o.displayNote(context.isArabic), style: AppText.caption),
                    if (o.status == OrderStatus.ready) Padding(padding: const EdgeInsets.only(top: 4), child: Text(context.t('shop.readyHint'), style: AppText.caption.copyWith(color: AppColors.purple, fontWeight: FontWeight.w700))),
                    if (o.status == OrderStatus.pending)
                      Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(onPressed: () => _cancel(o), icon: const Icon(Icons.close, size: 16), label: Text(context.t('shop.cancelOrder')))),
                  ],
                ),
              ),
            ),
          ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.status);

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final c = orderStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: 0.6))),
      child: Text(orderStatusLabel(context, status), style: AppText.caption.copyWith(color: c, fontWeight: FontWeight.w800)),
    );
  }
}
