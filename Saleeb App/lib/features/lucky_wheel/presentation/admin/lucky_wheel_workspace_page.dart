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
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaigns_management_page.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_access.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lw_family_sections.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lw_routes.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/wheel_admin_pages.dart';

/// What one family card shows. Every figure comes through a repository that
/// re-checks the signed-in user's rights for THAT family; a missing right
/// leaves the field `null` instead of failing the whole card.
class FamilyWheelSummary {
  const FamilyWheelSummary({required this.family, this.liveWheels, this.activeCampaigns, this.scheduledCampaigns, this.stats, this.config});

  final Family family;
  final int? liveWheels;
  final int? activeCampaigns;
  final int? scheduledCampaigns;
  final FamilyWheelStats? stats;
  final FamilyWheelConfig? config;
}

Future<Result<List<FamilyWheelSummary>>> loadWheelSummaries(AppUser me) async {
  final fams = await sl<FamilyRepository>().families(me);
  final list = fams.valueOrNull;
  if (list == null) return Result.err(fams.failureOrNull!);
  final access = sl<FamilyWheelAccess>();
  final wheels = sl<WheelRepository>();
  final hot = sl<HotCampaignRepository>();
  final out = <FamilyWheelSummary>[];
  for (final f in list) {
    if (!access.can(me, WheelPerm.view, f.id)) continue;
    final w = (await wheels.familyWheels(me, f.id)).valueOrNull;
    final c = (await hot.list(me, familyId: f.id)).valueOrNull;
    out.add(
      FamilyWheelSummary(
        family: f,
        liveWheels: w?.where((e) => e.isLive).length,
        activeCampaigns: c?.where((v) => v.phase == HotPhase.active).length,
        scheduledCampaigns: c?.where((v) => v.phase == HotPhase.scheduled).length,
        stats: (await wheels.familyStats(me, f.id)).valueOrNull,
        config: (await wheels.familyConfig(me, f.id)).valueOrNull,
      ),
    );
  }
  return Result.ok(out);
}

/// Admin Dashboard → Lucky Wheel → Select Family.
class LuckyWheelHubPage extends StatefulWidget {
  const LuckyWheelHubPage({super.key});

  @override
  State<LuckyWheelHubPage> createState() => _LuckyWheelHubPageState();
}

class _LuckyWheelHubPageState extends State<LuckyWheelHubPage> {
  bool _overview = false;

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
    return ContentAsync<List<FamilyWheelSummary>>(
      load: () => loadWheelSummaries(me),
      builder: (context, list, _) {
        // A family manager has exactly one family: go straight to it.
        if (me.role != UserRole.admin && list.length == 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(LwRoutes.family(list.first.family.id));
          });
        }
        return ListView(
          children: [
            Text(context.t('lw.title'), style: AppText.h1),
            Text(context.t('lw.selectFamily'), style: AppText.bodyMuted),
            const SizedBox(height: 12),
            if (me.role == UserRole.admin)
              SegmentedButton<bool>(
                segments: [ButtonSegment(value: false, label: Text(context.t('content.cards')), icon: const Icon(Icons.grid_view_rounded)), ButtonSegment(value: true, label: Text(context.t('fam.all')), icon: const Icon(Icons.table_rows_outlined))],
                selected: {_overview},
                onSelectionChanged: (s) => setState(() => _overview = s.first),
              ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Panel(title: context.t('lw.title'), child: Text(context.t('content.noFamilies'), style: AppText.bodyMuted))
            else if (_overview)
              _Overview(list: list)
            else
              AutoGrid(minWidth: 320, children: [for (final s in list) _FamilyCard(s: s)]),
          ],
        );
      },
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.s});

  final FamilyWheelSummary s;

  @override
  Widget build(BuildContext context) {
    final f = s.family;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(LwRoutes.family(f.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [FamilyLogo(f.logo), const SizedBox(width: 10), Expanded(child: Text(f.name, style: AppText.h2, overflow: TextOverflow.ellipsis))]),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (s.liveWheels != null) Pill('${context.t('lw.liveWheels')}: ${s.liveWheels}'),
                  if (s.activeCampaigns != null) Pill('${context.t('lw.activeCampaigns')}: ${s.activeCampaigns}', color: (s.activeCampaigns ?? 0) > 0 ? AppColors.danger : null),
                  if (s.scheduledCampaigns != null && s.scheduledCampaigns! > 0) Pill('${context.t('lw.scheduledCampaigns')}: ${s.scheduledCampaigns}', color: AppColors.slate),
                  if (s.stats != null) Pill('${context.t('lw.st.total')}: ${s.stats!.totalSpins}'),
                  if (s.config != null && !s.config!.enabled) Pill(context.t('lw.disabled'), color: AppColors.textMuted),
                ],
              ),
              if (s.config != null) ...[
                const SizedBox(height: 8),
                Text('${context.t('lw.reset.${s.config!.reset.name}')} · ${context.t('lw.freePerDay')}: ${s.config!.regular.freePerDay}${s.config!.points.enabled ? ' · ${context.t('lw.points.cost')}: ${s.config!.points.pointsPerSpin}' : ''}', style: AppText.caption),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.list});

  final List<FamilyWheelSummary> list;

  @override
  Widget build(BuildContext context) => Panel(
    title: context.t('fam.all'),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          DataColumn(label: Text(context.t('fam.s.overview'))),
          DataColumn(label: Text(context.t('lw.liveWheels')), numeric: true),
          DataColumn(label: Text(context.t('lw.activeCampaigns')), numeric: true),
          DataColumn(label: Text(context.t('lw.st.total')), numeric: true),
          DataColumn(label: Text(context.t('lw.st.free')), numeric: true),
          DataColumn(label: Text(context.t('lw.st.paid')), numeric: true),
          DataColumn(label: Text(context.t('lw.st.spent')), numeric: true),
        ],
        rows: [
          for (final s in list)
            DataRow(
              onSelectChanged: (_) => context.go(LwRoutes.family(s.family.id)),
              cells: [
                DataCell(Text(s.family.name)),
                DataCell(Text('${s.liveWheels ?? '—'}')),
                DataCell(Text('${s.activeCampaigns ?? '—'}')),
                DataCell(Text('${s.stats?.totalSpins ?? '—'}')),
                DataCell(Text('${s.stats?.freeSpins ?? '—'}')),
                DataCell(Text('${s.stats?.pointsSpins ?? '—'}')),
                DataCell(Text('${s.stats?.pointsSpent ?? '—'}')),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Dashboard → Lucky Wheel → `<family>` → `<section>`.
///
/// The family comes from the route but is re-validated against the families
/// the signed-in user may manage; a manipulated URL shows "unauthorized".
/// Switching family keeps the section and rebuilds every body from scratch.
class LuckyWheelWorkspacePage extends StatelessWidget {
  const LuckyWheelWorkspacePage({required this.familyId, this.section, super.key});

  final String familyId;
  final String? section;

  static const _need = <String, List<String>>{
    'wheel': [WheelPerm.view],
    'prizes': [WheelPerm.view],
    'campaigns': [WheelPerm.view],
    'limits': [WheelPerm.view],
    'points': [WheelPerm.view],
    'history': [WheelPerm.viewHistory],
    'redemptions': [WheelPerm.manageRedemptions, WheelPerm.viewHistory],
    'analytics': [WheelPerm.viewAnalytics],
    'audit': [WheelPerm.viewHistory],
  };

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final access = sl<FamilyWheelAccess>();
    if (!access.can(me, WheelPerm.view, familyId)) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final sections = [for (final s in lwSections) if (access.canAny(me, _need[s]!, familyId)) s];
    final s = sections.contains(section) ? section! : sections.first;
    return ContentAsync<FamilyDetail>(
      key: ValueKey('lw$familyId'),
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

  void _go(String fam, String section) => context.go(LwRoutes.section(fam, section));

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
                  Text('${context.t('lw.managing')}: ${f.name}', style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w700)),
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
                  child: ChoiceChip(label: Text(context.t('lw.s.$s')), selected: s == widget.section, onSelected: (_) => _go(f.id, s)),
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
      case 'prizes':
        return PrizeInventoryPage(key: k, familyId: fam);
      case 'campaigns':
        return HotCampaignsManagementPage(key: k, familyId: fam, embedded: true);
      case 'limits':
        return SpinLimitsPage(key: k, familyId: fam);
      case 'points':
        return PointsSettingsPage(key: k, familyId: fam);
      case 'history':
        return ParticipationHistoryPage(key: k, familyId: fam);
      case 'redemptions':
        return RedemptionsPage(key: k, familyId: fam);
      case 'analytics':
        return FamilyStatsPage(key: k, familyId: fam);
      case 'audit':
        return WheelAuditPage(key: k, familyId: fam);
      default:
        return WheelAdminListPage(key: k, familyId: fam);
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
        link(context.t('lw.title'), () {
          sl<FamilyContext>().select(me, null);
          context.go(LwRoutes.hub);
        }),
        sep,
        link(f.name, () => _go(f.id, widget.sections.first)),
        sep,
        link(context.t('lw.s.${widget.section}'), null),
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
            context.go(LwRoutes.hub);
          } else {
            // Same section, other family; the other family's own config loads.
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
