import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/shop/domain/family_shop_access.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/shop/presentation/admin/shop_routes.dart';
import 'package:saleeb_app/features/shop/presentation/admin/shop_sections.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart';

/// What one family card shows. Every figure comes through a repository that
/// re-checks the signed-in user's rights for THAT family; a missing right
/// leaves the field `null` instead of failing the whole card.
class FamilyShopSummary {
  const FamilyShopSummary({required this.family, this.config, this.stats});

  final Family family;
  final FamilyShopConfig? config;
  final ShopStats? stats;
}

Future<Result<List<FamilyShopSummary>>> loadShopSummaries(AppUser me) async {
  final fams = await sl<FamilyRepository>().families(me);
  final list = fams.valueOrNull;
  if (list == null) return Result.err(fams.failureOrNull!);
  final access = sl<FamilyShopAccess>();
  final shop = sl<ShopRepository>();
  final out = <FamilyShopSummary>[];
  for (final f in list) {
    if (!access.can(me, ShopPerm.view, f.id)) continue;
    out.add(FamilyShopSummary(family: f, config: (await shop.config(me, f.id)).valueOrNull, stats: (await shop.stats(me, f.id)).valueOrNull));
  }
  return Result.ok(out);
}

/// Admin Dashboard → Shop → Select Family.
class ShopHubPage extends StatefulWidget {
  const ShopHubPage({super.key});

  @override
  State<ShopHubPage> createState() => _ShopHubPageState();
}

class _ShopHubPageState extends State<ShopHubPage> {
  bool _compare = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sl<FamilyContext>().select(context.me, null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ContentAsync<List<FamilyShopSummary>>(
      load: () => loadShopSummaries(me),
      builder: (context, list, _) {
        // A family manager has exactly one family: go straight to it.
        if (me.role != UserRole.admin && list.length == 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(ShopAdminRoutes.family(list.first.family.id));
          });
        }
        return ListView(
          children: [
            Text(context.t('shop.m.title'), style: AppText.h1),
            Text(context.t('shop.m.selectFamily'), style: AppText.bodyMuted),
            const SizedBox(height: 12),
            if (me.role == UserRole.admin)
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(context.t('content.cards')), icon: const Icon(Icons.grid_view_rounded)),
                  ButtonSegment(value: true, label: Text(context.t('shop.m.compare')), icon: const Icon(Icons.compare_arrows)),
                ],
                selected: {_compare},
                onSelectionChanged: (s) => setState(() => _compare = s.first),
              ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Panel(title: context.t('shop.m.title'), child: Text(context.t('content.noFamilies'), style: AppText.bodyMuted))
            else if (_compare)
              _Compare(list: list)
            else ...[
              if (me.role == UserRole.admin) _Totals(list: list),
              AutoGrid(minWidth: 320, children: [for (final s in list) _FamilyCard(s: s)]),
            ],
          ],
        );
      },
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.list});

  final List<FamilyShopSummary> list;

  @override
  Widget build(BuildContext context) {
    int sum(int Function(ShopStats) f) => list.fold(0, (a, s) => a + (s.stats == null ? 0 : f(s.stats!)));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AutoGrid(
        minWidth: 170,
        children: [
          StatCard(icon: Icons.storefront_outlined, label: context.t('shop.m.shops'), value: '${list.where((s) => s.config?.enabled ?? false).length}/${list.length}'),
          StatCard(icon: Icons.inventory_2_outlined, label: context.t('shop.m.products'), value: '${sum((s) => s.activeProducts)}'),
          StatCard(icon: Icons.local_offer_outlined, label: context.t('shop.m.activeOffers'), value: '${sum((s) => s.activeOffers)}'),
          StatCard(icon: Icons.receipt_long_outlined, label: context.t('shop.m.orders'), value: '${sum((s) => s.totalOrders)}'),
        ],
      ),
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.s});

  final FamilyShopSummary s;

  @override
  Widget build(BuildContext context) {
    final f = s.family;
    final cfg = s.config;
    final st = s.stats;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(ShopAdminRoutes.family(f.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [FamilyLogo(f.logo), const SizedBox(width: 10), Expanded(child: Text(f.name, style: AppText.h2, overflow: TextOverflow.ellipsis))]),
              const SizedBox(height: 10),
              if (cfg != null && cfg.enabled) CurrencyAmount(cfg.currency, 100, size: 22) else Pill(context.t('shop.m.closed'), color: AppColors.textMuted),
              const SizedBox(height: 10),
              if (st != null)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Pill('${context.t('shop.m.products')}: ${st.activeProducts}'),
                    Pill('${context.t('shop.m.activeOffers')}: ${st.activeOffers}', color: st.activeOffers > 0 ? AppColors.danger : null),
                    if (st.pendingOrders > 0) Pill('${context.t('shop.os.pending')}: ${st.pendingOrders}', color: AppColors.warning),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Compare extends StatelessWidget {
  const _Compare({required this.list});

  final List<FamilyShopSummary> list;

  @override
  Widget build(BuildContext context) => Panel(
    title: context.t('shop.m.compare'),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          DataColumn(label: Text(context.t('fam.s.overview'))),
          DataColumn(label: Text(context.t('shop.m.currency'))),
          DataColumn(label: Text(context.t('shop.m.products')), numeric: true),
          DataColumn(label: Text(context.t('shop.m.activeOffers')), numeric: true),
          DataColumn(label: Text(context.t('shop.m.orders')), numeric: true),
          DataColumn(label: Text(context.t('shop.m.participants')), numeric: true),
          DataColumn(label: Text(context.t('shop.m.distributed')), numeric: true),
          DataColumn(label: Text(context.t('shop.m.spent')), numeric: true),
        ],
        rows: [
          for (final s in list)
            DataRow(
              onSelectChanged: (_) => context.go(ShopAdminRoutes.family(s.family.id)),
              cells: [
                DataCell(Text(s.family.name)),
                DataCell(Text(s.config == null ? '—' : s.config!.currency.name(context.isArabic))),
                DataCell(Text('${s.stats?.activeProducts ?? '—'}')),
                DataCell(Text('${s.stats?.activeOffers ?? '—'}')),
                DataCell(Text('${s.stats?.totalOrders ?? '—'}')),
                DataCell(Text('${s.stats?.participants ?? '—'}')),
                DataCell(Text('${s.stats?.distributed ?? '—'}')),
                DataCell(Text('${s.stats?.spent ?? '—'}')),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Dashboard → Shop → `<family>` → `<section>`. The family comes from the route
/// but is re-validated against the families the signed-in user may manage; a
/// manipulated URL shows "unauthorized". Switching family keeps the section
/// and rebuilds every body from scratch (nothing of one family is cached into
/// another).
class ShopWorkspacePage extends StatelessWidget {
  const ShopWorkspacePage({required this.familyId, this.section, super.key});

  final String familyId;
  final String? section;

  static const _need = <String, List<String>>{
    'overview': [ShopPerm.view],
    'products': [ShopPerm.productsView],
    'categories': [ShopPerm.categoriesManage, ShopPerm.productsView],
    'offers': [ShopPerm.offersView],
    'banners': [ShopPerm.bannersView],
    'inventory': [ShopPerm.inventoryManage],
    'orders': [ShopPerm.ordersView],
    'currency': [ShopPerm.currencyView, ShopPerm.currencySettings],
    'distribution': [ShopPerm.currencyDistribute],
    'transactions': [ShopPerm.currencyTransactions],
    'analytics': [ShopPerm.analyticsView],
    'permissions': [ShopPerm.manage],
    'audit': [ShopPerm.manage, ShopPerm.currencyTransactions],
  };

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final access = sl<FamilyShopAccess>();
    if (!access.can(me, ShopPerm.view, familyId)) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final sections = [
      for (final s in shopSections)
        if (access.canAny(me, _need[s]!, familyId) && (s != 'permissions' || me.role == UserRole.admin)) s,
    ];
    if (sections.isEmpty) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final s = sections.contains(section) ? section! : sections.first;
    return ContentAsync<FamilyDetail>(
      key: ValueKey('shop$familyId'),
      load: () => sl<FamilyRepository>().detail(me, familyId),
      builder: (context, d, _) => _Frame(family: d.family, sections: sections, section: s),
    );
  }
}

class _Frame extends StatefulWidget {
  const _Frame({required this.family, required this.sections, required this.section});

  final Family family;
  final List<String> sections;
  final String section;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sl<FamilyContext>().select(context.me, widget.family.id);
    });
  }

  void _go(String fam, String section) => context.go(ShopAdminRoutes.section(fam, section));

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final f = widget.family;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _crumbs(context),
        const SizedBox(height: 8),
        // The selected family is ALWAYS visible here, next to the switcher.
        Row(
          children: [
            FamilyLogo(f.logo, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.name, style: AppText.h1, overflow: TextOverflow.ellipsis),
                  Text('${context.t('shop.m.managing')}: ${f.name}', style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (me.role == UserRole.admin) _switcher(context),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final s in widget.sections)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(label: Text(context.t('shop.s.$s')), selected: s == widget.section, onSelected: (_) => _go(f.id, s)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Keyed by family + section: no state of one family survives a switch.
        Expanded(child: _body(f.id)),
      ],
    );
  }

  Widget _body(String fam) {
    final k = ValueKey('$fam/${widget.section}');
    switch (widget.section) {
      case 'products':
        return ShopProductsAdminPage(key: k, familyId: fam);
      case 'categories':
        return ShopCategoriesAdminPage(key: k, familyId: fam);
      case 'offers':
        return ShopOffersAdminPage(key: k, familyId: fam);
      case 'banners':
        return ShopBannersAdminPage(key: k, familyId: fam);
      case 'inventory':
        return ShopInventoryAdminPage(key: k, familyId: fam);
      case 'orders':
        return ShopOrdersAdminPage(key: k, familyId: fam);
      case 'currency':
        return ShopCurrencyAdminPage(key: k, familyId: fam);
      case 'distribution':
        return ShopDistributionPage(key: k, familyId: fam);
      case 'transactions':
        return ShopTransactionsPage(key: k, familyId: fam);
      case 'analytics':
        return ShopAnalyticsPage(key: k, familyId: fam);
      case 'permissions':
        return ShopPermissionsPage(key: k, familyId: fam);
      case 'audit':
        return ShopAuditPage(key: k, familyId: fam);
      default:
        return ShopOverviewPage(key: k, familyId: fam, onGo: (s) => _go(fam, s));
    }
  }

  Widget _crumbs(BuildContext context) {
    final me = context.me;
    final f = widget.family;
    Widget link(String label, VoidCallback? on) => InkWell(onTap: on, child: Text(label, style: AppText.caption.copyWith(color: on == null ? null : AppColors.wine, fontWeight: FontWeight.w700)));
    const sep = DirectionalIcon(Icons.chevron_right, size: 14);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        link(context.t(me.role == UserRole.admin ? 'fam.crumbRoot' : 'dash.m.overview'), () => context.go(DashRoutes.home)),
        sep,
        link(context.t('shop.m.title'), () {
          sl<FamilyContext>().select(me, null);
          context.go(ShopAdminRoutes.hub);
        }),
        sep,
        link(f.name, () => _go(f.id, widget.sections.first)),
        sep,
        link(context.t('shop.s.${widget.section}'), null),
      ],
    );
  }

  Widget _switcher(BuildContext context) => FutureBuilder(
    future: sl<FamilyRepository>().families(context.me),
    builder: (context, snap) {
      final list = snap.data?.valueOrNull ?? const <Family>[];
      if (list.length < 2) return const SizedBox.shrink();
      return PopupMenuButton<String>(
        tooltip: context.t('fam.switch'),
        onSelected: (id) {
          if (id == '*') {
            sl<FamilyContext>().select(context.me, null);
            context.go(ShopAdminRoutes.hub);
          } else {
            // Same section, other family; that family's own shop loads.
            FamilyCurrencyChip.invalidate();
            _go(id, widget.section);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: '*', child: Row(children: [const Icon(Icons.apps_rounded, size: 18), const SizedBox(width: 8), Flexible(child: Text(context.t('fam.all')))])),
          const PopupMenuDivider(),
          for (final x in list) PopupMenuItem(value: x.id, child: Row(children: [if (x.id == widget.family.id) const Icon(Icons.check, size: 18) else const SizedBox(width: 18), const SizedBox(width: 8), Flexible(child: Text(x.name, maxLines: 1, overflow: TextOverflow.ellipsis))])),
        ],
        child: Chip(avatar: const Icon(Icons.swap_horiz, size: 18), label: Text(context.t('fam.switch'))),
      );
    },
  );
}
