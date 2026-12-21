import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_redemption.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_access.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lw_routes.dart';

/// Every page below is bound to ONE family (`familyId`) and is keyed by it by
/// the workspace, so nothing of one family survives a switch to another. The
/// repository re-checks every read and write against that family.

class _NumField extends StatefulWidget {
  const _NumField({required this.label, required this.value, required this.onChanged, this.enabled = true, this.hint});

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final bool enabled;
  final String? hint;

  @override
  State<_NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<_NumField> {
  late final _c = TextEditingController(text: '${widget.value}');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    child: TextField(
      controller: _c,
      enabled: widget.enabled,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: widget.label, helperText: widget.hint, border: const OutlineInputBorder()),
      onChanged: (v) => widget.onChanged(int.tryParse(v.trim()) ?? 0),
    ),
  );
}

/// Shared by the two settings pages: load the config, edit a copy, save.
abstract class _ConfigState<T extends StatefulWidget> extends State<T> {
  String get familyId;
  final repo = sl<WheelRepository>();
  final access = sl<FamilyWheelAccess>();
  FamilyWheelConfig? cfg;
  bool failed = false;
  bool saving = false;

  bool can(String action) => access.can(context.me, action, familyId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() async {
    final r = await repo.familyConfig(context.me, familyId);
    if (!mounted) return;
    setState(() {
      cfg = r.valueOrNull;
      failed = r.isErr;
    });
  }

  Future<void> save() async {
    setState(() => saving = true);
    final r = await repo.saveFamilyConfig(context.me, cfg!);
    if (!mounted) return;
    setState(() => saving = false);
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
    } else {
      await AppDialogs.success(context, title: context.t('lw.saved'), message: context.t('lw.savedMsg'));
    }
    await load();
  }

  Widget? gate(BuildContext context) {
    if (failed) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    if (cfg == null) return const Center(child: CircularProgressIndicator());
    return null;
  }
}

// ───────────────────────────── Spin limits ─────────────────────────────

class SpinLimitsPage extends StatefulWidget {
  const SpinLimitsPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<SpinLimitsPage> createState() => _SpinLimitsPageState();
}

class _SpinLimitsPageState extends _ConfigState<SpinLimitsPage> {
  @override
  String get familyId => widget.familyId;

  @override
  Widget build(BuildContext context) {
    final g = gate(context);
    if (g != null) return g;
    final c = cfg!;
    final limits = can(WheelPerm.manageLimits);
    final settings = can(WheelPerm.manageSettings);
    Widget mode(String key, ModeLimit l, ValueChanged<ModeLimit> on) => Panel(
      title: context.t('lw.mode.$key'),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(width: 220, child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('lw.modeOn')), value: l.enabled, onChanged: limits ? (v) => on(l.copyWith(enabled: v)) : null)),
          _NumField(label: context.t('lw.freePerDay'), value: l.freePerDay, enabled: limits, hint: context.t('lw.freePerDayHint'), onChanged: (v) => on(l.copyWith(freePerDay: v))),
        ],
      ),
    );
    return ListView(
      children: [
        Panel(
          title: context.t('lw.resetPolicy'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<ResetPolicy>(
                segments: [
                  ButtonSegment(value: ResetPolicy.calendarDay, label: Text(context.t('lw.reset.calendarDay')), icon: const Icon(Icons.calendar_today_outlined)),
                  ButtonSegment(value: ResetPolicy.rolling24h, label: Text(context.t('lw.reset.rolling24h')), icon: const Icon(Icons.schedule)),
                ],
                selected: {c.reset},
                onSelectionChanged: limits ? (s) => setState(() => cfg = c.copyWith(reset: s.first)) : null,
              ),
              const SizedBox(height: 8),
              Text(context.t('lw.reset.${c.reset.name}.hint'), style: AppText.caption),
            ],
          ),
        ),
        const SizedBox(height: 12),
        mode('regular', c.regular, (l) => setState(() => cfg = c.copyWith(regular: l))),
        const SizedBox(height: 12),
        mode('hot', c.hot, (l) => setState(() => cfg = c.copyWith(hot: l))),
        const SizedBox(height: 12),
        Panel(
          title: context.t('lw.general'),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(width: 260, child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('lw.familyOn')), value: c.enabled, onChanged: settings ? (v) => setState(() => cfg = c.copyWith(enabled: v)) : null)),
              _NumField(label: context.t('lw.lowStock'), value: c.lowStockThreshold, enabled: settings, hint: context.t('lw.lowStockHint'), onChanged: (v) => setState(() => cfg = c.copyWith(lowStockThreshold: v))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(context.t('lw.timezoneNote'), style: AppText.caption),
        const SizedBox(height: 12),
        if (limits || settings) Align(alignment: AlignmentDirectional.centerStart, child: PrimaryButton(label: context.t('common.save'), icon: Icons.save_outlined, onPressed: saving ? null : save)),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ───────────────────────────── Points spins ─────────────────────────────

class PointsSettingsPage extends StatefulWidget {
  const PointsSettingsPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<PointsSettingsPage> createState() => _PointsSettingsPageState();
}

class _PointsSettingsPageState extends _ConfigState<PointsSettingsPage> {
  @override
  String get familyId => widget.familyId;

  @override
  Widget build(BuildContext context) {
    final g = gate(context);
    if (g != null) return g;
    final p = cfg!.points;
    final manage = can(WheelPerm.managePoints);
    void set(PointsSpinRules n) => setState(() => cfg = cfg!.copyWith(points: n));
    return ListView(
      children: [
        Panel(
          title: context.t('lw.points.title'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('lw.points.enabled')), subtitle: Text(context.t('lw.points.hint')), value: p.enabled, onChanged: manage ? (v) => set(p.copyWith(enabled: v)) : null),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  _NumField(label: context.t('lw.points.cost'), value: p.pointsPerSpin, enabled: manage, onChanged: (v) => set(p.copyWith(pointsPerSpin: v))),
                  _NumField(label: context.t('lw.points.maxPerDay'), value: p.maxExtraPerDay, enabled: manage, hint: context.t('lw.points.maxPerDayHint'), onChanged: (v) => set(p.copyWith(maxExtraPerDay: v))),
                ],
              ),
              CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('lw.points.allowRegular')), value: p.allowRegular, onChanged: manage ? (v) => set(p.copyWith(allowRegular: v)) : null),
              CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('lw.points.allowHot')), value: p.allowHot, onChanged: manage ? (v) => set(p.copyWith(allowHot: v)) : null),
              Text(context.t('lw.points.campaignCostNote'), style: AppText.caption),
              const SizedBox(height: 8),
              if (manage) PrimaryButton(label: context.t('common.save'), icon: Icons.save_outlined, onPressed: saving ? null : save),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (can(WheelPerm.viewHistory)) _Transactions(familyId: familyId),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Transactions extends StatelessWidget {
  const _Transactions({required this.familyId});

  final String familyId;

  @override
  Widget build(BuildContext context) => ContentAsync<List<ExtraSpin>>(
    key: ValueKey('tx$familyId'),
    load: () => sl<WheelRepository>().pointsTransactions(context.me, familyId),
    builder: (context, list, _) => Panel(
      title: '${context.t('lw.points.transactions')} (${list.length})',
      child: list.isEmpty
          ? Text(context.t('lw.points.noTransactions'), style: AppText.bodyMuted)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(context.t('lw.col.date'))),
                  DataColumn(label: Text(context.t('lw.col.user'))),
                  DataColumn(label: Text(context.t('lw.col.mode'))),
                  DataColumn(label: Text(context.t('lw.col.target'))),
                  DataColumn(label: Text(context.t('lw.points.deducted')), numeric: true),
                  DataColumn(label: Text(context.t('lw.points.granted')), numeric: true),
                  DataColumn(label: Text(context.t('lw.col.status'))),
                ],
                rows: [
                  for (final e in list.take(100))
                    DataRow(cells: [
                      DataCell(Text(cairo(e.at))),
                      DataCell(Text(e.userId)),
                      DataCell(Text(context.t('lw.mode.${e.mode.name}'))),
                      DataCell(Text(e.campaignId ?? e.wheelId)),
                      DataCell(Text('${e.points}')),
                      DataCell(Text('${e.spins}')),
                      DataCell(Text(context.t('lw.extra.${e.status.name}'))),
                    ]),
                ],
              ),
            ),
    ),
  );
}

// ───────────────────────────── Prizes & inventory ─────────────────────────────

class PrizeInventoryPage extends StatefulWidget {
  const PrizeInventoryPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<PrizeInventoryPage> createState() => _PrizeInventoryPageState();
}

class _PrizeInventoryPageState extends State<PrizeInventoryPage> {
  final _repo = sl<WheelRepository>();
  final _access = sl<FamilyWheelAccess>();
  List<LuckyWheel>? _wheels;
  FamilyWheelConfig? _cfg;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = context.me;
    final w = await _repo.familyWheels(me, widget.familyId);
    final c = await _repo.familyConfig(me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _wheels = w.valueOrNull;
      _cfg = c.valueOrNull;
      _failed = w.isErr;
    });
  }

  Future<void> _save(LuckyWheel w) async {
    final r = await _repo.saveWheel(context.me, w);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) await AppDialogs.failure(context, f);
    await _load();
  }

  Future<void> _editStock(LuckyWheel w, WheelPrize p) async {
    final ctl = TextEditingController(text: p.quantity?.toString() ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.isArabic ? p.nameAr : p.nameEn),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: ctl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('lw.stock'), helperText: context.t('lw.stockHint'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, ''), child: Text(context.t('lw.unlimited'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: Text(context.t('common.save'))),
        ],
      ),
    );
    ctl.dispose();
    if (res == null || !mounted) return;
    final q = int.tryParse(res);
    if (res.isNotEmpty && (q == null || q < 0)) return AppDialogs.failure(context, const ValidationFailure('lw.v.stock'));
    await _save(w.copyWith(prizes: [for (final x in w.prizes) x.id == p.id ? (res.isEmpty ? x.copyWith(clearQuantity: true) : x.copyWith(quantity: q)) : x]));
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final wheels = _wheels;
    if (wheels == null) return const Center(child: CircularProgressIndicator());
    final low = _cfg?.lowStockThreshold ?? 0;
    final canStock = _access.can(context.me, WheelPerm.manageInventory, widget.familyId);
    if (wheels.isEmpty) return Center(child: Text(context.t('lw.noWheels'), style: AppText.bodyMuted));
    return ListView(
      children: [
        for (final w in wheels)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              title: context.isArabic ? w.nameAr : w.nameEn,
              action: TextButton.icon(onPressed: () => context.go(LwRoutes.editor(w.id)), icon: const Icon(Icons.edit_outlined, size: 18), label: Text(context.t('lw.editPrizes'))),
              child: Column(
                children: [
                  for (final p in w.prizes)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.isArabic ? p.nameAr : p.nameEn),
                      subtitle: Text('${context.t('lw.reward.${p.category}')} · ${context.t('lw.weight')}: ${p.weight}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!p.enabled) Pill(context.t('lw.disabled'), color: AppColors.textMuted),
                          if (p.isTryAgain)
                            Pill(context.t('lw.noPrize'))
                          else if (p.quantity == null)
                            Pill(context.t('lw.unlimited'))
                          else if (p.quantity! == 0)
                            Pill(context.t('lw.soldOut'), color: AppColors.danger)
                          else if (p.quantity! <= low)
                            Pill('${context.t('lw.lowStockPill')}: ${p.quantity}', color: AppColors.gold)
                          else
                            Pill('${p.quantity}'),
                          if (canStock && !p.isTryAgain) IconButton(tooltip: context.t('lw.stock'), icon: const Icon(Icons.inventory_2_outlined, size: 20), onPressed: () => _editStock(w, p)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────────── Participation history ─────────────────────────────

class ParticipationHistoryPage extends StatefulWidget {
  const ParticipationHistoryPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<ParticipationHistoryPage> createState() => _ParticipationHistoryPageState();
}

class _ParticipationHistoryPageState extends State<ParticipationHistoryPage> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) => ContentAsync<List<WheelSpin>>(
    key: ValueKey('hist${widget.familyId}'),
    load: () => sl<WheelRepository>().history(context.me, SpinFilter(familyId: widget.familyId)),
    builder: (context, all, _) {
      final list = [
        for (final s in all)
          if (_filter == 'all' || (_filter == 'free' && !s.isPaid) || (_filter == 'points' && s.isPaid) || (_filter == 'hot' && s.campaignId != null) || (_filter == 'regular' && s.campaignId == null)) s,
      ];
      return ListView(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in const ['all', 'regular', 'hot', 'free', 'points'])
                  Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: Text(context.t('lw.hf.$f')), selected: _filter == f, onSelected: (_) => setState(() => _filter = f))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            title: '${context.t('lw.history')} (${list.length})',
            child: list.isEmpty
                ? Text(context.t('lw.noHistory'), style: AppText.bodyMuted)
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: [
                        DataColumn(label: Text(context.t('lw.col.date'))),
                        DataColumn(label: Text(context.t('lw.col.user'))),
                        DataColumn(label: Text(context.t('lw.col.mode'))),
                        DataColumn(label: Text(context.t('lw.col.target'))),
                        DataColumn(label: Text(context.t('lw.col.prize'))),
                        DataColumn(label: Text(context.t('lw.col.type'))),
                      ],
                      rows: [
                        for (final s in list.take(150))
                          DataRow(cells: [
                            DataCell(Text(cairo(s.at))),
                            DataCell(Text(s.userId)),
                            DataCell(Text(context.t(s.campaignId == null ? 'lw.mode.regular' : 'lw.mode.hot'))),
                            DataCell(Text(s.campaignId ?? s.wheelId)),
                            DataCell(Text(context.isArabic ? s.prizeNameAr : s.prizeNameEn)),
                            DataCell(Text(context.t(s.isPaid ? 'lw.spin.points' : 'lw.spin.free'))),
                          ]),
                      ],
                    ),
                  ),
          ),
        ],
      );
    },
  );
}

// ───────────────────────────── Redemptions ─────────────────────────────

class RedemptionsPage extends StatefulWidget {
  const RedemptionsPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<RedemptionsPage> createState() => _RedemptionsPageState();
}

class _RedemptionsPageState extends State<RedemptionsPage> {
  final _repo = sl<WheelRepository>();
  final _access = sl<FamilyWheelAccess>();
  List<PrizeRedemption>? _list;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await _repo.redemptions(context.me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _list = r.valueOrNull;
      _failed = r.isErr;
    });
  }

  Future<void> _move(PrizeRedemption r, RedemptionStatus to) async {
    final res = await _repo.setRedemption(context.me, r.id, to);
    if (!mounted) return;
    final f = res.failureOrNull;
    if (f != null) await AppDialogs.failure(context, f);
    await _load();
  }

  Color _color(RedemptionStatus s) => switch (s) {
    RedemptionStatus.redeemed => AppColors.success,
    RedemptionStatus.approved => Colors.teal,
    RedemptionStatus.pending => AppColors.gold,
    RedemptionStatus.rejected => AppColors.danger,
    RedemptionStatus.expired => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    if (_failed) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final list = _list;
    if (list == null) return const Center(child: CircularProgressIndicator());
    if (list.isEmpty) return Center(child: Text(context.t('lw.noRedemptions'), style: AppText.bodyMuted));
    final can = _access.can(context.me, WheelPerm.manageRedemptions, widget.familyId);
    final now = DateTime.now().toUtc();
    return ListView(
      children: [
        for (final r in list)
          Card(
            child: ListTile(
              title: Text(context.isArabic ? r.prizeNameAr : r.prizeNameEn),
              subtitle: Text('${r.userId} · ${cairo(r.createdAt)}${r.campaignId == null ? '' : ' · ${r.campaignId}'}'),
              trailing: Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Pill(context.t('lw.red.${r.statusAt(now).name}'), color: _color(r.statusAt(now))),
                  if (can)
                    for (final to in RedemptionStatus.values)
                      if (RedemptionFlow.canMove(r.statusAt(now), to) && to != RedemptionStatus.expired)
                        TextButton(onPressed: () => _move(r, to), child: Text(context.t('lw.red.to.${to.name}'))),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────────── Analytics ─────────────────────────────

class FamilyStatsPage extends StatelessWidget {
  const FamilyStatsPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) => ContentAsync<(FamilyWheelStats, Map<String, String>)>(
    key: ValueKey('stats$familyId'),
    load: () async {
      final repo = sl<WheelRepository>();
      final me = context.me;
      final isArabic = context.isArabic;
      final s = await repo.familyStats(me, familyId);
      if (s.isErr) return Result<(FamilyWheelStats, Map<String, String>)>.err(s.failureOrNull!);
      final w = (await repo.familyWheels(me, familyId)).valueOrNull ?? const <LuckyWheel>[];
      final names = <String, String>{
        for (final x in w)
          for (final p in x.prizes) p.id: isArabic ? p.nameAr : p.nameEn,
      };
      return Result.ok((s.valueOrNull!, names));
    },
    builder: (context, data, _) {
      final st = data.$1;
      final names = data.$2;
      final prizes = st.byPrize.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      return ListView(
        children: [
          AutoGrid(minWidth: 180, children: [
            StatCard(icon: Icons.casino_outlined, label: context.t('lw.st.total'), value: '${st.totalSpins}'),
            StatCard(icon: Icons.groups_outlined, label: context.t('lw.st.unique'), value: '${st.uniqueParticipants}'),
            StatCard(icon: Icons.card_giftcard, label: context.t('lw.st.free'), value: '${st.freeSpins}'),
            StatCard(icon: Icons.toll_outlined, label: context.t('lw.st.paid'), value: '${st.pointsSpins}'),
            StatCard(icon: Icons.savings_outlined, label: context.t('lw.st.spent'), value: '${st.pointsSpent}'),
          ]),
          const SizedBox(height: 12),
          Panel(
            title: context.t('lw.st.prizes'),
            child: prizes.isEmpty
                ? Text(context.t('lw.noHistory'), style: AppText.bodyMuted)
                : BarList(entries: [for (final e in prizes) MapEntry(names[e.key] ?? e.key, e.value)]),
          ),
          const SizedBox(height: 12),
          Panel(
            title: context.t('lw.st.campaigns'),
            child: st.byCampaign.isEmpty ? Text(context.t('lw.noHistory'), style: AppText.bodyMuted) : BarList(entries: [for (final e in st.byCampaign.entries) MapEntry(e.key, e.value)]),
          ),
          const SizedBox(height: 12),
          Panel(
            title: context.t('lw.st.redemptions'),
            child: Wrap(spacing: 8, runSpacing: 6, children: [for (final s in RedemptionStatus.values) Pill('${context.t('lw.red.${s.name}')}: ${st.redemptions[s] ?? 0}')]),
          ),
          const SizedBox(height: 12),
          Panel(
            title: context.t('lw.st.inventory'),
            child: st.inventory.isEmpty
                ? Text(context.t('lw.st.noInventory'), style: AppText.bodyMuted)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in st.inventory.entries)
                        Row(children: [
                          Expanded(child: Text(names[e.key.split('/').last] ?? e.key)),
                          if (st.lowStock.containsKey(e.key)) Pill(context.t('lw.lowStockPill'), color: AppColors.gold),
                          const SizedBox(width: 8),
                          Text('${e.value}'),
                        ]),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
        ],
      );
    },
  );
}

// ───────────────────────────── Audit ─────────────────────────────

class WheelAuditPage extends StatelessWidget {
  const WheelAuditPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) => ContentAsync<List<WheelAuditEntry>>(
    key: ValueKey('audit$familyId'),
    load: () => sl<WheelRepository>().audit(context.me, familyId),
    builder: (context, list, _) => list.isEmpty
        ? Center(child: Text(context.t('lw.noAudit'), style: AppText.bodyMuted))
        : WindowedListView<WheelAuditEntry>(
            pageSize: 40,
            items: list,
            itemBuilder: (context, e, _) =>
                ListTile(dense: true, leading: const Icon(Icons.history, size: 18), title: Text('${e.action}  ${e.target}'), subtitle: Text('${e.actorId} · ${cairo(e.at)}${e.detail.isEmpty ? '' : ' · ${e.detail}'}')),
          ),
  );
}
