import 'dart:math' as math;

import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/media/media_fields.dart';
import 'package:saleeb_app/core/media/media_library.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/shop/domain/family_shop_access.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_detail_pages.dart' show TxTile, WalletBody;

/// Every page here is bound to ONE family (`familyId`) and keyed by it in the
/// workspace. Buttons are hidden when the user lacks the right, but the
/// repository re-checks every call: hiding is convenience, not security.

ShopRepository get _repo => sl<ShopRepository>();

bool _can(BuildContext c, String action, String familyId) => sl<FamilyShopAccess>().can(c.me, action, familyId);

DateTime _now() => sl<TrustedClock>().now();

/// Runs a write, shows the outcome, and reloads the page on success.
Future<bool> _op<T>(BuildContext context, Future<Result<T>> call, {String? ok, VoidCallback? then}) async {
  final r = await call;
  if (!context.mounted) return r.isOk;
  final f = r.failureOrNull;
  if (f != null) {
    showAppSnack(context, failText(context, f), error: true);
    return false;
  }
  if (ok != null) showAppSnack(context, context.t(ok));
  then?.call();
  return true;
}

Future<bool> _confirm(BuildContext context, String title, String body, {String? action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action ?? ctx.t('common.confirm')))],
      ),
    ) ??
    false;

Widget _tf(TextEditingController c, String label, {int lines = 1, bool number = false, bool enabled = true, String? hint, double? width}) => SizedBox(
  width: width,
  child: TextField(
    controller: c,
    enabled: enabled,
    minLines: lines,
    maxLines: lines,
    keyboardType: number ? TextInputType.number : (lines > 1 ? TextInputType.multiline : TextInputType.text),
    inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly] : null,
    decoration: InputDecoration(labelText: label, hintText: hint, isDense: true, border: const OutlineInputBorder()),
  ),
);

class _Gap extends StatelessWidget {
  const _Gap();

  final double h = 10;

  @override
  Widget build(BuildContext context) => SizedBox(height: h);
}

class _Status extends StatelessWidget {
  const _Status(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: 0.6))),
    child: Text(text, style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w800)),
  );
}

Color _productColor(ProductStatus s) => switch (s) {
  ProductStatus.active => AppColors.success,
  ProductStatus.draft => AppColors.slate,
  ProductStatus.outOfStock => AppColors.warning,
  ProductStatus.hidden => AppColors.textMuted,
  ProductStatus.archived => AppColors.danger,
};

Color _offerColor(OfferStatus s) => switch (s) {
  OfferStatus.active => AppColors.success,
  OfferStatus.scheduled => AppColors.info,
  OfferStatus.draft => AppColors.slate,
  OfferStatus.expired => AppColors.textMuted,
  OfferStatus.disabled => AppColors.warning,
  OfferStatus.archived => AppColors.danger,
};

/// "13/12 17:05" in Cairo time for a UTC instant.
String _stamp(BuildContext c, DateTime? utc) => utc == null ? '—' : cairoStamp(c, utc);

Future<DateTime?> _pickCairo(BuildContext context, DateTime? initialUtc) async {
  final base = CairoTime.wall(initialUtc ?? _now());
  final d = await showDatePicker(context: context, initialDate: DateTime(base.year, base.month, base.day), firstDate: DateTime(2024), lastDate: DateTime(2100));
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: base.hour, minute: base.minute));
  if (t == null) return null;
  return CairoTime.fromWall(d.year, d.month, d.day, t.hour, t.minute);
}

// ───────────────────────────── overview

class ShopOverviewPage extends StatelessWidget {
  const ShopOverviewPage({required this.familyId, required this.onGo, super.key});

  final String familyId;
  final ValueChanged<String> onGo;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ContentAsync<(FamilyShopConfig, ShopStats?)>(
      load: () async {
        final c = await _repo.config(me, familyId);
        if (c.isErr) return Result.err(c.failureOrNull!);
        return Result.ok((c.valueOrNull!, (await _repo.stats(me, familyId)).valueOrNull));
      },
      builder: (context, d, _) {
        final (cfg, st) = d;
        return ListView(
          children: [
            Panel(
              title: cfg.title(context.isArabic).isEmpty ? context.t('shop.s.overview') : cfg.title(context.isArabic),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CurrencyAmount(cfg.currency, 100, size: 30, style: AppText.h2),
                  Pill(cfg.enabled ? context.t('shop.m.open') : context.t('shop.m.closed'), color: cfg.enabled ? AppColors.success : AppColors.textMuted),
                  if (!cfg.currency.active) Pill(context.t('shop.m.currencyOff'), color: AppColors.danger),
                ],
              ),
            ),
            const _Gap(),
            if (st != null) ...[
              AutoGrid(
                minWidth: 170,
                children: [
                  StatCard(icon: Icons.inventory_2_outlined, label: context.t('shop.a.activeProducts'), value: '${st.activeProducts}', hint: '${context.t('shop.a.total')}: ${st.totalProducts}'),
                  StatCard(icon: Icons.production_quantity_limits, label: context.t('shop.a.outOfStock'), value: '${st.outOfStock}'),
                  StatCard(icon: Icons.local_offer_outlined, label: context.t('shop.a.activeOffers'), value: '${st.activeOffers}'),
                  StatCard(icon: Icons.receipt_long_outlined, label: context.t('shop.a.pendingOrders'), value: '${st.pendingOrders}', hint: '${context.t('shop.a.totalOrders')}: ${st.totalOrders}', onTap: () => onGo('orders')),
                ],
              ),
              const _Gap(),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_can(context, ShopPerm.productsCreate, familyId)) FilledButton.icon(onPressed: () => onGo('products'), icon: const Icon(Icons.add), label: Text(context.t('shop.addProduct'))),
                if (_can(context, ShopPerm.currencyDistribute, familyId)) OutlinedButton.icon(onPressed: () => onGo('distribution'), icon: const Icon(Icons.card_giftcard), label: Text(context.t('shop.s.distribution'))),
                if (_can(context, ShopPerm.offersView, familyId)) OutlinedButton.icon(onPressed: () => onGo('offers'), icon: const Icon(Icons.local_offer_outlined), label: Text(context.t('shop.s.offers'))),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── products

class ShopProductsAdminPage extends StatefulWidget {
  const ShopProductsAdminPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<ShopProductsAdminPage> createState() => _ShopProductsAdminPageState();
}

class _ShopProductsAdminPageState extends State<ShopProductsAdminPage> {
  String _q = '';
  ProductStatus? _status;

  Future<Result<(List<ShopProduct>, List<ShopCategory>, FamilyShopConfig)>> _safe() async {
    final me = context.me;
    final p = await _repo.products(me, widget.familyId);
    if (p.isErr) return Result.err(p.failureOrNull!);
    // Keep the media library's "where is it used" in step with the real data.
    sl<MediaLibrary>().replaceUsages(feature: 'shop.product', familyId: widget.familyId, refsByEntity: {for (final x in p.valueOrNull!) x.id: x.images});
    return Result.ok((p.valueOrNull!, (await _repo.categories(me, widget.familyId)).valueOrNull ?? const <ShopCategory>[], (await _repo.config(me, widget.familyId)).valueOrNull ?? FamilyShopConfig(familyId: widget.familyId)));
  }

  @override
  Widget build(BuildContext context) {
    final fam = widget.familyId;
    return ContentAsync<(List<ShopProduct>, List<ShopCategory>, FamilyShopConfig)>(
      load: _safe,
      builder: (context, d, reload) {
        final (all, cats, cfg) = d;
        final ar = context.isArabic;
        final needle = _q.trim().toLowerCase();
        final list = [
          for (final p in all)
            if ((_status == null || p.effectiveStatus == _status) && (needle.isEmpty || p.nameAr.toLowerCase().contains(needle) || p.nameEn.toLowerCase().contains(needle)))
              p,
        ];
        String catName(String id) => cats.where((c) => c.id == id).firstOrNull?.name(ar) ?? '—';
        return ListView(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(width: 260, child: TextField(onChanged: (v) => setState(() => _q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('shop.search'), isDense: true, border: const OutlineInputBorder()))),
                DropdownButton<ProductStatus?>(
                  value: _status,
                  hint: Text(context.t('shop.m.status')),
                  items: [DropdownMenuItem(value: null, child: Text(context.t('shop.all'))), for (final s in ProductStatus.values) DropdownMenuItem(value: s, child: Text(context.t('shop.ps.${s.name}')))],
                  onChanged: (v) => setState(() => _status = v),
                ),
                if (_can(context, ShopPerm.productsCreate, fam))
                  FilledButton.icon(
                    onPressed: cats.isEmpty ? null : () async {
                      final saved = await showDialog<bool>(context: context, builder: (_) => _ProductEditor(familyId: fam, cats: cats, currency: cfg.currency));
                      if (saved == true) await reload();
                    },
                    icon: const Icon(Icons.add),
                    label: Text(context.t('shop.addProduct')),
                  ),
                if (cats.isEmpty) Text(context.t('shop.needCategory'), style: AppText.caption.copyWith(color: AppColors.danger)),
              ],
            ),
            const _Gap(),
            if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.empty'), style: AppText.bodyMuted))),
            for (final p in list)
              Card(
                child: ListTile(
                  leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: p.images.isEmpty ? const SizedBox(width: 52, height: 52, child: Icon(Icons.card_giftcard)) : AppImage(p.images.first, width: 52, height: 52)),
                  title: Row(children: [Expanded(child: Text(p.name(ar), maxLines: 1, overflow: TextOverflow.ellipsis)), if (p.featured) const Icon(Icons.star, size: 16, color: AppColors.goldDeep)]),
                  subtitle: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(catName(p.categoryId), style: AppText.caption),
                      CurrencyAmount(cfg.currency, p.price, size: 16, style: AppText.caption.copyWith(fontWeight: FontWeight.w800)),
                      Text(p.unlimited ? context.t('shop.unlimited') : '${context.t('shop.stock')}: ${context.l10n.number(p.quantity!)}', style: AppText.caption),
                      _Status(context.t('shop.ps.${p.effectiveStatus.name}'), _productColor(p.effectiveStatus)),
                    ],
                  ),
                  trailing: Wrap(
                    children: [
                      if (_can(context, ShopPerm.productsEdit, fam))
                        IconButton(
                          tooltip: context.t('common.edit'),
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            final saved = await showDialog<bool>(context: context, builder: (_) => _ProductEditor(familyId: fam, cats: cats, currency: cfg.currency, product: p));
                            if (saved == true) await reload();
                          },
                        ),
                      if (_can(context, ShopPerm.productsEdit, fam) && p.status != ProductStatus.archived)
                        IconButton(
                          tooltip: p.status == ProductStatus.active ? context.t('shop.hide') : context.t('shop.publish'),
                          icon: Icon(p.status == ProductStatus.active ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => _op(context, _repo.saveProduct(context.me, p.copyWith(status: p.status == ProductStatus.active ? ProductStatus.hidden : ProductStatus.active)), then: reload),
                        ),
                      if (_can(context, ShopPerm.productsDelete, fam))
                        IconButton(
                          tooltip: context.t('common.delete'),
                          icon: Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () async {
                            if (await _confirm(context, context.t('shop.deleteProduct'), context.t('shop.deleteProductBody'), action: context.t('common.delete')) && context.mounted) {
                              await _op(context, _repo.deleteProduct(context.me, fam, p.id), ok: 'shop.done', then: reload);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProductEditor extends StatefulWidget {
  const _ProductEditor({required this.familyId, required this.cats, required this.currency, this.product});

  final String familyId;
  final List<ShopCategory> cats;
  final ShopCurrency currency;
  final ShopProduct? product;

  @override
  State<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<_ProductEditor> {
  late final ShopProduct? p = widget.product;
  late final nameAr = TextEditingController(text: p?.nameAr ?? '');
  late final nameEn = TextEditingController(text: p?.nameEn ?? '');
  late final descAr = TextEditingController(text: p?.descAr ?? '');
  late final descEn = TextEditingController(text: p?.descEn ?? '');
  late List<String> images = [...?p?.images];
  late final price = TextEditingController(text: '${p?.price ?? ''}');
  late final original = TextEditingController(text: '${p?.originalPrice ?? ''}');
  late final qty = TextEditingController(text: '${p?.quantity ?? 10}');
  late final specs = TextEditingController(text: (p?.specs ?? const {}).entries.map((e) => '${e.key}: ${e.value}').join('\n'));
  late final redAr = TextEditingController(text: p?.redeemAr ?? '');
  late final redEn = TextEditingController(text: p?.redeemEn ?? '');
  late String cat = p?.categoryId ?? widget.cats.first.id;
  late ProductStatus status = p?.status ?? ProductStatus.draft;
  late bool unlimited = p != null && p!.quantity == null;
  late bool featured = p?.featured ?? false;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    for (final c in [nameAr, nameEn, descAr, descEn, price, original, qty, specs, redAr, redEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final me = context.me;
    final sp = <String, String>{};
    for (final line in specs.text.split('\n')) {
      final i = line.indexOf(':');
      if (i > 0 && line.substring(i + 1).trim().isNotEmpty) sp[line.substring(0, i).trim()] = line.substring(i + 1).trim();
    }
    final base = p ?? ShopProduct(id: '', familyId: widget.familyId);
    final next = ShopProduct(
      id: base.id,
      familyId: widget.familyId,
      nameAr: nameAr.text.trim(),
      nameEn: nameEn.text.trim(),
      descAr: descAr.text.trim(),
      descEn: descEn.text.trim(),
      images: images,
      categoryId: cat,
      price: int.tryParse(price.text) ?? 0,
      originalPrice: int.tryParse(original.text),
      quantity: unlimited ? null : (int.tryParse(qty.text) ?? 0),
      status: status,
      featured: featured,
      specs: sp,
      redeemAr: redAr.text.trim(),
      redeemEn: redEn.text.trim(),
      createdAt: base.createdAt,
    );
    setState(() {
      _busy = true;
      _err = null;
    });
    final r = await _repo.saveProduct(me, next);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() {
        _busy = false;
        _err = failText(context, f);
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return AlertDialog(
      title: Text(p == null ? context.t('shop.addProduct') : context.t('shop.editProduct')),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(nameAr, context.t('shop.f.nameAr'), width: 300), _tf(nameEn, context.t('shop.f.nameEn'), width: 300)]),
              const _Gap(),
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(descAr, context.t('shop.f.descAr'), lines: 3, width: 300), _tf(descEn, context.t('shop.f.descEn'), lines: 3, width: 300)]),
              const _Gap(),
              MediaGalleryField(label: context.t('shop.f.images'), values: images, onChanged: (v) => setState(() => images = v), spec: MediaFieldSpec(feature: 'shop.product', category: MediaCategory.products, multiple: true, maxImages: 8, aspect: 1, familyId: widget.familyId)),
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: cat,
                      decoration: InputDecoration(labelText: context.t('shop.f.category'), isDense: true, border: const OutlineInputBorder()),
                      items: [for (final c in widget.cats) DropdownMenuItem(value: c.id, child: Text(c.name(ar)))],
                      onChanged: (v) => setState(() => cat = v ?? cat),
                    ),
                  ),
                  _tf(price, '${context.t('shop.f.price')} (${widget.currency.name(ar)})', number: true, width: 170),
                  _tf(original, context.t('shop.f.original'), number: true, width: 150),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<ProductStatus>(
                      initialValue: status,
                      decoration: InputDecoration(labelText: context.t('shop.m.status'), isDense: true, border: const OutlineInputBorder()),
                      items: [for (final s in [ProductStatus.draft, ProductStatus.active, ProductStatus.hidden, ProductStatus.archived]) DropdownMenuItem(value: s, child: Text(context.t('shop.ps.${s.name}')))],
                      onChanged: (v) => setState(() => status = v ?? status),
                    ),
                  ),
                ],
              ),
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(label: Text(context.t('shop.unlimited')), selected: unlimited, onSelected: (v) => setState(() => unlimited = v)),
                  _tf(qty, context.t('shop.f.quantity'), number: true, enabled: !unlimited, width: 150),
                  FilterChip(avatar: const Icon(Icons.star, size: 16), label: Text(context.t('shop.featured')), selected: featured, onSelected: (v) => setState(() => featured = v)),
                ],
              ),
              const _Gap(),
              _tf(specs, context.t('shop.f.specs'), lines: 3, hint: context.t('shop.f.specsHint')),
              const _Gap(),
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(redAr, context.t('shop.f.redeemAr'), lines: 2, width: 300), _tf(redEn, context.t('shop.f.redeemEn'), lines: 2, width: 300)]),
              if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_err!, style: AppText.body.copyWith(color: AppColors.danger))),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(context.t('common.cancel'))), FilledButton(onPressed: _busy ? null : _save, child: Text(context.t('common.save')))],
    );
  }
}

// ───────────────────────────── categories

class ShopCategoriesAdminPage extends StatelessWidget {
  const ShopCategoriesAdminPage({required this.familyId, super.key});

  final String familyId;

  Future<void> _edit(BuildContext context, ShopCategory? c, Future<void> Function() reload, int count) async {
    final ar = TextEditingController(text: c?.nameAr ?? '');
    final en = TextEditingController(text: c?.nameEn ?? '');
    String? image = c?.image;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c == null ? ctx.t('shop.addCategory') : ctx.t('shop.editCategory')),
        content: StatefulBuilder(builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, children: [_tf(ar, ctx.t('shop.f.nameAr')), const _Gap(), _tf(en, ctx.t('shop.f.nameEn')), const _Gap(), MediaImageField(label: ctx.t('shop.c.image'), value: image, onChanged: (v) => set(() => image = v), spec: MediaFieldSpec(feature: 'shop.category', category: MediaCategory.categories, aspect: 1.4, familyId: familyId), height: 90)])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save')))],
      ),
    );
    if (ok == true && context.mounted) {
      final next = c == null ? ShopCategory(id: '', familyId: familyId, nameAr: ar.text, nameEn: en.text, order: count, image: image) : c.copyWith(nameAr: ar.text.trim(), nameEn: en.text.trim(), image: image, clearImage: image == null);
      await _op(context, _repo.saveCategory(context.me, next), ok: 'shop.done', then: reload);
    }
    ar.dispose();
    en.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final can = _can(context, ShopPerm.categoriesManage, familyId);
    return ContentAsync<List<ShopCategory>>(
      load: () => _repo.categories(context.me, familyId),
      builder: (context, list, reload) => ListView(
        children: [
          if (can) Align(alignment: AlignmentDirectional.centerStart, child: FilledButton.icon(onPressed: () => _edit(context, null, reload, list.length), icon: const Icon(Icons.add), label: Text(context.t('shop.addCategory')))),
          const _Gap(),
          if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.empty'), style: AppText.bodyMuted))),
          for (var i = 0; i < list.length; i++)
            Card(
              child: ListTile(
                title: Text(list[i].name(context.isArabic)),
                subtitle: Text('${list[i].nameAr} · ${list[i].nameEn}', style: AppText.caption),
                trailing: can
                    ? Wrap(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_upward),
                            onPressed: i == 0 ? null : () => _swap(context, list, i, i - 1, reload),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_downward),
                            onPressed: i == list.length - 1 ? null : () => _swap(context, list, i, i + 1, reload),
                          ),
                          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, list[i], reload, list.length)),
                          IconButton(
                            icon: Icon(Icons.delete_outline, color: AppColors.danger),
                            onPressed: () async {
                              if (await _confirm(context, context.t('shop.deleteCategory'), context.t('shop.deleteCategoryBody'), action: context.t('common.delete')) && context.mounted) {
                                await _op(context, _repo.deleteCategory(context.me, familyId, list[i].id), ok: 'shop.done', then: reload);
                              }
                            },
                          ),
                        ],
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _swap(BuildContext context, List<ShopCategory> list, int a, int b, Future<void> Function() reload) async {
    final me = context.me;
    final x = list[a];
    final y = list[b];
    await _repo.saveCategory(me, x.copyWith(order: b));
    await _repo.saveCategory(me, y.copyWith(order: a));
    await reload();
  }
}

// ───────────────────────────── offers

class ShopOffersAdminPage extends StatelessWidget {
  const ShopOffersAdminPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ContentAsync<(List<ShopOffer>, List<ShopProduct>, List<ShopCategory>, FamilyShopConfig)>(
      load: () async {
        final o = await _repo.offers(me, familyId);
        if (o.isErr) return Result.err(o.failureOrNull!);
        return Result.ok((
          o.valueOrNull!,
          (await _repo.products(me, familyId)).valueOrNull ?? const <ShopProduct>[],
          (await _repo.categories(me, familyId)).valueOrNull ?? const <ShopCategory>[],
          (await _repo.config(me, familyId)).valueOrNull ?? FamilyShopConfig(familyId: familyId),
        ));
      },
      builder: (context, d, reload) {
        final (offers, products, cats, cfg) = d;
        final ar = context.isArabic;
        final now = _now();
        String target(ShopOffer o) => o.target == OfferTarget.product ? (products.where((p) => p.id == o.targetId).firstOrNull?.name(ar) ?? '—') : '${context.t('shop.o.category')}: ${cats.where((c) => c.id == o.targetId).firstOrNull?.name(ar) ?? '—'}';
        return ListView(
          children: [
            if (_can(context, ShopPerm.offersCreate, familyId))
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: products.isEmpty ? null : () async {
                    final saved = await showDialog<bool>(context: context, builder: (_) => _OfferEditor(familyId: familyId, products: products, cats: cats, currency: cfg.currency));
                    if (saved == true) await reload();
                  },
                  icon: const Icon(Icons.add),
                  label: Text(context.t('shop.addOffer')),
                ),
              ),
            const _Gap(),
            if (offers.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.empty'), style: AppText.bodyMuted))),
            for (final o in offers)
              Builder(
                builder: (context) {
                  final st = o.statusAt(now);
                  return Card(
                    child: ListTile(
                      title: Text(o.title(ar)),
                      subtitle: Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(target(o), style: AppText.caption),
                          Text(o.discountedPrice != null ? '${context.l10n.inlineArrow} ${context.l10n.number(o.discountedPrice!)}' : '-${context.l10n.number(o.discountPercent ?? 0)}%', style: AppText.caption.copyWith(fontWeight: FontWeight.w800)),
                          Text('${_stamp(context, o.start)} ${context.l10n.inlineArrow} ${_stamp(context, o.end)}', style: AppText.caption),
                          if (o.limit != null) Text('${context.l10n.number(o.sold)}/${context.l10n.number(o.limit!)}', style: AppText.caption),
                          _Status(context.t('shop.os2.${st.name}'), _offerColor(st)),
                        ],
                      ),
                      trailing: Wrap(
                        children: [
                          if (_can(context, ShopPerm.offersEdit, familyId))
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () async {
                                final saved = await showDialog<bool>(context: context, builder: (_) => _OfferEditor(familyId: familyId, products: products, cats: cats, currency: cfg.currency, offer: o));
                                if (saved == true) await reload();
                              },
                            ),
                          if (_can(context, ShopPerm.offersPublish, familyId) && o.stored != OfferStatus.archived)
                            IconButton(
                              tooltip: o.stored == OfferStatus.active ? context.t('shop.o.disable') : context.t('shop.o.publish'),
                              icon: Icon(o.stored == OfferStatus.active ? Icons.pause_circle_outline : Icons.publish_outlined),
                              onPressed: () => _op(context, _repo.setOfferState(me, familyId, o.id, o.stored == OfferStatus.active ? OfferStatus.disabled : OfferStatus.active), ok: 'shop.done', then: reload),
                            ),
                          if (_can(context, ShopPerm.offersDelete, familyId))
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: AppColors.danger),
                              onPressed: () async {
                                if (await _confirm(context, context.t('shop.deleteOffer'), context.t('shop.deleteOfferBody'), action: context.t('common.delete')) && context.mounted) {
                                  await _op(context, _repo.deleteOffer(me, familyId, o.id), ok: 'shop.done', then: reload);
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _OfferEditor extends StatefulWidget {
  const _OfferEditor({required this.familyId, required this.products, required this.cats, required this.currency, this.offer});

  final String familyId;
  final List<ShopProduct> products;
  final List<ShopCategory> cats;
  final ShopCurrency currency;
  final ShopOffer? offer;

  @override
  State<_OfferEditor> createState() => _OfferEditorState();
}

class _OfferEditorState extends State<_OfferEditor> {
  late final ShopOffer? o = widget.offer;
  late final titleAr = TextEditingController(text: o?.titleAr ?? '');
  late final titleEn = TextEditingController(text: o?.titleEn ?? '');
  late final descAr = TextEditingController(text: o?.descAr ?? '');
  late final descEn = TextEditingController(text: o?.descEn ?? '');
  late String? image = o?.image;
  late final percent = TextEditingController(text: '${o?.discountPercent ?? 20}');
  late final fixed = TextEditingController(text: '${o?.discountedPrice ?? ''}');
  late final maxUser = TextEditingController(text: '${o?.maxPerUser ?? ''}');
  late final limit = TextEditingController(text: '${o?.limit ?? ''}');
  late OfferTarget target = o?.target ?? OfferTarget.product;
  late String targetId = o?.targetId ?? widget.products.first.id;
  late bool useFixed = o?.discountedPrice != null;
  late DateTime? start = o?.start ?? _now();
  late DateTime? end = o?.end ?? _now().add(const Duration(hours: 3));
  late OfferStatus stored = o?.stored ?? OfferStatus.draft;
  late bool onDash = o?.showOnDashboard ?? true;
  late Set<String> grades = {...?o?.gradeIds};
  List<(String, String)> _grades = const [];
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _repo.grades(context.me, widget.familyId).then((r) {
      if (mounted) setState(() => _grades = r.valueOrNull ?? const []);
    });
  }

  @override
  void dispose() {
    for (final c in [titleAr, titleEn, descAr, descEn, percent, fixed, maxUser, limit]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final base = o ?? ShopOffer(id: '', familyId: widget.familyId);
    final next = ShopOffer(
      id: base.id,
      familyId: widget.familyId,
      titleAr: titleAr.text.trim(),
      titleEn: titleEn.text.trim(),
      descAr: descAr.text.trim(),
      descEn: descEn.text.trim(),
      target: target,
      targetId: targetId,
      image: (image ?? '').trim().isEmpty ? null : image!.trim(),
      discountPercent: useFixed ? null : int.tryParse(percent.text),
      discountedPrice: useFixed && target == OfferTarget.product ? int.tryParse(fixed.text) : null,
      start: start,
      end: end,
      gradeIds: grades.toList(),
      stored: stored,
      maxPerUser: int.tryParse(maxUser.text),
      limit: int.tryParse(limit.text),
      sold: base.sold,
      showOnDashboard: onDash,
    );
    setState(() {
      _busy = true;
      _err = null;
    });
    final r = await _repo.saveOffer(context.me, next);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() {
        _busy = false;
        _err = failText(context, f);
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final targets = target == OfferTarget.product ? [for (final p in widget.products) (p.id, p.name(ar))] : [for (final c in widget.cats) (c.id, c.name(ar))];
    if (!targets.any((t) => t.$1 == targetId) && targets.isNotEmpty) targetId = targets.first.$1;
    final canPublish = _can(context, ShopPerm.offersPublish, widget.familyId);
    return AlertDialog(
      title: Text(o == null ? context.t('shop.addOffer') : context.t('shop.editOffer')),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(titleAr, context.t('shop.f.nameAr'), width: 290), _tf(titleEn, context.t('shop.f.nameEn'), width: 290)]),
              const _Gap(),
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(descAr, context.t('shop.f.descAr'), lines: 2, width: 290), _tf(descEn, context.t('shop.f.descEn'), lines: 2, width: 290)]),
              const _Gap(),
              MediaImageField(label: context.t('shop.o.banner'), value: image, onChanged: (v) => setState(() => image = v), spec: MediaFieldSpec(feature: 'shop.offer', category: MediaCategory.banners, aspect: 2.2, familyId: widget.familyId)),
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<OfferTarget>(
                    segments: [ButtonSegment(value: OfferTarget.product, label: Text(context.t('shop.o.product'))), ButtonSegment(value: OfferTarget.category, label: Text(context.t('shop.o.category')))],
                    selected: {target},
                    onSelectionChanged: (s) => setState(() {
                      target = s.first;
                      if (target == OfferTarget.category) useFixed = false;
                    }),
                  ),
                  SizedBox(
                    width: 260,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('t$target'),
                      initialValue: targetId,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: context.t('shop.o.target'), isDense: true, border: const OutlineInputBorder()),
                      items: [for (final t in targets) DropdownMenuItem(value: t.$1, child: Text(t.$2, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => targetId = v ?? targetId),
                    ),
                  ),
                ],
              ),
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (target == OfferTarget.product) FilterChip(label: Text(context.t('shop.o.fixedPrice')), selected: useFixed, onSelected: (v) => setState(() => useFixed = v)),
                  if (useFixed) _tf(fixed, '${context.t('shop.o.discountedPrice')} (${widget.currency.name(ar)})', number: true, width: 220) else _tf(percent, context.t('shop.o.percent'), number: true, width: 160),
                  _tf(maxUser, context.t('shop.o.maxPerUser'), number: true, width: 160),
                  _tf(limit, context.t('shop.o.limit'), number: true, width: 160),
                ],
              ),
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(icon: const Icon(Icons.event_available), label: Text('${context.t('shop.o.start')}: ${_stamp(context, start)}'), onPressed: () async {
                    final v = await _pickCairo(context, start);
                    if (v != null) setState(() => start = v);
                  }),
                  OutlinedButton.icon(icon: const Icon(Icons.event_busy), label: Text('${context.t('shop.o.end')}: ${_stamp(context, end)}'), onPressed: () async {
                    final v = await _pickCairo(context, end);
                    if (v != null) setState(() => end = v);
                  }),
                ],
              ),
              Text(context.t('shop.o.cairoNote'), style: AppText.caption),
              const _Gap(),
              Text(context.t('shop.o.audience'), style: AppText.h3),
              Wrap(
                spacing: 6,
                children: [
                  FilterChip(label: Text(context.t('shop.o.allMembers')), selected: grades.isEmpty, onSelected: (_) => setState(grades.clear)),
                  for (final g in _grades) FilterChip(label: Text(g.$2), selected: grades.contains(g.$1), onSelected: (v) => setState(() => v ? grades.add(g.$1) : grades.remove(g.$1))),
                ],
              ),
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(label: Text(context.t('shop.o.onDashboard')), selected: onDash, onSelected: (v) => setState(() => onDash = v)),
                  // Saving as a draft needs no publish right; going live does.
                  SegmentedButton<OfferStatus>(
                    segments: [ButtonSegment(value: OfferStatus.draft, label: Text(context.t('shop.os2.draft'))), ButtonSegment(value: OfferStatus.active, label: Text(context.t('shop.o.publish')), enabled: canPublish), ButtonSegment(value: OfferStatus.disabled, label: Text(context.t('shop.os2.disabled')))],
                    selected: {stored == OfferStatus.archived ? OfferStatus.draft : stored},
                    onSelectionChanged: (s) => setState(() => stored = s.first),
                  ),
                ],
              ),
              if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_err!, style: AppText.body.copyWith(color: AppColors.danger))),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(context.t('common.cancel'))), FilledButton(onPressed: _busy ? null : _save, child: Text(context.t('common.save')))],
    );
  }
}

// ───────────────────────────── inventory

class ShopInventoryAdminPage extends StatelessWidget {
  const ShopInventoryAdminPage({required this.familyId, super.key});

  final String familyId;

  Future<void> _adjust(BuildContext context, ShopProduct p, Future<void> Function() reload) async {
    final amount = TextEditingController(text: '1');
    final note = TextEditingController();
    var sign = 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('${ctx.t('shop.s.inventory')}: ${p.name(ctx.isArabic)}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${ctx.t('shop.stock')}: ${p.quantity}', style: AppText.h3),
              const _Gap(),
              SegmentedButton<int>(segments: [ButtonSegment(value: 1, label: Text(ctx.t('shop.addStock'))), ButtonSegment(value: -1, label: Text(ctx.t('shop.removeStock')))], selected: {sign}, onSelectionChanged: (s) => set(() => sign = s.first)),
              const _Gap(),
              _tf(amount, ctx.t('shop.f.quantity'), number: true),
              const _Gap(),
              _tf(note, ctx.t('shop.note')),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save')))],
        ),
      ),
    );
    final n = int.tryParse(amount.text) ?? 0;
    if (ok == true && n > 0 && context.mounted) await _op(context, _repo.adjustStock(context.me, familyId, p.id, sign * n, note: note.text), ok: 'shop.done', then: reload);
    amount.dispose();
    note.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final can = _can(context, ShopPerm.inventoryManage, familyId);
    return ContentAsync<List<ShopProduct>>(
      load: () => _repo.products(me, familyId),
      builder: (context, list, reload) {
        final shown = [for (final p in list) if (p.status != ProductStatus.archived) p];
        return WindowedListView<ShopProduct>(
          pageSize: 25,
          items: shown,
          itemBuilder: (context, p, _) =>
              Builder(
                builder: (context) {
                  final low = p.quantity != null && p.quantity! > 0 && p.quantity! <= 3;
                  final out = p.quantity != null && p.quantity! <= 0;
                  return Card(
                    child: ListTile(
                      leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: p.images.isEmpty ? const SizedBox(width: 44, height: 44, child: Icon(Icons.card_giftcard)) : AppImage(p.images.first, width: 44, height: 44)),
                      title: Text(p.name(context.isArabic)),
                      subtitle: Wrap(
                        spacing: 8,
                        children: [
                          Text(p.unlimited ? context.t('shop.unlimited') : context.l10n.number(p.quantity!), style: AppText.h3),
                          if (out) _Status(context.t('shop.soldOut'), AppColors.danger),
                          if (low) _Status(context.t('shop.lowStock'), AppColors.warning),
                        ],
                      ),
                      trailing: can && !p.unlimited ? OutlinedButton(onPressed: () => _adjust(context, p, reload), child: Text(context.t('shop.adjust'))) : null,
                    ),
                  );
                },
              ),
        );
      },
    );
  }
}

// ───────────────────────────── orders

class ShopOrdersAdminPage extends StatefulWidget {
  const ShopOrdersAdminPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<ShopOrdersAdminPage> createState() => _ShopOrdersAdminPageState();
}

class _ShopOrdersAdminPageState extends State<ShopOrdersAdminPage> {
  OrderStatus? _status;
  int _gen = 0;

  Future<void> _move(ShopOrder o, OrderStatus to) async {
    final needsNote = to == OrderStatus.rejected || to == OrderStatus.cancelled;
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${orderStatusLabel(ctx, to)}: ${o.productName(ctx.isArabic)}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [if (to.refunds) Text(ctx.t('shop.refundNote'), style: AppText.caption), const _Gap(), _tf(note, needsNote ? ctx.t('shop.reasonReq') : ctx.t('shop.note'))]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.confirm')))],
      ),
    );
    if (ok == true && mounted) await _op(context, _repo.setOrderStatus(context.me, widget.familyId, o.id, to, note: note.text), ok: 'shop.done', then: () => setState(() => _gen++));
    note.dispose();
  }

  static const _actions = <OrderStatus, List<OrderStatus>>{
    OrderStatus.pending: [OrderStatus.approved, OrderStatus.rejected],
    OrderStatus.approved: [OrderStatus.ready, OrderStatus.completed, OrderStatus.rejected],
    OrderStatus.ready: [OrderStatus.completed, OrderStatus.cancelled],
  };

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    final can = _can(context, ShopPerm.ordersManage, fam);
    return ContentAsync<(List<ShopOrder>, Map<String, String>)>(
      key: ValueKey('o$_gen'),
      load: () async {
        final r = await _repo.orders(me, fam);
        if (r.isErr) return Result.err(r.failureOrNull!);
        final studs = (await _repo.students(me, fam)).valueOrNull ?? const <ShopStudent>[];
        return Result.ok((r.valueOrNull!, {for (final s in studs) s.id: s.name}));
      },
      builder: (context, d, _) {
        final (all, names) = d;
        final list = [for (final o in all) if (_status == null || o.status == _status) o];
        return WindowedListView<ShopOrder>(
          pageSize: 25,
          items: list,
          header: [
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: Text(context.t('shop.all')), selected: _status == null, onSelected: (_) => setState(() => _status = null))),
                  for (final s in OrderStatus.values)
                    Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: Text('${orderStatusLabel(context, s)} (${all.where((o) => o.status == s).length})'), selected: _status == s, onSelected: (_) => setState(() => _status = s))),
                ],
              ),
            ),
            const _Gap(),
            if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.noOrders'), style: AppText.bodyMuted))),
          ],
          itemBuilder: (context, o, _) =>
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [Expanded(child: Text(o.productName(context.isArabic), style: AppText.h3)), _Status(orderStatusLabel(context, o.status), orderStatusColor(o.status))]),
                      Text('${names[o.studentId] ?? o.studentId} · ${context.t('shop.qty')}: ${context.l10n.number(o.qty)} · ${context.t('shop.total')}: ${context.l10n.number(o.total)} · ${cairoStamp(context, o.createdAt)}', style: AppText.caption),
                      if (o.handledBy != null) Text('${context.t('shop.handledBy')}: ${o.handledBy}', style: AppText.caption),
                      if (o.note.isNotEmpty || o.noteEn.isNotEmpty) Text(o.displayNote(context.isArabic), style: AppText.caption),
                      if (can && _actions[o.status] != null)
                        Wrap(spacing: 8, children: [for (final to in _actions[o.status]!) TextButton(onPressed: () => _move(o, to), child: Text(orderStatusLabel(context, to)))]),
                    ],
                  ),
                ),
              ),
        );
      },
    );
  }
}

// ───────────────────────────── currency settings

class ShopCurrencyAdminPage extends StatefulWidget {
  const ShopCurrencyAdminPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<ShopCurrencyAdminPage> createState() => _ShopCurrencyAdminPageState();
}

class _ShopCurrencyAdminPageState extends State<ShopCurrencyAdminPage> {
  FamilyShopConfig? _cfg;
  final _c = <String, TextEditingController>{};
  bool _busy = false;

  TextEditingController _ctl(String k, String v) => _c.putIfAbsent(k, () => TextEditingController(text: v));

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  ShopCurrency _currency() => _cfg!.currency.copyWith(
    nameAr: _c['nameAr']?.text.trim(),
    nameEn: _c['nameEn']?.text.trim(),
    pluralAr: _c['pluralAr']?.text.trim(),
    pluralEn: _c['pluralEn']?.text.trim(),
    color: _c['color']?.text.trim(),
    descriptionAr: _c['descAr']?.text.trim(),
    descriptionEn: _c['descEn']?.text.trim(),
  );

  Future<void> _save() async {
    final cfg = _cfg!.copyWith(
      currency: _currency(),
      titleAr: _c['titleAr']?.text.trim(),
      titleEn: _c['titleEn']?.text.trim(),
      accent: _c['accent']?.text.trim(),
      orderExpiryDays: int.tryParse(_c['expiry']?.text ?? ''),
    );
    setState(() => _busy = true);
    final done = await _op(context, _repo.saveConfig(context.me, cfg), ok: 'shop.saved');
    if (!mounted) return;
    FamilyCurrencyChip.invalidate();
    setState(() => _busy = false);
    if (done) setState(() => _cfg = cfg);
  }

  @override
  Widget build(BuildContext context) {
    final fam = widget.familyId;
    final canCur = _can(context, ShopPerm.currencySettings, fam);
    final canCfg = _can(context, ShopPerm.manage, fam);
    return ContentAsync<FamilyShopConfig>(
      load: () => _repo.config(context.me, fam),
      builder: (context, loaded, _) {
        _cfg ??= loaded;
        final cfg = _cfg!;
        final cur = cfg.currency;
        final cur2 = _c.isEmpty ? cur : _currency();
        return ListView(
          children: [
            if (!canCur) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(context.t('shop.currencyLocked'), style: AppText.caption.copyWith(color: AppColors.warning))),
            Panel(
              title: context.t('shop.c.preview'),
              child: Wrap(
                spacing: 20,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CurrencyAmount(cur2, 1, size: 30, style: AppText.h2),
                  CurrencyAmount(cur2, 250, size: 30, style: AppText.h2),
                  CurrencyAmount(cur2, -50, size: 22, signed: true),
                ],
              ),
            ),
            if (canCur) const _Gap(),
            if (canCur) Panel(
              title: context.t('shop.c.names'),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _tf(_ctl('nameAr', cur.nameAr), context.t('shop.c.nameAr'), enabled: canCur, width: 240),
                  _tf(_ctl('pluralAr', cur.pluralAr), context.t('shop.c.pluralAr'), enabled: canCur, width: 240),
                  _tf(_ctl('nameEn', cur.nameEn), context.t('shop.c.nameEn'), enabled: canCur, width: 240),
                  _tf(_ctl('pluralEn', cur.pluralEn), context.t('shop.c.pluralEn'), enabled: canCur, width: 240),
                  _tf(_ctl('descAr', cur.descriptionAr), context.t('shop.c.descAr'), enabled: canCur, width: 360),
                  _tf(_ctl('descEn', cur.descriptionEn), context.t('shop.c.descEn'), enabled: canCur, width: 360),
                ],
              ),
            ),
            if (canCur) const _Gap(),
            if (canCur) Panel(
              title: context.t('shop.c.look'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in CurrencyIcons.map.entries)
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: canCur ? () => setState(() => _cfg = cfg.copyWith(currency: _currency().copyWith(icon: e.key))) : null,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cur.icon == e.key ? AppColors.wine : Colors.transparent, width: 2)),
                            child: CurrencyIcon(cur.copyWith(icon: e.key, color: _c['color']?.text ?? cur.color), size: 34),
                          ),
                        ),
                    ],
                  ),
                  const _Gap(),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _tf(_ctl('color', cur.color), context.t('shop.c.color'), enabled: canCur, width: 150, hint: '#C9A227'),
                      SizedBox(
                        width: 250,
                        child: DropdownButtonFormField<CurrencyFormat>(
                          initialValue: cur.format,
                          decoration: InputDecoration(labelText: context.t('shop.c.format'), isDense: true, border: const OutlineInputBorder()),
                          items: [for (final f in CurrencyFormat.values) DropdownMenuItem(value: f, child: Text(context.t('shop.c.fmt.${f.name}')))],
                          onChanged: canCur ? (v) => setState(() => _cfg = cfg.copyWith(currency: _currency().copyWith(format: v))) : null,
                        ),
                      ),
                      FilterChip(label: Text(context.t('shop.c.active')), selected: cur.active, onSelected: canCur ? (v) => setState(() => _cfg = cfg.copyWith(currency: _currency().copyWith(active: v))) : null),
                    ],
                  ),
                  const _Gap(),
                  Text(context.t('shop.c.imageIcon'), style: AppText.caption),
                  _tf(TextEditingController(text: cur.isImageIcon ? cur.icon : '')..addListener(() {}), context.t('shop.c.imagePath'), enabled: false, hint: context.t('shop.c.imageHint')),
                ],
              ),
            ),
            if (canCfg) const _Gap(),
            if (canCfg) Panel(
              title: context.t('shop.c.shop'),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('shop.c.enabled')), value: cfg.enabled, onChanged: canCfg ? (v) => setState(() => _cfg = cfg.copyWith(enabled: v, currency: _currency())) : null),
                  _tf(_ctl('titleAr', cfg.titleAr), context.t('shop.c.titleAr'), enabled: canCfg, width: 280),
                  _tf(_ctl('titleEn', cfg.titleEn), context.t('shop.c.titleEn'), enabled: canCfg, width: 280),
                  _tf(_ctl('accent', cfg.accent), context.t('shop.c.accent'), enabled: canCfg, width: 150),
                  _tf(_ctl('expiry', '${cfg.orderExpiryDays}'), context.t('shop.c.expiry'), number: true, enabled: canCfg, width: 220),
                ],
              ),
            ),
            const _Gap(),
            if (canCfg || canCur) Align(alignment: AlignmentDirectional.centerStart, child: FilledButton.icon(onPressed: _busy ? null : _save, icon: const Icon(Icons.save_outlined), label: Text(context.t('common.save')))),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── distribution

class ShopDistributionPage extends StatefulWidget {
  const ShopDistributionPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<ShopDistributionPage> createState() => _ShopDistributionPageState();
}

class _ShopDistributionPageState extends State<ShopDistributionPage> {
  String _q = '';

  Future<void> _give(ShopStudent s, FamilyShopConfig cfg, Future<void> Function() reload) async {
    final amount = TextEditingController();
    final reason = TextEditingController();
    String? err;
    // Step 1: amount + reason (both required).
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ctx.t('shop.d.title')),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [CircleAvatar(radius: 24, backgroundImage: s.avatar == null ? null : AssetImage(s.avatar!), child: s.avatar == null ? Text(s.name.characters.first) : null), const SizedBox(width: 12), Expanded(child: Text(s.name, style: AppText.h3))]),
                const _Gap(),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${ctx.t('shop.d.current')}: ', style: AppText.bodyMuted),
                    CurrencyAmount(cfg.currency, s.balance),
                  ],
                ),
                const _Gap(),
                _tf(amount, '${ctx.t('shop.d.amount')} (${cfg.currency.name(ctx.isArabic)})', number: true),
                const _Gap(),
                _tf(reason, ctx.t('shop.d.reason'), lines: 2, hint: ctx.t('shop.d.reasonHint')),
                if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: AppText.caption.copyWith(color: AppColors.danger))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
            FilledButton(
              onPressed: () {
                final e = WalletRules.validateDistribution(int.tryParse(amount.text) ?? 0, reason.text);
                if (e != null) {
                  set(() => err = ctx.t(e));
                } else {
                  Navigator.pop(ctx, true);
                }
              },
              child: Text(ctx.t('common.next')),
            ),
          ],
        ),
      ),
    );
    final n = int.tryParse(amount.text) ?? 0;
    final why = reason.text.trim();
    amount.dispose();
    reason.dispose();
    if (go != true || !mounted) return;
    // Step 2: confirmation summary.
    final me = context.me;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('shop.d.confirmTitle')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv(ctx, ctx.t('shop.d.student'), Text(s.name)),
            _kv(ctx, ctx.t('shop.d.current'), CurrencyAmount(cfg.currency, s.balance)),
            _kv(ctx, ctx.t('shop.d.amount'), CurrencyAmount(cfg.currency, n, signed: true, color: AppColors.success)),
            _kv(ctx, ctx.t('shop.d.newBalance'), CurrencyAmount(cfg.currency, s.balance + n, style: AppText.h3)),
            _kv(ctx, ctx.t('shop.d.reason'), Text(why)),
            _kv(ctx, ctx.t('shop.d.by'), Text(me.fullName)),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.back'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('shop.d.confirm')))],
      ),
    );
    if (ok != true || !mounted) return;
    final key = 'dist-${me.id}-${s.id}-${DateTime.now().microsecondsSinceEpoch}';
    final r = await _repo.distribute(me, familyId: widget.familyId, studentId: s.id, amount: n, reason: why, key: key);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      showAppSnack(context, failText(context, f), error: true);
      return;
    }
    showAppSnack(context, context.t('shop.d.done', {'name': s.name, 'balance': cfg.currency.format_(r.valueOrNull!.newBalance, context.isArabic)}));
    await reload();
  }

  Widget _kv(BuildContext c, String k, Widget v) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Flexible(child: Text(k, style: AppText.bodyMuted)), const SizedBox(width: 16), Flexible(child: v)]));

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    return ContentAsync<(List<ShopStudent>, FamilyShopConfig)>(
      load: () async {
        final s = await _repo.students(me, fam);
        if (s.isErr) return Result.err(s.failureOrNull!);
        return Result.ok((s.valueOrNull!, (await _repo.config(me, fam)).valueOrNull ?? FamilyShopConfig(familyId: fam)));
      },
      builder: (context, d, reload) {
        final (all, cfg) = d;
        final needle = _q.trim().toLowerCase();
        final list = [for (final s in all) if (needle.isEmpty || s.name.toLowerCase().contains(needle))s];
        final canGive = _can(context, ShopPerm.currencyDistribute, fam);
        return ListView(
          children: [
            SizedBox(width: 320, child: TextField(onChanged: (v) => setState(() => _q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('shop.d.search'), isDense: true, border: const OutlineInputBorder()))),
            const _Gap(),
            if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.d.none'), style: AppText.bodyMuted))),
            for (final s in list)
              Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundImage: s.avatar == null ? null : AssetImage(s.avatar!), child: s.avatar == null ? Text(s.name.characters.first) : null),
                  title: Text(s.name),
                  subtitle: s.className.isEmpty ? null : Text(s.className, style: AppText.caption),
                  trailing: Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CurrencyAmount(cfg.currency, s.balance, size: 18),
                      IconButton(
                        tooltip: context.t('shop.wallet'),
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        onPressed: () async {
                          final w = await _repo.wallet(me, studentId: s.id);
                          if (!context.mounted) return;
                          if (w.isErr) {
                            showAppSnack(context, failText(context, w.failureOrNull!), error: true);
                            return;
                          }
                          await showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              child: LayoutBuilder(
                                builder: (context, constraints) => SizedBox(
                                  width: math.min(640.0, constraints.maxWidth).toDouble(),
                                  height: math.min(560.0, constraints.maxHeight).toDouble(),
                                  child: WalletBody(wallet: w.valueOrNull!),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (canGive) FilledButton.icon(onPressed: cfg.currency.active ? () => _give(s, cfg, reload) : null, icon: const Icon(Icons.add, size: 18), label: Text(context.t('shop.d.add'))),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── transactions

class ShopTransactionsPage extends StatefulWidget {
  const ShopTransactionsPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<ShopTransactionsPage> createState() => _ShopTransactionsPageState();
}

class _ShopTransactionsPageState extends State<ShopTransactionsPage> {
  String? _student;
  TxType? _type;
  String? _issuer;
  DateTime? _from;
  DateTime? _to;
  int _gen = 0;

  Future<void> _reverse(CurrencyTransaction t) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('shop.t.reverseTitle')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [Text(ctx.t('shop.t.reverseBody')), const _Gap(), _tf(reason, ctx.t('shop.reasonReq'))]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('shop.t.reverse')))],
      ),
    );
    if (ok == true && mounted) await _op(context, _repo.reverse(context.me, familyId: widget.familyId, txId: t.id, reason: reason.text), ok: 'shop.done', then: () => setState(() => _gen++));
    reason.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    return ContentAsync<(List<CurrencyTransaction>, Map<String, String>, FamilyShopConfig)>(
      key: ValueKey('t$_gen$_student$_type$_issuer$_from$_to'),
      load: () async {
        final r = await _repo.ledger(me, fam, filter: LedgerFilter(studentId: _student, issuerId: _issuer, type: _type, from: _from, to: _to));
        if (r.isErr) return Result.err(r.failureOrNull!);
        final studs = (await _repo.students(me, fam)).valueOrNull ?? const <ShopStudent>[];
        return Result.ok((r.valueOrNull!, {for (final s in studs) s.id: s.name}, (await _repo.config(me, fam)).valueOrNull ?? FamilyShopConfig(familyId: fam)));
      },
      builder: (context, d, _) {
        final (list, names, cfg) = d;
        final issuers = {for (final t in list) t.issuerId};
        final canRev = _can(context, ShopPerm.currencyDistribute, fam);
        return WindowedListView<CurrencyTransaction>(
          pageSize: 30,
          items: list,
          header: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<String?>(value: _student, hint: Text(context.t('shop.t.student')), items: [DropdownMenuItem(value: null, child: Text(context.t('shop.all'))), for (final e in names.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => setState(() => _student = v)),
                DropdownButton<String?>(value: issuers.contains(_issuer) ? _issuer : null, hint: Text(context.t('shop.t.manager')), items: [DropdownMenuItem(value: null, child: Text(context.t('shop.all'))), for (final i in issuers) DropdownMenuItem(value: i, child: Text(names[i] ?? i))], onChanged: (v) => setState(() => _issuer = v)),
                DropdownButton<TxType?>(value: _type, hint: Text(context.t('shop.t.type')), items: [DropdownMenuItem(value: null, child: Text(context.t('shop.all'))), for (final t in TxType.values) DropdownMenuItem(value: t, child: Text(context.t('shop.tx.${t.name}')))], onChanged: (v) => setState(() => _type = v)),
                OutlinedButton.icon(
                  icon: const Icon(Icons.date_range),
                  label: Text(_from == null ? context.t('shop.t.range') : '${_stamp(context, _from)} ${context.l10n.inlineArrow} ${_stamp(context, _to)}'),
                  onPressed: () async {
                    final r = await showDateRangePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime(2100));
                    if (r != null) {
                      setState(() {
                        _from = CairoTime.fromWall(r.start.year, r.start.month, r.start.day);
                        _to = CairoTime.fromWall(r.end.year, r.end.month, r.end.day).add(const Duration(days: 1));
                      });
                    }
                  },
                ),
                if (_student != null || _type != null || _issuer != null || _from != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _student = null;
                      _type = null;
                      _issuer = null;
                      _from = null;
                      _to = null;
                    }),
                    child: Text(context.t('shop.t.clear')),
                  ),
              ],
            ),
            const _Gap(),
            if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.noTx'), style: AppText.bodyMuted))),
          ],
          itemBuilder: (context, t, _) =>
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TxTile(tx: t, currency: cfg.currency, showStudent: true, studentName: names[t.studentId] ?? t.studentId),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16, bottom: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text('${context.t('shop.t.by')}: ${names[t.issuerId] ?? t.issuerId} (${t.issuerRole})', style: AppText.caption)),
                        if (canRev && t.type == TxType.distribution && !list.any((x) => x.refId == t.id && x.type == TxType.reversal)) TextButton(onPressed: () => _reverse(t), child: Text(context.t('shop.t.reverse'))),
                      ],
                    ),
                  ),
                ],
              ),
        );
      },
    );
  }
}

// ───────────────────────────── analytics

class ShopAnalyticsPage extends StatelessWidget {
  const ShopAnalyticsPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ContentAsync<(ShopStats, List<ShopProduct>, List<ShopCategory>)>(
      load: () async {
        final s = await _repo.stats(me, familyId);
        if (s.isErr) return Result.err(s.failureOrNull!);
        return Result.ok((s.valueOrNull!, (await _repo.products(me, familyId)).valueOrNull ?? const <ShopProduct>[], (await _repo.categories(me, familyId)).valueOrNull ?? const <ShopCategory>[]));
      },
      builder: (context, d, _) {
        final (s, products, cats) = d;
        final ar = context.isArabic;
        List<MapEntry<String, num>> named(List<(String, int)> rows, String Function(String) f) => [for (final r in rows) MapEntry<String, num>(f(r.$1), r.$2)];
        return ListView(
          children: [
            AutoGrid(
              minWidth: 170,
              children: [
                StatCard(icon: Icons.inventory_2_outlined, label: context.t('shop.a.totalProducts'), value: '${s.totalProducts}'),
                StatCard(icon: Icons.check_circle_outline, label: context.t('shop.a.activeProducts'), value: '${s.activeProducts}'),
                StatCard(icon: Icons.production_quantity_limits, label: context.t('shop.a.outOfStock'), value: '${s.outOfStock}'),
                StatCard(icon: Icons.local_offer_outlined, label: context.t('shop.a.activeOffers'), value: '${s.activeOffers}'),
                StatCard(icon: Icons.receipt_long_outlined, label: context.t('shop.a.totalOrders'), value: '${s.totalOrders}'),
                StatCard(icon: Icons.hourglass_empty, label: context.t('shop.a.pendingOrders'), value: '${s.pendingOrders}'),
                StatCard(icon: Icons.task_alt, label: context.t('shop.a.completedOrders'), value: '${s.completedOrders}'),
                StatCard(icon: Icons.card_giftcard, label: context.t('shop.a.distributed'), value: '${s.distributed}'),
                StatCard(icon: Icons.shopping_bag_outlined, label: context.t('shop.a.spent'), value: '${s.spent}'),
                StatCard(icon: Icons.groups_outlined, label: context.t('shop.a.participants'), value: '${s.participants}'),
              ],
            ),
            const _Gap(),
            AutoGrid(
              minWidth: 320,
              children: [
                Panel(title: context.t('shop.a.topProducts'), child: BarList(entries: named(s.topProducts, (id) => products.where((p) => p.id == id).firstOrNull?.name(ar) ?? id))),
                Panel(title: context.t('shop.a.topCategories'), child: BarList(entries: named(s.topCategories, (id) => cats.where((c) => c.id == id).firstOrNull?.name(ar) ?? id))),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── permissions

class ShopPermissionsPage extends StatelessWidget {
  const ShopPermissionsPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    const roles = ['secretary', 'assistantSecretary', 'servant'];
    return ListView(
      children: [
        Panel(
          title: context.t('shop.p.title'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('shop.p.body'), style: AppText.body),
              const _Gap(),
              FilledButton.icon(onPressed: () => context.go(DashRoutes.permissions), icon: const Icon(Icons.admin_panel_settings_outlined), label: Text(context.t('shop.p.open'))),
            ],
          ),
        ),
        const _Gap(),
        Panel(
          title: context.t('shop.p.defaults'),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [DataColumn(label: Text(context.t('shop.p.action'))), for (final r in roles) DataColumn(label: Text(context.t('role.$r')))],
              rows: [
                for (final a in ShopPerm.all)
                  DataRow(cells: [
                    DataCell(Text(context.t('perm.a.shop.$a'))),
                    for (final r in roles) DataCell(Icon(ShopPerm.defaultAllows(r, a) ? Icons.check_circle : Icons.remove_circle_outline, size: 18, color: ShopPerm.defaultAllows(r, a) ? AppColors.success : AppColors.textMuted)),
                  ]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── audit

class ShopAuditPage extends StatelessWidget {
  const ShopAuditPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) => ContentAsync<List<ShopAuditLine>>(
    load: () => _repo.audit(context.me, familyId),
    builder: (context, list, _) => WindowedListView<ShopAuditLine>(
      pageSize: 40,
      items: list,
      empty: Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.empty'), style: AppText.bodyMuted))),
      itemBuilder: (context, e, _) => Card(
        child: ListTile(
          dense: true,
          title: Text(e.action),
          subtitle: Text('${e.actor} · ${cairoStamp(context, e.at)}${e.target.isEmpty ? '' : ' · ${e.target}'}${e.detail.isEmpty ? '' : '\n${e.detail}'}', style: AppText.caption),
        ),
      ),
    ),
  );
}

// ───────────────────────────── category promo banners

Color _bannerColor(CategoryBanner b, DateTime now) {
  if (b.stored == BannerStatus.disabled) return AppColors.slate;
  if (b.stored == BannerStatus.draft) return AppColors.warning;
  return b.liveAt(now) ? AppColors.success : AppColors.info;
}

String _bannerState(BuildContext context, CategoryBanner b, DateTime now) {
  if (b.stored == BannerStatus.published && !b.liveAt(now)) return context.t(b.start != null && now.isBefore(b.start!) ? 'shop.bn.scheduled' : 'shop.bn.ended');
  return context.t('shop.bn.${b.stored.name}');
}

class ShopBannersAdminPage extends StatelessWidget {
  const ShopBannersAdminPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ContentAsync<(List<CategoryBanner>, List<ShopProduct>, List<ShopCategory>)>(
      load: () async {
        final b = await _repo.banners(me, familyId);
        if (b.isErr) return Result.err(b.failureOrNull!);
        return Result.ok((
          b.valueOrNull!,
          (await _repo.products(me, familyId)).valueOrNull ?? const <ShopProduct>[],
          (await _repo.categories(me, familyId)).valueOrNull ?? const <ShopCategory>[],
        ));
      },
      builder: (context, d, reload) {
        final (banners, products, cats) = d;
        final ar = context.isArabic;
        final now = _now();
        final canReorder = _can(context, ShopPerm.bannersReorder, familyId);
        Future<void> move(int i, int delta) async {
          final ids = [for (final b in banners) b.id];
          final j = i + delta;
          if (j < 0 || j >= ids.length) return;
          ids.insert(j, ids.removeAt(i));
          await _op(context, _repo.reorderBanners(me, familyId, ids), then: reload);
        }

        return ListView(
          children: [
            if (_can(context, ShopPerm.bannersCreate, familyId))
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: cats.isEmpty ? null : () async {
                    final saved = await showDialog<bool>(context: context, builder: (_) => _BannerEditor(familyId: familyId, products: products, cats: cats));
                    if (saved == true) await reload();
                  },
                  icon: const Icon(Icons.add),
                  label: Text(context.t('shop.bn.add')),
                ),
              ),
            const _Gap(),
            if (banners.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Center(child: Text(context.t('shop.empty'), style: AppText.bodyMuted))),
            for (var i = 0; i < banners.length; i++)
              Card(
                child: ListTile(
                  title: Text(banners[i].title(ar)),
                  subtitle: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(cats.where((c) => c.id == banners[i].categoryId).firstOrNull?.name(ar) ?? '—', style: AppText.caption.copyWith(fontWeight: FontWeight.w800)),
                      Text('${context.t('shop.bn.sort.${banners[i].sort.name}')} · ${banners[i].autoPlay ? '${banners[i].intervalSeconds}s' : context.t('shop.bn.manual')}', style: AppText.caption),
                      if (banners[i].start != null || banners[i].end != null) Text('${_stamp(context, banners[i].start)} ${context.l10n.inlineArrow} ${_stamp(context, banners[i].end)}', style: AppText.caption),
                      _Status(_bannerState(context, banners[i], now), _bannerColor(banners[i], now)),
                    ],
                  ),
                  trailing: Wrap(
                    children: [
                      if (canReorder) IconButton(tooltip: context.t('shop.bn.up'), icon: const Icon(Icons.arrow_upward), onPressed: i == 0 ? null : () => move(i, -1)),
                      if (canReorder) IconButton(tooltip: context.t('shop.bn.down'), icon: const Icon(Icons.arrow_downward), onPressed: i == banners.length - 1 ? null : () => move(i, 1)),
                      if (_can(context, ShopPerm.bannersEdit, familyId))
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            final saved = await showDialog<bool>(context: context, builder: (_) => _BannerEditor(familyId: familyId, products: products, cats: cats, banner: banners[i]));
                            if (saved == true) await reload();
                          },
                        ),
                      if (_can(context, ShopPerm.bannersPublish, familyId))
                        IconButton(
                          tooltip: banners[i].stored == BannerStatus.published ? context.t('shop.bn.disable') : context.t('shop.bn.publish'),
                          icon: Icon(banners[i].stored == BannerStatus.published ? Icons.pause_circle_outline : Icons.publish_outlined),
                          onPressed: () => _op(context, _repo.setBannerStatus(me, familyId, banners[i].id, banners[i].stored == BannerStatus.published ? BannerStatus.disabled : BannerStatus.published), ok: 'shop.done', then: reload),
                        ),
                      if (_can(context, ShopPerm.bannersDelete, familyId))
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                content: Text(ctx.t('shop.bn.deleteConfirm')),
                                actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.confirm')))],
                              ),
                            );
                            if (ok == true && context.mounted) await _op(context, _repo.deleteBanner(me, familyId, banners[i].id), ok: 'shop.done', then: reload);
                          },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BannerEditor extends StatefulWidget {
  const _BannerEditor({required this.familyId, required this.products, required this.cats, this.banner});

  final String familyId;
  final List<ShopProduct> products;
  final List<ShopCategory> cats;
  final CategoryBanner? banner;

  @override
  State<_BannerEditor> createState() => _BannerEditorState();
}

class _BannerEditorState extends State<_BannerEditor> {
  late final CategoryBanner? b = widget.banner;
  late final titleAr = TextEditingController(text: b?.titleAr ?? '');
  late final titleEn = TextEditingController(text: b?.titleEn ?? '');
  late final subAr = TextEditingController(text: b?.subtitleAr ?? '');
  late final subEn = TextEditingController(text: b?.subtitleEn ?? '');
  late final ctaAr = TextEditingController(text: b?.ctaAr ?? '');
  late final ctaEn = TextEditingController(text: b?.ctaEn ?? '');
  late final interval = TextEditingController(text: '${b?.intervalSeconds ?? 4}');
  late final maxItems = TextEditingController(text: '${b?.maxItems ?? 8}');
  late String? image = b?.image;
  late String categoryId = b?.categoryId ?? widget.cats.first.id;
  late List<String> picked = [...?b?.productIds];
  late bool featuredOnly = b?.featuredOnly ?? false;
  late bool discountedOnly = b?.discountedOnly ?? false;
  late bool availableOnly = b?.availableOnly ?? true;
  late BannerSort sort = b?.sort ?? BannerSort.featured;
  late bool autoPlay = b?.autoPlay ?? true;
  late bool swipe = b?.swipe ?? true;
  late bool countdown = b?.showCountdown ?? true;
  late BannerAnimation animation = b?.animation ?? BannerAnimation.slide;
  late BannerCta cta = b?.cta ?? BannerCta.viewCategory;
  late BannerStatus stored = b?.stored ?? BannerStatus.draft;
  late DateTime? start = b?.start;
  late DateTime? end = b?.end;
  List<BannerItem>? _preview;
  bool _busy = false;
  String? _err;

  String get _f => widget.familyId;

  @override
  void initState() {
    super.initState();
    _refreshPreview();
  }

  @override
  void dispose() {
    for (final c in [titleAr, titleEn, subAr, subEn, ctaAr, ctaEn, interval, maxItems]) {
      c.dispose();
    }
    super.dispose();
  }

  CategoryBanner _build() {
    final base = b ?? CategoryBanner(id: '', familyId: _f, categoryId: categoryId);
    return CategoryBanner(
      id: base.id,
      familyId: _f,
      categoryId: categoryId,
      titleAr: titleAr.text.trim(),
      titleEn: titleEn.text.trim(),
      subtitleAr: subAr.text.trim(),
      subtitleEn: subEn.text.trim(),
      image: (image ?? '').trim().isEmpty ? null : image!.trim(),
      productIds: picked,
      featuredOnly: featuredOnly,
      discountedOnly: discountedOnly,
      availableOnly: availableOnly,
      sort: sort,
      maxItems: int.tryParse(maxItems.text) ?? 8,
      autoPlay: autoPlay,
      intervalSeconds: int.tryParse(interval.text) ?? 4,
      swipe: swipe,
      animation: animation,
      showCountdown: countdown,
      cta: cta,
      ctaAr: ctaAr.text.trim(),
      ctaEn: ctaEn.text.trim(),
      stored: stored,
      start: start,
      end: end,
      priority: base.priority,
    );
  }

  Future<void> _refreshPreview() async {
    final r = await _repo.previewBanner(context.me, _build());
    if (mounted) setState(() => _preview = r.valueOrNull);
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final r = await _repo.saveBanner(context.me, _build());
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() {
        _busy = false;
        _err = failText(context, f);
      });
      return;
    }
    Navigator.pop(context, true);
  }

  Widget _switch(String key, bool v, ValueChanged<bool> on) => SizedBox(
    width: 290,
    child: SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t(key)), value: v, onChanged: (x) {
      setState(() => on(x));
      _refreshPreview();
    }),
  );

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final inCat = [for (final p in widget.products) if (p.categoryId == categoryId && p.visibleToStudents) p];
    final canPublish = _can(context, ShopPerm.bannersPublish, _f);
    final canSchedule = _can(context, ShopPerm.bannersSchedule, _f);
    final canProducts = _can(context, ShopPerm.bannersProducts, _f);
    final canCarousel = _can(context, ShopPerm.bannersCarousel, _f);
    final canCats = b == null || _can(context, ShopPerm.bannersCategories, _f);
    final canEdit = b == null ? _can(context, ShopPerm.bannersCreate, _f) : _can(context, ShopPerm.bannersEdit, _f);
    return AlertDialog(
      title: Text(b == null ? context.t('shop.bn.add') : context.t('shop.bn.edit')),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(titleAr, context.t('shop.f.nameAr'), width: 300, enabled: canEdit), _tf(titleEn, context.t('shop.f.nameEn'), width: 300, enabled: canEdit)]),
              const _Gap(),
              Wrap(spacing: 10, runSpacing: 10, children: [_tf(subAr, context.t('shop.bn.subtitleAr'), width: 300, enabled: canEdit), _tf(subEn, context.t('shop.bn.subtitleEn'), width: 300, enabled: canEdit)]),
              const _Gap(),
              MediaImageField(label: context.t('shop.bn.artwork'), value: image, onChanged: (v) => setState(() => image = v), spec: MediaFieldSpec(feature: 'shop.banner', category: MediaCategory.banners, aspect: 2.2, familyId: _f)),
              const _Gap(),
              if (canCats)
                DropdownButtonFormField<String>(
                  key: ValueKey('cat$categoryId'),
                  initialValue: categoryId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.t('shop.bn.category'), isDense: true, border: const OutlineInputBorder()),
                  items: [for (final c in widget.cats) DropdownMenuItem(value: c.id, child: Text(c.name(ar)))],
                  onChanged: (v) {
                    setState(() {
                      categoryId = v ?? categoryId;
                      picked = []; // a pick from the old category must never carry over
                    });
                    _refreshPreview();
                  },
                )
              else
                Text('${context.t('shop.bn.category')}: ${widget.cats.where((c) => c.id == categoryId).firstOrNull?.name(ar) ?? '—'}', style: AppText.bodyMuted),
              const _Gap(),
              Text(context.t('shop.bn.products'), style: AppText.h3),
              Wrap(
                spacing: 6,
                children: [
                  for (final p in inCat)
                    if (canProducts)
                      FilterChip(
                        label: Text(p.name(ar)),
                        selected: picked.contains(p.id),
                        onSelected: (on) {
                          setState(() => on ? picked.add(p.id) : picked.remove(p.id));
                          _refreshPreview();
                        },
                      )
                    else if (picked.contains(p.id))
                      Chip(label: Text(p.name(ar))),
                ],
              ),
              Text(context.t(picked.isEmpty ? 'shop.bn.productsAll' : 'shop.bn.productsManual'), style: AppText.caption),
              const _Gap(),
              if (canProducts) Wrap(spacing: 10, runSpacing: 0, children: [
                _switch('shop.bn.featuredOnly', featuredOnly, (v) => featuredOnly = v),
                _switch('shop.bn.discountedOnly', discountedOnly, (v) => discountedOnly = v),
                _switch('shop.bn.availableOnly', availableOnly, (v) => availableOnly = v),
              ]),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (canProducts) ...[
                    SizedBox(
                      width: 220,
                      child: DropdownButtonFormField<BannerSort>(
                        key: ValueKey('sort$sort'),
                        initialValue: sort,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: context.t('shop.bn.sortBy'), isDense: true, border: const OutlineInputBorder()),
                        items: [for (final s in BannerSort.values) DropdownMenuItem(value: s, child: Text(context.t('shop.bn.sort.${s.name}')))],
                        onChanged: (v) {
                          setState(() => sort = v ?? sort);
                          _refreshPreview();
                        },
                      ),
                    ),
                    _tf(maxItems, context.t('shop.bn.maxItems'), number: true, width: 150),
                  ],
                ],
              ),
              if (canCarousel) ...[
              const Divider(height: 24),
              Text(context.t('shop.bn.carousel'), style: AppText.h3),
              Wrap(spacing: 10, children: [
                _switch('shop.bn.autoPlay', autoPlay, (v) => autoPlay = v),
                _switch('shop.bn.swipe', swipe, (v) => swipe = v),
                _switch('shop.bn.countdown', countdown, (v) => countdown = v),
              ]),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _tf(interval, context.t('shop.bn.interval'), number: true, width: 170, enabled: canCarousel && autoPlay),
                  SegmentedButton<BannerAnimation>(
                    segments: [for (final a in BannerAnimation.values) ButtonSegment(value: a, label: Text(context.t('shop.bn.anim.${a.name}')))],
                    selected: {animation},
                    onSelectionChanged: (s) => setState(() => animation = s.first),
                  ),
                ],
              ),
              ],
              const _Gap(),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<BannerCta>(
                      key: ValueKey('cta$cta'),
                      initialValue: cta,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: context.t('shop.bn.cta'), isDense: true, border: const OutlineInputBorder()),
                      items: [for (final c in BannerCta.values) DropdownMenuItem(value: c, child: Text(context.t('shop.banner.cta.${c.name}')))],
                      onChanged: !canEdit ? null : (v) => setState(() => cta = v ?? cta),
                    ),
                  ),
                  _tf(ctaAr, context.t('shop.bn.ctaAr'), width: 190, enabled: canEdit && cta != BannerCta.none),
                  _tf(ctaEn, context.t('shop.bn.ctaEn'), width: 190, enabled: canEdit && cta != BannerCta.none),
                ],
              ),
              if (canSchedule) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_available_outlined),
                    label: Text('${context.t('shop.bn.from')}: ${_stamp(context, start)}'),
                    onPressed: () async {
                      final v = await _pickCairo(context, start);
                      if (v != null) setState(() => start = v);
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_busy_outlined),
                    label: Text('${context.t('shop.bn.to')}: ${_stamp(context, end)}'),
                    onPressed: () async {
                      final v = await _pickCairo(context, end);
                      if (v != null) setState(() => end = v);
                    },
                  ),
                  if (start != null || end != null) TextButton(onPressed: () => setState(() {
                    start = null;
                    end = null;
                  }), child: Text(context.t('shop.bn.clearSchedule'))),
                ],
              ),
              ] else if (start != null || end != null)
                Text('${context.t('shop.bn.from')}: ${_stamp(context, start)} · ${context.t('shop.bn.to')}: ${_stamp(context, end)}', style: AppText.bodyMuted),
              const _Gap(),
              if (canPublish)
                SegmentedButton<BannerStatus>(
                  segments: [for (final s in BannerStatus.values) ButtonSegment(value: s, label: Text(context.t('shop.bn.${s.name}')))],
                  selected: {stored},
                  onSelectionChanged: (s) => setState(() => stored = s.first),
                )
              else
                Pill(context.t('shop.bn.${stored.name}')),
              const Divider(height: 24),
              Text(context.t('shop.bn.preview'), style: AppText.h3),
              if (_preview == null)
                const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator())
              else if (_preview!.isEmpty)
                Text(context.t('shop.bn.previewEmpty'), style: AppText.bodyMuted)
              else
                Wrap(spacing: 6, runSpacing: 4, children: [for (final it in _preview!) Chip(visualDensity: VisualDensity.compact, label: Text('${it.product.name(ar)} · ${it.quote.unit}${it.quote.discounted ? ' (-${it.quote.percentOff}%)' : ''}'))]),
              if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: TextStyle(color: AppColors.danger))),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
        if (canEdit) FilledButton(onPressed: _busy ? null : _save, child: Text(context.t('common.save'))),
      ],
    );
  }
}
