import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_access.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lw_routes.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_icons.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_view.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _categories = ['points', 'stafro', 'reward', 'voucher', 'coupon', 'badge', 'achievement', 'gift', 'custom', 'none'];
const _templates = ['classic', 'elegant', 'festive', 'minimal', 'seasonal'];

String _name(BuildContext c, LuckyWheel w) => c.isArabic ? w.nameAr : w.nameEn;

// ───────────────────────────── List ─────────────────────────────

class WheelAdminListPage extends StatefulWidget {
  const WheelAdminListPage({required this.familyId, super.key});

  /// The family whose wheels are listed; wheels of other families never appear.
  final String familyId;

  @override
  State<WheelAdminListPage> createState() => _WheelAdminListPageState();
}

class _WheelAdminListPageState extends State<WheelAdminListPage> {
  final _repo = sl<WheelRepository>();
  List<LuckyWheel>? _wheels;
  WheelSettings _settings = const WheelSettings();
  bool _showArchived = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = context.me;
    final w = await _repo.familyWheels(me, widget.familyId);
    final s = await _repo.settings();
    if (!mounted) return;
    setState(() {
      _wheels = w.valueOrNull;
      _error = w.failureOrNull;
      _settings = s.valueOrNull ?? _settings;
    });
  }

  Future<void> _do(Future<Result<void>> r) async {
    final res = await r;
    if (!mounted) return;
    final f = res.failureOrNull;
    if (f != null) showFailure(context, f);
    await _load();
  }

  Future<void> _create() async {
    final id = newWheelId();
    final w = LuckyWheel(
      id: id,
      familyId: widget.familyId,
      nameAr: context.t('wheel.a.newName'),
      nameEn: context.t('wheel.a.newName'),
      prizes: const [
        WheelPrize(id: 'p1', nameAr: '10 نقاط', nameEn: '10 points', category: 'points', value: 10, weight: 40, icon: 'stars'),
        WheelPrize(id: 'p2', nameAr: '25 نقطة', nameEn: '25 points', category: 'points', value: 25, weight: 20, icon: 'stars'),
        WheelPrize(id: 'p3', nameAr: 'حاول مرة أخرى', nameEn: 'Try again', category: 'none', weight: 40, icon: 'refresh'),
      ],
    );
    final res = await _repo.saveWheel(context.me, w);
    if (!mounted) return;
    final f = res.failureOrNull;
    if (f != null) return showFailure(context, f);
    context.go(LwRoutes.editor(id));
  }

  Future<void> _duplicate(LuckyWheel w) async {
    final copy = LuckyWheel(
      id: newWheelId(),
      familyId: widget.familyId,
      nameAr: '${w.nameAr} ${trFor(AppLocales.ar, 'common.copySuffix')}',
      nameEn: '${w.nameEn} ${trFor(AppLocales.en, 'common.copySuffix')}',
      descriptionAr: w.descriptionAr,
      descriptionEn: w.descriptionEn,
      rules: w.rules,
      style: w.style,
      seasonSkins: w.seasonSkins,
      prizes: w.prizes,
    );
    await _do(_repo.saveWheel(context.me, copy));
  }

  Future<void> _confirmDelete(LuckyWheel w) async {
    final ok = await AppDialogs.confirm(context, destructive: true, title: context.t('wheel.a.deleteTitle'), message: context.t('wheel.a.deleteBody', {'name': _name(context, w)}), confirmLabel: context.t('common.delete'));
    if (ok == true && mounted) await _do(_repo.deleteWheel(context.me, w.id));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final seasons = context.watch<SeasonCubit>().state;
    final list = [for (final w in _wheels ?? const <LuckyWheel>[]) if (w.archived == _showArchived) w];
    return ListView(
      children: [
        if (sl<FamilyWheelAccess>().can(me, WheelPerm.manageSettings, widget.familyId))
          Align(alignment: AlignmentDirectional.centerEnd, child: PrimaryButton(icon: Icons.add, label: context.t('wheel.a.new'), onPressed: _create)),
        const SizedBox(height: 16),
        if (me.role == UserRole.admin) Panel(
          title: context.t('wheel.a.global'),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('wheel.a.masterSwitch')),
                subtitle: Text(context.t('wheel.a.masterSwitchHint')),
                value: _settings.enabled,
                onChanged: (v) async {
                  final next = _settings.copyWith(enabled: v);
                  setState(() => _settings = next);
                  await _do(_repo.saveSettings(me, next));
                },
              ),
              Row(
                children: [
                  Expanded(child: Text(context.t('wheel.a.skinOverride'))),
                  DropdownButton<String?>(
                    value: _settings.skinOverrideSeasonId,
                    items: [
                      DropdownMenuItem<String?>(value: null, child: Text(context.t('wheel.a.skinAuto'))),
                      for (final s in seasons.catalog.seasons) DropdownMenuItem<String?>(value: s.id, child: Text(context.isArabic ? s.nameAr : s.nameEn)),
                    ],
                    onChanged: (v) async {
                      final next = v == null ? _settings.copyWith(clearOverride: true) : _settings.copyWith(skinOverrideSeasonId: v);
                      setState(() => _settings = next);
                      await _do(_repo.saveSettings(me, next));
                    },
                  ),
                ],
              ),
              Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('wheel.a.skinHint'), style: AppText.caption)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: [ButtonSegment(value: false, label: Text(context.t('wheel.a.active'))), ButtonSegment(value: true, label: Text(context.t('wheel.a.archived')))],
          selected: {_showArchived},
          onSelectionChanged: (v) => setState(() => _showArchived = v.first),
        ),
        const SizedBox(height: 12),
        if (_wheels == null && _error == null) const SkeletonScreen(count: 3, itemHeight: 72),
        if (_error != null)
          Panel(
            title: context.t('state.errorMsg'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText('$_error', style: AppText.caption),
              const SizedBox(height: 8),
              PrimaryButton(label: context.t('common.retry'), onPressed: () {
                setState(() {
                  _error = null;
                  _wheels = null;
                });
                _load();
              }),
            ]),
          ),
        if (_wheels != null && list.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('dash.noData'), style: AppText.bodyMuted))),
        for (final w in list) _WheelCard(
          wheel: w,
          onEdit: () => context.go(LwRoutes.editor(w.id)),
          onPrizes: (prizes) => _do(_repo.saveWheel(me, w.copyWith(prizes: prizes))),
          onDuplicate: () => _duplicate(w),
          onToggle: () => _do(_repo.saveWheel(me, w.copyWith(published: !w.published))),
          onArchive: () => _do(_repo.archiveWheel(me, w.id, archived: !w.archived)),
          onDelete: () => _confirmDelete(w),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _WheelCard extends StatelessWidget {
  const _WheelCard({required this.wheel, required this.onPrizes, required this.onEdit, required this.onDuplicate, required this.onToggle, required this.onArchive, required this.onDelete});

  final LuckyWheel wheel;
  final void Function(List<WheelPrize>) onPrizes;
  final VoidCallback onEdit, onDuplicate, onToggle, onArchive, onDelete;

  @override
  Widget build(BuildContext context) {
    final report = WheelEngine.validate(wheel);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        title: _name(context, wheel),
        action: Wrap(spacing: 6, children: [
          if (wheel.isLive) Pill(context.t('wheel.a.live'), color: AppColors.success) else if (wheel.published) Pill(context.t('wheel.a.scheduled'), color: AppColors.gold) else Pill(context.t('wheel.a.draft'), color: AppColors.textMuted),
          if (report.errors.isNotEmpty) Pill(context.t('wheel.a.invalid'), color: AppColors.danger),
        ]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${context.t('wheel.a.prizesCount', {'n': wheel.prizes.length})} · ${wheel.start == null ? '—' : context.l10n.dayMonth(wheel.start!)} ${context.l10n.inlineArrow} ${wheel.end == null ? '∞' : context.l10n.dayMonth(wheel.end!)}', style: AppText.caption),
            const SizedBox(height: 8),
            _PrizeManager(wheel: wheel, report: report, onChanged: onPrizes),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              PrimaryButton(icon: Icons.edit_outlined, label: context.t('common.edit'), onPressed: onEdit),
              SecondaryButton(icon: wheel.published ? Icons.unpublished_outlined : Icons.publish, label: context.t(wheel.published ? 'wheel.a.unpublish' : 'wheel.a.publish'), onPressed: onToggle),
              SecondaryButton(icon: Icons.copy_outlined, label: context.t('wheel.a.duplicate'), onPressed: onDuplicate),
              SecondaryButton(icon: wheel.archived ? Icons.unarchive_outlined : Icons.archive_outlined, label: context.t(wheel.archived ? 'wheel.a.restore' : 'wheel.a.archive'), onPressed: onArchive),
              SecondaryButton(icon: Icons.delete_outline, label: context.t('common.delete'), onPressed: onDelete),
            ]),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Editor ─────────────────────────────

class WheelEditorPage extends StatefulWidget {
  const WheelEditorPage({required this.wheelId, super.key});

  final String wheelId;

  @override
  State<WheelEditorPage> createState() => _WheelEditorPageState();
}

class _WheelEditorPageState extends State<WheelEditorPage> with SingleTickerProviderStateMixin {
  final _repo = sl<WheelRepository>();
  late final TabController _tabs = TabController(length: 5, vsync: this);
  LuckyWheel? _w;
  bool _dirty = false;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _repo.allWheels(context.me);
    if (!mounted) return;
    final found = r.valueOrNull?.where((e) => e.id == widget.wheelId).firstOrNull;
    // The editor always works on ONE family: keep the app-wide selection in step.
    if (found != null && found.familyId.isNotEmpty) sl<FamilyContext>().select(context.me, found.familyId);
    setState(() {
      _w = found;
      _missing = found == null;
    });
  }

  void _edit(LuckyWheel w) => setState(() {
    _w = w;
    _dirty = true;
  });

  Future<void> _save({bool? publish}) async {
    var w = _w!;
    if (publish != null) w = w.copyWith(published: publish);
    final r = await _repo.saveWheel(context.me, w);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) return showFailure(context, f);
    setState(() {
      _w = w;
      _dirty = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('wheel.a.saved'))));
  }

  @override
  Widget build(BuildContext context) {
    if (_missing) return Center(child: Text(context.t('state.notFound')));
    final w = _w;
    if (w == null) return const SkeletonScreen();
    final report = WheelEngine.validate(w);
    return Column(
      children: [
        Row(
          children: [
            IconButton(onPressed: () => context.go(LwRoutes.section(w.familyId, 'wheel')), icon: const DirectionalIcon(Icons.arrow_back)),
            Expanded(child: Text(_name(context, w), style: AppText.h2, maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (_dirty) Pill(context.t('wheel.a.unsaved'), color: AppColors.gold),
            const SizedBox(width: 8),
            SecondaryButton(label: context.t('common.save'), onPressed: _dirty ? () => _save() : null),
            const SizedBox(width: 8),
            PrimaryButton(label: context.t(w.published ? 'wheel.a.unpublish' : 'wheel.a.publish'), onPressed: (!w.published && report.errors.isNotEmpty) ? null : () => _save(publish: !w.published)),
          ],
        ),
        TabBar(
          controller: _tabs,
          isScrollable: true,
          labelColor: AppColors.wine,
          tabs: [for (final k in const ['general', 'prizes', 'rules', 'look', 'preview']) Tab(text: context.t('wheel.a.tab.$k'))],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _GeneralTab(wheel: w, onChanged: _edit),
              _PrizesTab(wheel: w, report: report, onChanged: _edit),
              _RulesTab(wheel: w, onChanged: _edit),
              _LookTab(wheel: w, onChanged: _edit),
              _PreviewTab(wheel: w),
            ],
          ),
        ),
      ],
    );
  }
}

class _Txt extends StatefulWidget {
  const _Txt({required this.label, required this.value, required this.onChanged, this.number = false, this.lines = 1, this.width});

  final String label;
  final String value;
  final void Function(String) onChanged;
  final bool number;
  final int lines;
  final double? width;

  @override
  State<_Txt> createState() => _TxtState();
}

class _TxtState extends State<_Txt> {
  late final _c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_Txt old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && _c.text != widget.value) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: TextField(
      controller: _c,
      maxLines: widget.lines,
      keyboardType: widget.number ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: widget.label, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
      onChanged: widget.onChanged,
    ),
  );
}

class _GeneralTab extends StatelessWidget {
  const _GeneralTab({required this.wheel, required this.onChanged});

  final LuckyWheel wheel;
  final void Function(LuckyWheel) onChanged;

  Future<void> _pick(BuildContext context, bool start) async {
    final init = (start ? wheel.start : wheel.end) ?? DateTime.now();
    final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d == null) return;
    onChanged(start ? wheel.copyWith(start: d) : wheel.copyWith(end: DateTime(d.year, d.month, d.day, 23, 59)));
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(vertical: 16),
    children: [
      Wrap(spacing: 12, runSpacing: 12, children: [
        _Txt(width: 320, label: context.t('wheel.a.nameAr'), value: wheel.nameAr, onChanged: (v) => onChanged(wheel.copyWith(nameAr: v))),
        _Txt(width: 320, label: context.t('wheel.a.nameEn'), value: wheel.nameEn, onChanged: (v) => onChanged(wheel.copyWith(nameEn: v))),
        _Txt(width: 320, lines: 2, label: context.t('wheel.a.descAr'), value: wheel.descriptionAr, onChanged: (v) => onChanged(wheel.copyWith(descriptionAr: v))),
        _Txt(width: 320, lines: 2, label: context.t('wheel.a.descEn'), value: wheel.descriptionEn, onChanged: (v) => onChanged(wheel.copyWith(descriptionEn: v))),
      ]),
      const SizedBox(height: 16),
      Wrap(spacing: 12, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: () => _pick(context, true), icon: const Icon(Icons.event), label: Text('${context.t('wheel.a.start')}: ${wheel.start == null ? '—' : context.l10n.dayMonth(wheel.start!)}')),
        if (wheel.start != null) IconButton(onPressed: () => onChanged(wheel.copyWith(clearStart: true)), icon: const Icon(Icons.clear)),
        OutlinedButton.icon(onPressed: () => _pick(context, false), icon: const Icon(Icons.event_busy), label: Text('${context.t('wheel.a.end')}: ${wheel.end == null ? '∞' : context.l10n.dayMonth(wheel.end!)}')),
        if (wheel.end != null) IconButton(onPressed: () => onChanged(wheel.copyWith(clearEnd: true)), icon: const Icon(Icons.clear)),
      ]),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('wheel.a.enabled')), value: wheel.enabled, onChanged: (v) => onChanged(wheel.copyWith(enabled: v))),
    ],
  );
}

class _PrizesTab extends StatelessWidget {
  const _PrizesTab({required this.wheel, required this.report, required this.onChanged});

  final LuckyWheel wheel;
  final WeightReport report;
  final void Function(LuckyWheel) onChanged;

  void _set(int i, WheelPrize p) {
    final l = [...wheel.prizes];
    l[i] = p;
    onChanged(wheel.copyWith(prizes: l));
  }

  @override
  Widget build(BuildContext context) {
    final prizes = wheel.prizes;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Panel(
          title: context.t('wheel.a.prob'),
          action: TextButton(
            onPressed: () {
              // Rescale so the weights add up to exactly 100 (so weight == %).
              final en = [for (final p in prizes) if (p.enabled && p.weight.isFinite && p.weight > 0) p];
              final t = en.fold<double>(0, (a, p) => a + p.weight);
              if (t <= 0) return;
              onChanged(wheel.copyWith(prizes: [for (final p in prizes) (p.enabled && p.weight.isFinite && p.weight > 0) ? p.copyWith(weight: double.parse((p.weight / t * 100).toStringAsFixed(2))) : p]));
            },
            child: Text(context.t('wheel.a.normalize')),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('wheel.a.probHint'), style: AppText.caption),
              const SizedBox(height: 8),
              Text(context.t('wheel.a.totalWeight', {'n': report.total.toStringAsFixed(2)}), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
              for (final e in report.errors) Padding(padding: const EdgeInsets.only(top: 4), child: Row(children: [const Icon(Icons.error_outline, color: AppColors.danger, size: 18), const SizedBox(width: 6), Expanded(child: Text(context.t(e), style: AppText.caption.copyWith(color: AppColors.danger)))])),
              for (final e in report.warnings) Padding(padding: const EdgeInsets.only(top: 4), child: Row(children: [Icon(Icons.warning_amber_rounded, color: AppColors.gold, size: 18), const SizedBox(width: 6), Expanded(child: Text(context.t(e), style: AppText.caption))])),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, p) in prizes.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              title: '${i + 1}. ${context.isArabic ? p.nameAr : p.nameEn}',
              action: Row(mainAxisSize: MainAxisSize.min, children: [
                if (p.enabled) Pill('${(report.percent[p.id] ?? 0).toStringAsFixed(1)}%'),
                Switch(value: p.enabled, onChanged: (v) => _set(i, p.copyWith(enabled: v))),
                IconButton(
                  tooltip: context.t('common.delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onChanged(wheel.copyWith(prizes: [...prizes]..removeAt(i))),
                ),
              ]),
              child: Wrap(spacing: 10, runSpacing: 10, children: [
                _Txt(width: 200, label: context.t('wheel.a.nameAr'), value: p.nameAr, onChanged: (v) => _set(i, p.copyWith(nameAr: v))),
                _Txt(width: 200, label: context.t('wheel.a.nameEn'), value: p.nameEn, onChanged: (v) => _set(i, p.copyWith(nameEn: v))),
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _categories.contains(p.category) ? p.category : 'custom',
                    decoration: InputDecoration(labelText: context.t('wheel.a.category'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                    items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(context.t('wheel.cat.$c')))],
                    onChanged: (v) => _set(i, p.copyWith(category: v)),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: wheelIcons.containsKey(p.icon) ? p.icon : 'card_giftcard',
                    decoration: InputDecoration(labelText: context.t('wheel.a.icon'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                    items: [for (final e in wheelIcons.entries) DropdownMenuItem(value: e.key, child: Row(children: [Icon(e.value, size: 18), const SizedBox(width: 6), Flexible(child: Text(e.key, overflow: TextOverflow.ellipsis))]))],
                    onChanged: (v) => _set(i, p.copyWith(icon: v)),
                  ),
                ),
                _Txt(width: 100, number: true, label: context.t('wheel.a.value'), value: '${p.value}', onChanged: (v) => _set(i, p.copyWith(value: int.tryParse(v) ?? p.value))),
                _Txt(
                  width: 120,
                  number: true,
                  label: context.t('wheel.a.quantity'),
                  value: p.quantity?.toString() ?? '',
                  onChanged: (v) => _set(i, v.trim().isEmpty ? p.copyWith(clearQuantity: true) : p.copyWith(quantity: math.max(0, int.tryParse(v) ?? p.quantity ?? 0))),
                ),
                _Txt(width: 120, number: true, label: context.t('wheel.a.weight'), value: p.weight.toString(), onChanged: (v) => _set(i, p.copyWith(weight: double.tryParse(v) ?? p.weight))),
                _Txt(width: 310, lines: 2, label: context.t('wheel.a.instructionsAr'), value: p.instructionsAr, onChanged: (v) => _set(i, p.copyWith(instructionsAr: v))),
                _Txt(width: 310, lines: 2, label: context.t('wheel.a.instructionsEn'), value: p.instructionsEn, onChanged: (v) => _set(i, p.copyWith(instructionsEn: v))),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_busy),
                  label: Text(p.expiresAt == null ? context.t('wheel.a.noExpiry') : '${context.t('wheel.a.expires')}: ${context.l10n.dayMonth(p.expiresAt!)}'),
                  onPressed: () async {
                    final d = await showDatePicker(context: context, initialDate: p.expiresAt ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                    if (d != null) _set(i, p.copyWith(expiresAt: d));
                  },
                ),
                if (p.expiresAt != null) IconButton(onPressed: () => _set(i, p.copyWith(clearExpiry: true)), icon: const Icon(Icons.clear)),
              ]),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SecondaryButton(
            icon: Icons.add,
            label: context.t('wheel.a.addPrize'),
            onPressed: () => onChanged(wheel.copyWith(prizes: [...prizes, WheelPrize(id: 'p${DateTime.now().millisecondsSinceEpoch}', nameAr: 'جائزة جديدة', nameEn: 'New prize', value: 5, weight: 10)])),
          ),
        ),
      ],
    );
  }
}

class _RulesTab extends StatelessWidget {
  const _RulesTab({required this.wheel, required this.onChanged});

  final LuckyWheel wheel;
  final void Function(LuckyWheel) onChanged;

  List<String> _list(String v) => [for (final s in v.split(',')) if (s.trim().isNotEmpty) s.trim()];

  @override
  Widget build(BuildContext context) {
    final r = wheel.rules;
    void set(WheelRules n) => onChanged(wheel.copyWith(rules: n));
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        // Daily limits, the reset policy and points spins belong to the
        // FAMILY (one setting for all of its wheels): they live in the
        // "Spin limits" and "Points spins" sections.
        Panel(
          title: context.t('lw.limitsMovedTitle'),
          child: Row(children: [const Icon(Icons.info_outline), const SizedBox(width: 8), Expanded(child: Text(context.t('lw.limitsMoved'), style: AppText.caption))]),
        ),
        const SizedBox(height: 16),
        Text(context.t('wheel.a.eligibility'), style: AppText.h3),
        Text(context.t('lw.eligibilityHint'), style: AppText.caption),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _Txt(width: 200, number: true, label: context.t('wheel.a.minPoints'), value: '${r.minPoints}', onChanged: (v) => set(r.copyWith(minPoints: int.tryParse(v) ?? 0))),
          _Txt(width: 300, label: context.t('wheel.a.grades'), value: r.gradeIds.join(', '), onChanged: (v) => set(r.copyWith(gradeIds: _list(v)))),
          _Txt(width: 300, label: context.t('wheel.a.users'), value: r.userIds.join(', '), onChanged: (v) => set(r.copyWith(userIds: _list(v)))),
        ]),
      ],
    );
  }
}

class _LookTab extends StatefulWidget {
  const _LookTab({required this.wheel, required this.onChanged});

  final LuckyWheel wheel;
  final void Function(LuckyWheel) onChanged;

  @override
  State<_LookTab> createState() => _LookTabState();
}

class _LookTabState extends State<_LookTab> {
  String? _season; // null = default look

  WheelStyle get _style => _season == null ? widget.wheel.style : (widget.wheel.seasonSkins[_season] ?? widget.wheel.style);

  void _setStyle(WheelStyle s) {
    final w = widget.wheel;
    widget.onChanged(_season == null ? w.copyWith(style: s) : w.copyWith(seasonSkins: {...w.seasonSkins, _season!: s}));
  }

  Widget _hex(String label, int? v, void Function(int?) set) => _Txt(
    width: 150,
    label: label,
    value: v == null ? '' : colorHex(v),
    onChanged: (t) {
      if (t.trim().isEmpty) return set(null);
      final c = parseColor(t.trim());
      if (c != null) set(c);
    },
  );

  @override
  Widget build(BuildContext context) {
    final st = _style;
    final seasons = context.watch<SeasonCubit>().state.catalog.seasons;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Panel(
          title: context.t('wheel.a.seasonSkin'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('wheel.a.seasonSkinHint'), style: AppText.caption),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                DropdownButton<String?>(
                  value: _season,
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(context.t('wheel.a.defaultLook'))),
                    for (final s in seasons) DropdownMenuItem<String?>(value: s.id, child: Text('${context.isArabic ? s.nameAr : s.nameEn}${widget.wheel.seasonSkins.containsKey(s.id) ? ' ✓' : ''}')),
                  ],
                  onChanged: (v) => setState(() => _season = v),
                ),
                if (_season != null && !widget.wheel.seasonSkins.containsKey(_season))
                  SecondaryButton(label: context.t('wheel.a.createSkin'), onPressed: () => _setStyle(widget.wheel.style)),
                if (_season != null && widget.wheel.seasonSkins.containsKey(_season))
                  SecondaryButton(
                    label: context.t('wheel.a.removeSkin'),
                    onPressed: () {
                      final m = {...widget.wheel.seasonSkins}..remove(_season);
                      widget.onChanged(widget.wheel.copyWith(seasonSkins: m));
                    },
                  ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final form = Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(
              width: 170,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _templates.contains(st.template) ? st.template : 'classic',
                decoration: InputDecoration(labelText: context.t('wheel.a.template'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                items: [for (final t in _templates) DropdownMenuItem(value: t, child: Text(context.t('wheel.tpl.$t')))],
                onChanged: (v) => _setStyle(st.copyWith(template: v)),
              ),
            ),
            _hex(context.t('wheel.a.cBorder'), st.borderColor, (v) => _setStyle(st.copyWith(borderColor: v))),
            _hex(context.t('wheel.a.cCenter'), st.centerColor, (v) => _setStyle(st.copyWith(centerColor: v))),
            _hex(context.t('wheel.a.cPointer'), st.pointerColor, (v) => _setStyle(st.copyWith(pointerColor: v))),
            _hex(context.t('wheel.a.cBackground'), st.backgroundColor, (v) => _setStyle(st.copyWith(backgroundColor: v))),
            _hex(context.t('wheel.a.cText'), st.textColor, (v) => _setStyle(st.copyWith(textColor: v))),
            _Txt(width: 320, label: context.t('wheel.a.segmentColors'), value: st.segmentColors.map(colorHex).join(', '), onChanged: (v) => _setStyle(st.copyWith(segmentColors: [for (final s in v.split(',')) if (parseColor(s.trim()) != null) parseColor(s.trim())!]))),
            _slider(context.t('wheel.a.size'), st.sizeScale, 0.7, 1.3, (v) => _setStyle(st.copyWith(sizeScale: v))),
            _slider(context.t('wheel.a.font'), st.fontScale, 0.8, 1.4, (v) => _setStyle(st.copyWith(fontScale: v))),
            _slider(context.t('wheel.a.duration'), st.spinSeconds, 2, 12, (v) => _setStyle(st.copyWith(spinSeconds: v))),
            _slider(context.t('wheel.a.rotations'), st.rotations.toDouble(), 2, 16, (v) => _setStyle(st.copyWith(rotations: v.round()))),
            SizedBox(width: 200, child: SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('wheel.a.sound')), value: st.sound, onChanged: (v) => _setStyle(st.copyWith(sound: v)))),
            SizedBox(width: 200, child: SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('wheel.a.confetti')), value: st.confetti, onChanged: (v) => _setStyle(st.copyWith(confetti: v)))),
          ]);
          final preview = Center(child: WheelView(prizes: widget.wheel.segments, style: st, angle: 0, arabic: context.isArabic, size: 260));
          return c.maxWidth > 900 ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: form), const SizedBox(width: 16), SizedBox(width: 300, child: preview)]) : Column(children: [preview, const SizedBox(height: 12), form]);
        }),
      ],
    );
  }

  Widget _slider(String label, double v, double min, double max, void Function(double) set) => SizedBox(
    width: 260,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${v.toStringAsFixed(1)}', style: AppText.caption),
        Slider(value: v.clamp(min, max).toDouble(), min: min, max: max, onChanged: set),
      ],
    ),
  );
}

class _PreviewTab extends StatefulWidget {
  const _PreviewTab({required this.wheel});

  final LuckyWheel wheel;

  @override
  State<_PreviewTab> createState() => _PreviewTabState();
}

class _PreviewTabState extends State<_PreviewTab> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  final _rng = math.Random();
  double _from = 0;
  double _to = 0;
  Draw? _last;
  final _tally = <String, int>{};
  bool _spinning = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    if (_spinning) return;
    final w = widget.wheel;
    final d = WheelEngine.draw(w, DateTime.now(), _rng.nextDouble);
    if (d == null) return;
    final n = w.segments.length;
    _from = _to % (2 * math.pi);
    _to = WheelEngine.targetAngle(index: d.segmentIndex, count: n, rotations: w.style.rotations, jitter: _rng.nextDouble() * 0.8 - 0.4);
    setState(() => _spinning = true);
    _c.duration = Duration(milliseconds: (w.style.spinSeconds * 1000).round());
    await _c.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _spinning = false;
      _last = d;
      final key = context.isArabic ? d.prize.nameAr : d.prize.nameEn;
      _tally[key] = (_tally[key] ?? 0) + 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.wheel;
    final report = WheelEngine.validate(w);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Text(context.t('wheel.a.previewHint'), style: AppText.caption),
        const SizedBox(height: 12),
        Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => WheelView(prizes: w.segments, style: w.style, angle: _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value), arabic: context.isArabic, size: 300 * w.style.sizeScale),
          ),
        ),
        const SizedBox(height: 12),
        Center(child: PrimaryButton(icon: Icons.casino_outlined, label: context.t('wheel.a.testSpin'), onPressed: report.errors.isEmpty && !_spinning ? _test : null)),
        if (_last != null) Center(child: Padding(padding: const EdgeInsets.only(top: 10), child: Text(context.t('wheel.a.testResult', {'name': context.isArabic ? _last!.prize.nameAr : _last!.prize.nameEn}), style: AppText.h3))),
        const SizedBox(height: 12),
        if (_tally.isNotEmpty) Panel(title: context.t('wheel.a.testTally'), child: BarList(entries: [for (final e in _tally.entries) MapEntry(e.key, e.value)])),
      ],
    );
  }
}

// ───────────────────────────── Analytics ─────────────────────────────

class _PrizeManager extends StatelessWidget {
  const _PrizeManager({required this.wheel, required this.report, required this.onChanged});

  final LuckyWheel wheel;
  final WeightReport report;
  final void Function(List<WheelPrize>) onChanged;

  Future<void> _edit(BuildContext context, {WheelPrize? prize, int? index}) async {
    final res = await showPrizeDialog(context, prize);
    if (res == null) return;
    final l = [...wheel.prizes];
    if (index == null) {
      l.add(res);
    } else {
      l[index] = res;
    }
    onChanged(l);
  }

  @override
  Widget build(BuildContext context) {
    final prizes = wheel.prizes;
    return Container(
      decoration: BoxDecoration(color: AppColors.blush.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
            child: Row(children: [
              Expanded(child: Text('${context.t('wheel.a.tab.prizes')} (${prizes.length})', style: AppText.body.copyWith(fontWeight: FontWeight.w800))),
              TextButton.icon(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: Text(context.t('wheel.a.addPrize'))),
            ]),
          ),
          if (prizes.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(context.t('wheel.a.noPrizes'), style: AppText.bodyMuted)),
          for (final (i, p) in prizes.indexed)
            ListTile(
              dense: true,
              leading: Icon(wheelIcon(p.icon), color: p.enabled ? AppColors.wine : AppColors.textMuted),
              title: Text(context.isArabic ? p.nameAr : p.nameEn),
              subtitle: Text(
                '${context.t('wheel.cat.${p.category}')} · ${context.t('wheel.a.weight')} ${p.weight} · ${p.enabled ? '${(report.percent[p.id] ?? 0).toStringAsFixed(1)}%' : context.t('wheel.a.off')} · ${p.quantity == null ? context.t('wheel.unlimited') : '${context.t('wheel.a.quantity').split(' ').first}: ${p.quantity}'}',
              ),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Switch(value: p.enabled, onChanged: (v) => onChanged([...prizes]..[i] = p.copyWith(enabled: v))),
                IconButton(tooltip: context.t('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, prize: p, index: i)),
                IconButton(tooltip: context.t('common.delete'), icon: const Icon(Icons.delete_outline), onPressed: () => onChanged([...prizes]..removeAt(i))),
              ]),
            ),
          for (final e in report.errors) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 6), child: Text(context.t(e), style: AppText.caption.copyWith(color: AppColors.danger))),
        ],
      ),
    );
  }
}

/// Create / edit one prize. Returns `null` when cancelled.
Future<WheelPrize?> showPrizeDialog(BuildContext context, WheelPrize? existing) => showDialog<WheelPrize>(
  context: context,
  builder: (_) => _PrizeDialog(existing: existing),
);

class _PrizeDialog extends StatefulWidget {
  const _PrizeDialog({this.existing});

  final WheelPrize? existing;

  @override
  State<_PrizeDialog> createState() => _PrizeDialogState();
}

class _PrizeDialogState extends State<_PrizeDialog> {
  late final _ar = TextEditingController(text: widget.existing?.nameAr);
  late final _en = TextEditingController(text: widget.existing?.nameEn);
  late final _value = TextEditingController(text: '${widget.existing?.value ?? 10}');
  late final _qty = TextEditingController(text: widget.existing?.quantity?.toString() ?? '');
  late final _weight = TextEditingController(text: '${widget.existing?.weight ?? 10}');
  late final _insAr = TextEditingController(text: widget.existing?.instructionsAr);
  late final _insEn = TextEditingController(text: widget.existing?.instructionsEn);
  late String _category = widget.existing?.category ?? 'points';
  late String _icon = widget.existing?.icon ?? 'stars';
  late bool _enabled = widget.existing?.enabled ?? true;
  DateTime? _expires;
  bool _clearExpiry = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _expires = widget.existing?.expiresAt;
  }

  @override
  void dispose() {
    for (final c in [_ar, _en, _value, _qty, _weight, _insAr, _insEn]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final w = double.tryParse(_weight.text.trim());
    if ((_ar.text.trim().isEmpty && _en.text.trim().isEmpty)) return setState(() => _error = context.t('seasons.needName'));
    if (w == null || w < 0 || !w.isFinite) return setState(() => _error = context.t('wheel.v.negative'));
    final base = widget.existing ?? WheelPrize(id: 'p${DateTime.now().microsecondsSinceEpoch}', nameAr: '', nameEn: '');
    final qtyText = _qty.text.trim();
    final nameAr = _ar.text.trim().isEmpty ? _en.text.trim() : _ar.text.trim();
    final nameEn = _en.text.trim().isEmpty ? _ar.text.trim() : _en.text.trim();
    var p = base.copyWith(
      nameAr: nameAr,
      nameEn: nameEn,
      category: _category,
      icon: _icon,
      value: int.tryParse(_value.text.trim()) ?? 0,
      weight: w,
      enabled: _enabled,
      instructionsAr: _insAr.text.trim(),
      instructionsEn: _insEn.text.trim(),
    );
    p = qtyText.isEmpty ? p.copyWith(clearQuantity: true) : p.copyWith(quantity: math.max(0, int.tryParse(qtyText) ?? 0));
    p = (_expires == null || _clearExpiry) ? p.copyWith(clearExpiry: true) : p.copyWith(expiresAt: _expires);
    Navigator.pop(context, p);
  }

  Widget _f(String label, TextEditingController c, {bool number = false, int lines = 1, double width = 250}) => SizedBox(
    width: width,
    child: TextField(
      controller: c,
      maxLines: lines,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: label, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t(widget.existing == null ? 'wheel.a.addPrize' : 'wheel.a.editPrize')),
    content: SizedBox(
      width: 540,
      child: SingleChildScrollView(
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          _f(context.t('wheel.a.nameAr'), _ar),
          _f(context.t('wheel.a.nameEn'), _en),
          SizedBox(
            width: 250,
            child: DropdownButtonFormField<String>(
              initialValue: _categories.contains(_category) ? _category : 'custom',
              isExpanded: true,
              decoration: InputDecoration(labelText: context.t('wheel.a.category'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(context.t('wheel.cat.$c')))],
              onChanged: (v) => setState(() => _category = v ?? 'custom'),
            ),
          ),
          SizedBox(
            width: 250,
            child: DropdownButtonFormField<String>(
              initialValue: wheelIcons.containsKey(_icon) ? _icon : 'card_giftcard',
              isExpanded: true,
              decoration: InputDecoration(labelText: context.t('wheel.a.icon'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              items: [for (final e in wheelIcons.entries) DropdownMenuItem(value: e.key, child: Row(children: [Icon(e.value, size: 18), const SizedBox(width: 6), Flexible(child: Text(e.key, overflow: TextOverflow.ellipsis))]))],
              onChanged: (v) => setState(() => _icon = v ?? 'card_giftcard'),
            ),
          ),
          _f(context.t('wheel.a.value'), _value, number: true, width: 160),
          _f(context.t('wheel.a.quantity'), _qty, number: true, width: 160),
          _f(context.t('wheel.a.weight'), _weight, number: true, width: 160),
          _f(context.t('wheel.a.instructionsAr'), _insAr, lines: 2),
          _f(context.t('wheel.a.instructionsEn'), _insEn, lines: 2),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_busy),
            label: Text(_expires == null ? context.t('wheel.a.noExpiry') : '${context.t('wheel.a.expires')}: ${context.l10n.dayMonth(_expires!)}'),
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: _expires ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (d != null) {
                setState(() {
                _expires = d;
                _clearExpiry = false;
              });
              }
            },
          ),
          if (_expires != null) IconButton(onPressed: () => setState(() => _expires = null), icon: const Icon(Icons.clear)),
          SizedBox(width: 510, child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('wheel.a.enabled')), value: _enabled, onChanged: (v) => setState(() => _enabled = v))),
          if (_error != null) Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
        ]),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
      FilledButton(onPressed: _save, child: Text(context.t('common.save'))),
    ],
  );
}
