import 'dart:async';

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/time/schedule_zone.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_segmented.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/hex_color_field.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_engine.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_access.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_countdown.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_look.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_wheel_widget.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/wheel_admin_pages.dart' show showPrizeDialog;
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_icons.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

const _filters = ['all', 'draft', 'scheduled', 'active', 'paused', 'ended', 'archived'];

Color _phaseColor(HotPhase p) => switch (p) {
  HotPhase.active => AppColors.success,
  HotPhase.scheduled => AppColors.info,
  HotPhase.paused => AppColors.warning,
  HotPhase.ended => AppColors.textMuted,
  HotPhase.archived => AppColors.textMuted,
  HotPhase.disabled => AppColors.danger,
  HotPhase.draft => AppColors.purple,
};

/// Hot Campaign management: one screen for the web dashboard (`embedded`) and
/// the phone. Every button needs the matching `hot_campaigns.*` action and the
/// repository checks it again (the UI is a convenience, never the guard).
class HotCampaignsManagementPage extends StatefulWidget {
  const HotCampaignsManagementPage({required this.familyId, this.embedded = false, super.key});

  /// The family whose campaigns are managed. Campaigns of other families are
  /// neither listed nor editable here.
  final String familyId;
  final bool embedded;

  @override
  State<HotCampaignsManagementPage> createState() => _HotCampaignsManagementPageState();
}

class _HotCampaignsManagementPageState extends State<HotCampaignsManagementPage> {
  final _repo = sl<HotCampaignRepository>();
  final _authz = sl<AuthorizationService>();
  final _access = sl<FamilyWheelAccess>();
  List<HotCampaignView> _items = const [];
  bool _loading = true;
  bool _failed = false;
  String _filter = 'all';
  LifecyclePeriodicTimer? _tick;

  AppUser get _me => context.me;
  /// Maps the campaign screen's button names onto the family wheel actions;
  /// each one is checked against THIS family (create never implies publish).
  bool _can(String a) => _access.can(_me, _action[a] ?? a, widget.familyId);

  static const _action = {
    'view': WheelPerm.view,
    'create': WheelPerm.createCampaign,
    'edit': WheelPerm.editCampaign,
    'delete': WheelPerm.deleteCampaign,
    'publish': WheelPerm.publishCampaign,
    'pause': WheelPerm.publishCampaign,
    'manage_schedule': WheelPerm.scheduleCampaign,
    'manage_audience': WheelPerm.editCampaign,
    'manage_prizes': WheelPerm.editPrize,
    'manage_appearance': WheelPerm.manageAppearance,
    'manage_notifications': WheelPerm.editCampaign,
    'view_analytics': WheelPerm.viewAnalytics,
  };

  @override
  void initState() {
    super.initState();
    _authz.addListener(_refresh);
    _repo.changes.addListener(_load);
    // Phases change with time; refresh while foregrounded, not in background.
    _tick = LifecyclePeriodicTimer(
      interval: const Duration(seconds: 60),
      skipWhileBusy: true,
      onTick: _load,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tick?.dispose();
    _authz.removeListener(_refresh);
    _repo.changes.removeListener(_load);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final r = await _repo.list(_me, familyId: widget.familyId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = r.isErr;
      _items = r.valueOrNull ?? const [];
    });
  }

  Future<void> _run(Future<dynamic> Function() action, {String? okTitle, String? okMessage}) async {
    final res = await action();
    if (!mounted) return;
    final f = (res as dynamic).failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
    } else if (okMessage != null) {
      await AppDialogs.success(context, title: okTitle == null ? null : context.t(okTitle), message: context.t(okMessage));
    }
    await _load();
  }

  Future<void> _lifecycle(HotCampaignView v, HotLifecycle to, String okMsg) => _run(() => _repo.setLifecycle(_me, v.campaign.id, to), okTitle: 'hot.done', okMessage: okMsg);

  Future<void> _delete(HotCampaignView v) async {
    final ok = await AppDialogs.confirm(context, title: context.t('hot.delete'), message: context.t('hot.confirmDelete', {'name': v.campaign.name(context)}), destructive: true, confirmLabel: context.t('common.delete'));
    if (!ok || !mounted) return;
    await _run(() => _repo.delete(_me, v.campaign.id), okTitle: 'hot.done', okMessage: 'hot.msg.deleted');
  }

  Future<void> _edit(HotCampaignView? v) async {
    final base = (await _repo.baseWheels(_me, widget.familyId)).valueOrNull ?? const <LuckyWheel>[];
    final lookups = (await sl<UserAdminRepository>().lookups()).valueOrNull;
    if (!mounted) return;
    final saved = await showDialog<_Saved>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _HotEditorDialog(familyId: widget.familyId, existing: v?.campaign, baseWheels: base, lookups: lookups, repo: _repo, me: _me, can: _can),
    );
    if (saved != null && mounted) {
      await AppDialogs.success(context, title: context.t('hot.done'), message: context.t(saved.created ? 'hot.msg.created' : 'hot.msg.updated'));
    }
    await _load();
  }

  Future<void> _previewWidget(HotCampaign c) => showDialog<void>(context: context, builder: (_) => _WidgetPreviewDialog(campaign: c));

  Future<void> _analytics(HotCampaignView v) async {
    final r = await _repo.analytics(_me, v.campaign.id);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) return AppDialogs.failure(context, f);
    await showDialog<void>(context: context, builder: (_) => _AnalyticsDialog(name: v.campaign.name(context), a: r.valueOrNull!));
  }

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final v in _items)
        if (_filter == 'all' || v.phase.name == _filter) v,
    ];
    return ManagementFrame(
      title: context.t('lw.campaigns'),
      embedded: widget.embedded,
      actions: [if (_can('create')) PrimaryButton(label: context.t('hot.new'), icon: Icons.add, dense: true, onPressed: () => _edit(null))],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.embedded && _can('create')) Padding(padding: const EdgeInsets.only(bottom: 8), child: PrimaryButton(label: context.t('hot.new'), icon: Icons.add, onPressed: () => _edit(null))),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in _filters)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      label: Text('${context.t('hot.f.$f')} (${f == 'all' ? _items.length : _items.where((e) => e.phase.name == f).length})'),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const SkeletonScreen()
                : _failed
                ? ErrorState(onRetry: _load)
                : shown.isEmpty
                ? Center(child: Text(context.t('hot.empty'), style: AppText.bodyMuted))
                : ListView.separated(
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _CampaignCard(
                      v: shown[i],
                      now: _repo.now,
                      can: _can,
                      onEdit: () => _edit(shown[i]),
                      onPublish: () => _lifecycle(shown[i], HotLifecycle.published, 'hot.msg.published'),
                      onPause: () => _lifecycle(shown[i], HotLifecycle.paused, 'hot.msg.paused'),
                      onResume: () => _lifecycle(shown[i], HotLifecycle.published, 'hot.msg.resumed'),
                      onArchive: () => _lifecycle(shown[i], HotLifecycle.archived, 'hot.msg.archived'),
                      onRestore: () => _lifecycle(shown[i], HotLifecycle.draft, 'hot.msg.restored'),
                      onToggle: (on) => _run(() => _repo.setEnabled(_me, shown[i].campaign.id, on)),
                      onDelete: () => _delete(shown[i]),
                      onPreviewWidget: () => _previewWidget(shown[i].campaign),
                      onPreviewPage: () => context.push('${AppRoutes.spin}?hot=${shown[i].campaign.id}'),
                      onAnalytics: () => _analytics(shown[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.v,
    required this.now,
    required this.can,
    required this.onEdit,
    required this.onPublish,
    required this.onPause,
    required this.onResume,
    required this.onArchive,
    required this.onRestore,
    required this.onToggle,
    required this.onDelete,
    required this.onPreviewWidget,
    required this.onPreviewPage,
    required this.onAnalytics,
  });

  final HotCampaignView v;
  final DateTime Function() now;
  final bool Function(String) can;
  final VoidCallback onEdit, onPublish, onPause, onResume, onArchive, onRestore, onDelete, onPreviewWidget, onPreviewPage, onAnalytics;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final c = v.campaign;
    final s = c.schedule;
    final w = v.window;
    final active = v.activeAt(now());
    final life = c.lifecycle;
    final rec = s.recurrence.kind;
    final dur = s.useDuration ? s.duration : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(c.name(context), style: AppText.h3)),
                StatusChip(context.t('hot.phase.${v.phase.name}'), _phaseColor(v.phase)),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 2,
              children: [
                Text('${context.t('hot.priority')}: ${c.priority}', style: AppText.caption),
                Text(dur == null ? context.t('hot.explicitEnd') : '${context.t('hot.duration')}: ${dur.value} ${context.t('hot.unit.${dur.unit.name}')}', style: AppText.caption),
                Text('${context.t('hot.recurrence')}: ${context.t('hot.rec.${rec.name}')}', style: AppText.caption),
                Text('${context.t('hot.audience')}: ${c.audience.everyone ? context.t('hot.everyone') : context.t('hot.targeted')}', style: AppText.caption),
                Text('${context.t('hot.zone')}: ${s.zoneId}', style: AppText.caption),
              ],
            ),
            if (w != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${context.t(active ? 'hot.currentWindow' : 'hot.nextWindow')}: ${formatWhen(context, w.start.toLocal())} ${context.l10n.inlineArrow} ${formatWhen(context, w.end.toLocal())}', style: AppText.caption),
              ),
            if (active)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, size: 16, color: AppColors.success),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('${context.t('hot.remaining')}: ', style: AppText.caption),
                          HotCountdown(target: w!.end, now: now, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: [
                if (can('edit') || can('manage_schedule') || can('manage_prizes') || can('manage_appearance') || can('manage_audience') || can('manage_notifications'))
                  TextButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18), label: Text(context.t('common.edit'))),
                if (can('publish') && (life == HotLifecycle.draft)) TextButton.icon(onPressed: onPublish, icon: const Icon(Icons.rocket_launch_outlined, size: 18), label: Text(context.t('hot.publish'))),
                if (can('pause') && life == HotLifecycle.published) TextButton.icon(onPressed: onPause, icon: const Icon(Icons.pause_circle_outline, size: 18), label: Text(context.t('hot.pause'))),
                if (can('pause') && life == HotLifecycle.paused) TextButton.icon(onPressed: onResume, icon: const Icon(Icons.play_circle_outline, size: 18), label: Text(context.t('hot.resume'))),
                if (can('publish') && life != HotLifecycle.archived && life != HotLifecycle.draft) TextButton.icon(onPressed: onArchive, icon: const Icon(Icons.archive_outlined, size: 18), label: Text(context.t('hot.archive'))),
                if (can('publish') && life == HotLifecycle.archived) TextButton.icon(onPressed: onRestore, icon: const Icon(Icons.unarchive_outlined, size: 18), label: Text(context.t('hot.restore'))),
                if (can('edit') && life == HotLifecycle.draft) TextButton.icon(onPressed: onArchive, icon: const Icon(Icons.archive_outlined, size: 18), label: Text(context.t('hot.archive'))),
                TextButton.icon(onPressed: onPreviewWidget, icon: const Icon(Icons.bubble_chart_outlined, size: 18), label: Text(context.t('hot.previewWidget'))),
                TextButton.icon(onPressed: onPreviewPage, icon: const Icon(Icons.visibility_outlined, size: 18), label: Text(context.t('hot.previewPage'))),
                if (can('view_analytics')) TextButton.icon(onPressed: onAnalytics, icon: const Icon(Icons.insights_outlined, size: 18), label: Text(context.t('hot.analytics'))),
                if (can('delete')) TextButton.icon(onPressed: onDelete, icon: Icon(Icons.delete_outline, size: 18, color: AppColors.danger), label: Text(context.t('common.delete'), style: TextStyle(color: AppColors.danger))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsDialog extends StatelessWidget {
  const _AnalyticsDialog({required this.name, required this.a});

  final String name;
  final HotAnalytics a;

  @override
  Widget build(BuildContext context) {
    Widget row(String k, Object v) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(children: [Expanded(child: Text(context.t(k))), const SizedBox(width: 12), Flexible(child: Text('$v', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800)))]));
    return AlertDialog(
      title: Text(name),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              row('hot.an.impressions', a.impressions),
              row('hot.an.clicks', a.clicks),
              row('hot.an.clickRate', '${(a.clickRate * 100).toStringAsFixed(1)}%'),
              row('hot.an.visits', a.visits),
              row('hot.an.spins', a.spins),
              row('hot.an.uniqueSpinners', a.uniqueSpinners),
              row('hot.an.participation', '${(a.participationRate * 100).toStringAsFixed(1)}%'),
              const Divider(),
              Text(context.t('hot.an.byPrize'), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
              if (a.byPrize.isEmpty) Text(context.t('hot.an.none'), style: AppText.bodyMuted),
              for (final e in a.byPrize.entries) row(e.key, e.value),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.close')))],
    );
  }
}

class _WidgetPreviewDialog extends StatelessWidget {
  const _WidgetPreviewDialog({required this.campaign});

  final HotCampaign campaign;

  @override
  Widget build(BuildContext context) {
    final a = campaign.appearance;
    final look = HotLook.resolve(a, context.watch<SeasonCubit>().state);
    return AlertDialog(
      title: Text(context.t('hot.previewWidget')),
      content: SizedBox(
        width: 260,
        height: 240,
        child: Container(
          decoration: BoxDecoration(color: AppColors.blush.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16)),
          alignment: Alignment.center,
          child: HotWheelBadge(appearance: a, look: look, badge: a.badgeText, label: campaign.subtitle(context).isEmpty ? campaign.title(context) : campaign.subtitle(context), countdown: a.showCountdown ? const Text('04:59') : null),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.close')))],
    );
  }
}

class _Saved {
  const _Saved({required this.created});

  final bool created;
}

/// Create / edit one campaign. Saves through the repository (same validation
/// as the backend must apply) and reports the failure in a dialog without
/// closing, so nothing typed is lost.
class _HotEditorDialog extends StatefulWidget {
  const _HotEditorDialog({required this.familyId, required this.existing, required this.baseWheels, required this.lookups, required this.repo, required this.me, required this.can});

  final String familyId;
  final HotCampaign? existing;
  final List<LuckyWheel> baseWheels;
  final UserLookups? lookups;
  final HotCampaignRepository repo;
  final AppUser me;
  final bool Function(String) can;

  @override
  State<_HotEditorDialog> createState() => _HotEditorDialogState();
}

class _HotEditorDialogState extends State<_HotEditorDialog> with SingleTickerProviderStateMixin {
  late HotCampaign _c;
  late final TabController _tabs = TabController(length: 6, vsync: this);
  bool _saving = false;
  final _ctl = <String, TextEditingController>{};

  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    _c = widget.existing ?? HotCampaign(id: widget.repo.newId(), familyId: widget.familyId, nameAr: '', nameEn: '', titleAr: '', titleEn: '', schedule: HotSchedule(startAt: widget.repo.now().add(const Duration(minutes: 5)), duration: const HotDuration.minutes(5)));
  }

  @override
  void dispose() {
    _tabs.dispose();
    for (final t in _ctl.values) {
      t.dispose();
    }
    super.dispose();
  }

  TextEditingController _t(String k, String initial) => _ctl.putIfAbsent(k, () => TextEditingController(text: initial));

  void _set(HotCampaign c) => setState(() => _c = c);

  Future<void> _save() async {
    setState(() => _saving = true);
    final r = await widget.repo.save(widget.me, _c);
    if (!mounted) return;
    setState(() => _saving = false);
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return;
    }
    Navigator.pop(context, _Saved(created: _isNew));
  }

  Widget _field(String key, String label, String value, ValueChanged<String> on, {int lines = 1, bool enabled = true, TextInputType? kb}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(controller: _t(key, value), enabled: enabled, maxLines: lines, keyboardType: kb, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()), onChanged: on),
  );

  Widget _locked(String action, Widget child) {
    final ok = _isNew ? widget.can('create') : widget.can(action);
    if (ok) return child;
    return Opacity(opacity: 0.5, child: IgnorePointer(child: child));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final look = HotLook.resolve(_c.appearance, context.watch<SeasonCubit>().state);
    final problems = HotCampaignEngine.validate(_c, base: _c.prizes.baseWheelId == null ? null : widget.baseWheels.where((w) => w.id == _c.prizes.baseWheelId).firstOrNull);
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 760, maxHeight: size.height * 0.92),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text(context.t(_isNew ? 'hot.new' : 'hot.edit'), style: AppText.h2)),
                  IconButton(onPressed: _saving ? null : () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: [for (final k in const ['info', 'schedule', 'audience', 'prizes', 'look', 'notify']) Tab(text: context.t('hot.tab.$k'))],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [_info(context), _schedule(context), _audience(context), _prizes(context), _look(context, look), _notify(context)],
              ),
            ),
            if (problems.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Align(alignment: AlignmentDirectional.centerStart, child: Text('• ${context.t(problems.first)}', style: AppText.caption.copyWith(color: AppColors.danger))),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
                  const SizedBox(width: 8),
                  PrimaryButton(label: context.t('common.save'), loading: _saving, onPressed: _saving ? null : _save),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- info ---------------------------------------------------------------

  Widget _info(BuildContext context) => _locked(
    'edit',
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _field('nameAr', context.t('hot.f.nameAr'), _c.nameAr, (v) => _c = _c.copyWith(nameAr: v)),
        _field('nameEn', context.t('hot.f.nameEn'), _c.nameEn, (v) => _c = _c.copyWith(nameEn: v)),
        _field('titleAr', context.t('hot.f.titleAr'), _c.titleAr, (v) => _c = _c.copyWith(titleAr: v)),
        _field('titleEn', context.t('hot.f.titleEn'), _c.titleEn, (v) => _c = _c.copyWith(titleEn: v)),
        _field('subAr', context.t('hot.f.subtitleAr'), _c.subtitleAr, (v) => _c = _c.copyWith(subtitleAr: v)),
        _field('subEn', context.t('hot.f.subtitleEn'), _c.subtitleEn, (v) => _c = _c.copyWith(subtitleEn: v)),
        _field('descAr', context.t('hot.f.descAr'), _c.descriptionAr, (v) => _c = _c.copyWith(descriptionAr: v), lines: 2),
        _field('descEn', context.t('hot.f.descEn'), _c.descriptionEn, (v) => _c = _c.copyWith(descriptionEn: v), lines: 2),
        _field('ctaAr', context.t('hot.f.ctaAr'), _c.ctaAr, (v) => _c = _c.copyWith(ctaAr: v)),
        _field('ctaEn', context.t('hot.f.ctaEn'), _c.ctaEn, (v) => _c = _c.copyWith(ctaEn: v)),
        _field('prio', context.t('hot.priority'), '${_c.priority}', (v) => _c = _c.copyWith(priority: int.tryParse(v) ?? 0), kb: TextInputType.number),
        Text(context.t('hot.priorityHelp'), style: AppText.caption),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final ref = await pickManagedImage(context, const MediaFieldSpec(feature: 'hot_campaign', category: MediaCategory.banners, aspect: 2));
                if (ref != null && mounted) _set(_c.copyWith(image: ref));
              },
              icon: const Icon(Icons.image_outlined),
              label: Text(context.t(_c.image == null ? 'hot.addImage' : 'hot.changeImage')),
            ),
            if (_c.image != null) IconButton(onPressed: () => _set(_c.copyWith(clearImage: true)), icon: const Icon(Icons.close)),
          ],
        ),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('hot.enabled')), value: _c.enabled, onChanged: (v) => _set(_c.copyWith(enabled: v))),
      ],
    ),
  );

  // ---- schedule -----------------------------------------------------------

  ScheduleZone get _zone => ScheduleZones.byId(_c.schedule.zoneId);

  Future<DateTime?> _pickWhen(DateTime? current) async {
    final z = _zone;
    final wall = z.toWall(current ?? widget.repo.now());
    final d = await showDatePicker(context: context, initialDate: DateTime(wall.year, wall.month, wall.day), firstDate: DateTime(2023), lastDate: DateTime(2100));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: wall.hour, minute: wall.minute));
    if (t == null) return null;
    return z.toUtc(d.year, d.month, d.day, t.hour, t.minute);
  }

  String _wall(DateTime? utc) {
    if (utc == null) return context.t('hot.notSet');
    final w = _zone.toWall(utc);
    String p(int n) => localizeDigits(n.toString().padLeft(2, '0'));
    return '${localizeDigits(w.year.toString())}-${p(w.month)}-${p(w.day)}  ${p(w.hour)}:${p(w.minute)}';
  }

  String _ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<String?> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2023), lastDate: DateTime(2100));
    return d == null ? null : _ymd(d);
  }

  Widget _schedule(BuildContext context) {
    final s = _c.schedule;
    final r = s.recurrence;
    void setS(HotSchedule n) => _set(_c.copyWith(schedule: n));
    void setR(HotRecurrence n) => setS(s.copyWith(recurrence: n));
    final presets = <HotDuration>[
      const HotDuration.minutes(1),
      const HotDuration.minutes(2),
      const HotDuration.minutes(5),
      const HotDuration.minutes(10),
      const HotDuration.minutes(15),
      const HotDuration.minutes(30),
      const HotDuration.minutes(45),
      const HotDuration.hours(1),
      const HotDuration.hours(2),
      const HotDuration.hours(3),
    ];
    return _locked(
      'manage_schedule',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: ScheduleZones.byId(s.zoneId).id,
            decoration: InputDecoration(labelText: context.t('hot.zone'), border: const OutlineInputBorder()),
            items: [for (final z in ScheduleZones.all) DropdownMenuItem(value: z.id, child: Text(z.id))],
            onChanged: (v) => setS(s.copyWith(zoneId: v)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<HotRecurrenceKind>(
            initialValue: r.kind,
            decoration: InputDecoration(labelText: context.t('hot.recurrence'), border: const OutlineInputBorder()),
            items: [for (final k in HotRecurrenceKind.values) DropdownMenuItem(value: k, child: Text(context.t('hot.rec.${k.name}')))],
            onChanged: (v) => setR(r.copyWith(kind: v)),
          ),
          const SizedBox(height: 12),
          if (r.kind == HotRecurrenceKind.none) ...[
            _whenRow(context.t('hot.startAt'), s.startAt, () async {
              final v = await _pickWhen(s.startAt);
              if (v != null) setS(s.copyWith(startAt: v));
            }),
            Wrap(
              spacing: 6,
              children: [
                for (final m in const [1, 5, 10, 30])
                  ActionChip(label: Text(context.t('hot.startInMin', {'n': m})), onPressed: () => setS(s.copyWith(startAt: widget.repo.now().add(Duration(minutes: m))))),
              ],
            ),
            const SizedBox(height: 8),
            SaleebSegmented<bool>(
              segments: [
                SaleebSegment(value: true, label: context.t('hot.useDuration')),
                SaleebSegment(value: false, label: context.t('hot.useEnd')),
              ],
              selected: s.useDuration,
              onChanged: (v) => setS(s.copyWith(useDuration: v)),
            ),
            if (!s.useDuration)
              _whenRow(context.t('hot.endAt'), s.endAt, () async {
                final v = await _pickWhen(s.endAt ?? s.startAt);
                if (v != null) setS(s.copyWith(endAt: v));
              }),
          ] else ...[
            Text(context.t('hot.times'), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
            Wrap(
              spacing: 6,
              children: [
                for (final t in r.times) InputChip(label: Text(localizeDigits(t)), onDeleted: () => setR(r.copyWith(times: [...r.times]..remove(t)))),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: Text(context.t('hot.addTime')),
                  onPressed: () async {
                    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 20, minute: 0));
                    if (t == null) return;
                    final s2 = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                    if (!r.times.contains(s2)) setR(r.copyWith(times: [...r.times, s2]..sort()));
                  },
                ),
              ],
            ),
            if (r.kind == HotRecurrenceKind.weekdays) ...[
              const SizedBox(height: 8),
              Text(context.t('hot.weekdays'), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
              Wrap(
                spacing: 6,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(context.t('hot.wd.$d')),
                      selected: r.weekdays.contains(d),
                      onSelected: (on) => setR(r.copyWith(weekdays: on ? ([...r.weekdays, d]..sort()) : ([...r.weekdays]..remove(d)))),
                    ),
                ],
              ),
            ],
            if (r.kind == HotRecurrenceKind.dates) ...[
              const SizedBox(height: 8),
              Text(context.t('hot.dates'), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
              Wrap(
                spacing: 6,
                children: [
                  for (final d in r.dates) InputChip(label: Text(d), onDeleted: () => setR(r.copyWith(dates: [...r.dates]..remove(d)))),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: Text(context.t('hot.addDate')),
                    onPressed: () async {
                      final d = await _pickDate();
                      if (d != null && !r.dates.contains(d)) setR(r.copyWith(dates: [...r.dates, d]..sort()));
                    },
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _dateTile(context.t('hot.recFrom'), r.from, () async => setR(r.from == null ? r.copyWith(from: await _pickDate()) : r.copyWith(clearFrom: true)))),
                Expanded(child: _dateTile(context.t('hot.recTo'), r.to, () async => setR(r.to == null ? r.copyWith(to: await _pickDate()) : r.copyWith(clearTo: true)))),
              ],
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('hot.recPaused')), value: r.paused, onChanged: (v) => setR(r.copyWith(paused: v))),
          ],
          if (r.kind != HotRecurrenceKind.none || s.useDuration) ...[
            const SizedBox(height: 8),
            Text(context.t('hot.duration'), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
            Wrap(
              spacing: 6,
              children: [
                for (final p in presets)
                  ChoiceChip(
                    label: Text('${p.value} ${context.t('hot.unit.${p.unit.name}')}'),
                    selected: s.duration == p,
                    onSelected: (_) {
                      _ctl.remove('durV')?.dispose();
                      setS(s.copyWith(duration: p));
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _t('durV', '${s.duration.value}'),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: context.t('hot.customDuration'), border: const OutlineInputBorder()),
                    onChanged: (v) => _c = _c.copyWith(schedule: s.copyWith(duration: HotDuration(int.tryParse(v) ?? 0, s.duration.unit))),
                  ),
                ),
                SaleebSegmented<HotUnit>(
                  segments: [for (final u in HotUnit.values) SaleebSegment(value: u, label: context.t('hot.unit.${u.name}'))],
                  selected: s.duration.unit,
                  onChanged: (u) => setS(s.copyWith(duration: HotDuration(s.duration.value, u))),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(context.t('hot.scheduleHelp'), style: AppText.caption),
        ],
      ),
    );
  }

  Widget _whenRow(String label, DateTime? v, VoidCallback onTap) => ListTile(contentPadding: EdgeInsets.zero, title: Text(label), subtitle: Text(_wall(v)), trailing: const Icon(Icons.event), onTap: onTap);

  Widget _dateTile(String label, String? v, VoidCallback onTap) => ListTile(contentPadding: EdgeInsets.zero, title: Text(label, style: AppText.caption), subtitle: Text(v ?? context.t('hot.notSet')), trailing: Icon(v == null ? Icons.event : Icons.close, size: 18), onTap: onTap);

  // ---- audience / eligibility ---------------------------------------------

  Widget _audience(BuildContext context) {
    final a = _c.audience;
    final e = _c.eligibility;
    final lk = widget.lookups;
    Widget picks(String title, List<Option> opts, List<String> sel, ValueChanged<List<String>> on) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
        Wrap(
          spacing: 6,
          children: [
            for (final o in opts)
              FilterChip(label: Text(o.name), selected: sel.contains(o.id), onSelected: (x) => on(x ? [...sel, o.id] : ([...sel]..remove(o.id)))),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _locked('manage_audience', Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(a.everyone ? context.t('hot.everyoneHelp') : context.t('hot.targetedHelp'), style: AppText.caption),
            const SizedBox(height: 8),
            if (lk != null) picks(context.t('hot.grades'), lk.grades, a.gradeIds, (v) => _set(_c.copyWith(audience: a.copyWith(gradeIds: v)))),
            _field('uids', context.t('hot.userIds'), a.userIds.join(','), (v) => _c = _c.copyWith(audience: a.copyWith(userIds: _csv(v)))),
            _field('xuids', context.t('hot.excludeUserIds'), a.excludeUserIds.join(','), (v) => _c = _c.copyWith(audience: a.copyWith(excludeUserIds: _csv(v)))),
            const Divider(),
            _field('minPts', context.t('hot.minPoints'), '${e.minPoints}', (v) => _c = _c.copyWith(eligibility: e.copyWith(minPoints: int.tryParse(v) ?? 0)), kb: TextInputType.number),
            _field('xc', context.t('lw.extraCost'), _c.extraSpinCost?.toString() ?? '', (v) => _c = v.trim().isEmpty ? _c.copyWith(clearExtraCost: true) : _c.copyWith(extraSpinCost: int.tryParse(v)), kb: TextInputType.number),
            _field('mw', context.t('hot.maxWins'), e.maxWinsPerUser?.toString() ?? '', (v) => _c = _c.copyWith(eligibility: v.trim().isEmpty ? e.copyWith(clearMaxWins: true) : e.copyWith(maxWinsPerUser: int.tryParse(v))), kb: TextInputType.number),
            _field('cd', context.t('hot.cooldown'), '${e.cooldownMinutes}', (v) => _c = _c.copyWith(eligibility: e.copyWith(cooldownMinutes: int.tryParse(v) ?? 0)), kb: TextInputType.number),
          ],
        )),
      ],
    );
  }

  List<String> _csv(String v) => [for (final x in v.split(',')) if (x.trim().isNotEmpty) x.trim()];

  // ---- prizes ---------------------------------------------------------------

  Widget _prizes(BuildContext context) {
    final p = _c.prizes;
    return _locked(
      'manage_prizes',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SaleebSegmented<String>(
            segments: [
              SaleebSegment(value: 'normal', label: context.t('hot.prizes.normal')),
              SaleebSegment(value: 'campaign', label: context.t('hot.prizes.campaign')),
            ],
            selected: p.source,
            onChanged: (v) => _set(_c.copyWith(prizes: p.copyWith(source: v))),
          ),
          const SizedBox(height: 4),
          Text(context.t(p.source == 'normal' ? 'hot.prizes.normalHelp' : 'hot.prizes.campaignHelp'), style: AppText.caption),
          const SizedBox(height: 8),
          if (p.source == 'normal')
            DropdownButtonFormField<String>(
              initialValue: widget.baseWheels.any((w) => w.id == p.baseWheelId) ? p.baseWheelId : null,
              decoration: InputDecoration(labelText: context.t('hot.baseWheel'), border: const OutlineInputBorder()),
              items: [for (final w in widget.baseWheels) DropdownMenuItem(value: w.id, child: Text(context.isArabic ? w.nameAr : w.nameEn))],
              onChanged: (v) => _set(_c.copyWith(prizes: p.copyWith(baseWheelId: v))),
            )
          else ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final r = await showPrizeDialog(context, null);
                  if (r != null) _set(_c.copyWith(prizes: p.copyWith(prizes: [...p.prizes, r])));
                },
                icon: const Icon(Icons.add),
                label: Text(context.t('wheel.a.addPrize')),
              ),
            ),
            for (final (i, z) in p.prizes.indexed)
              ListTile(
                dense: true,
                leading: Icon(wheelIcon(z.icon)),
                title: Text(context.isArabic ? z.nameAr : z.nameEn),
                subtitle: Text('${context.t('wheel.a.weight')} ${z.weight} · ${z.quantity == null ? context.t('hot.unlimited') : '${context.t('hot.stock')} ${z.quantity}'}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final r = await showPrizeDialog(context, z);
                        if (r != null) _set(_c.copyWith(prizes: p.copyWith(prizes: [...p.prizes]..[i] = r)));
                      },
                    ),
                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _set(_c.copyWith(prizes: p.copyWith(prizes: [...p.prizes]..removeAt(i))))),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          _field('insAr', context.t('hot.instrAr'), p.instructionsAr, (v) => _c = _c.copyWith(prizes: p.copyWith(instructionsAr: v)), lines: 2),
          _field('insEn', context.t('hot.instrEn'), p.instructionsEn, (v) => _c = _c.copyWith(prizes: p.copyWith(instructionsEn: v)), lines: 2),
        ],
      ),
    );
  }

  // ---- look (with live preview) -------------------------------------------

  Widget _look(BuildContext context, HotLook look) {
    final a = _c.appearance;
    void setA(HotAppearance n) => _set(_c.copyWith(appearance: n));
    final seasons = context.read<SeasonCubit>().state.catalog.seasons;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          height: 190,
          decoration: BoxDecoration(color: AppColors.blush.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16)),
          alignment: Alignment.center,
          child: HotWheelBadge(appearance: a, look: look, badge: a.badgeText, label: _c.subtitle(context).isEmpty ? _c.title(context) : _c.subtitle(context), countdown: a.showCountdown ? const Text('04:59') : null),
        ),
        const SizedBox(height: 4),
        Text(context.t('hot.livePreview'), style: AppText.caption),
        _locked(
          'manage_appearance',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${context.t('hot.size')}: ${a.size.round()}'),
              Slider(min: 56, max: 160, value: a.size.clamp(56, 160), onChanged: (v) => setA(a.copyWith(size: v))),
              Text('${context.t('hot.speed')}: ${a.speed.toStringAsFixed(1)}x'),
              Slider(min: 0.5, max: 3, value: a.speed.clamp(0.5, 3), onChanged: (v) => setA(a.copyWith(speed: v))),
              Text('${context.t('hot.shadow')}: ${a.elevation.round()}'),
              Slider(min: 0, max: 24, value: a.elevation.clamp(0, 24), onChanged: (v) => setA(a.copyWith(elevation: v))),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<HotPosition>(
                      initialValue: a.position,
                      decoration: InputDecoration(labelText: context.t('hot.position'), border: const OutlineInputBorder()),
                      items: [for (final x in HotPosition.values) DropdownMenuItem(value: x, child: Text(context.t('hot.pos.${x.name}')))],
                      onChanged: (v) => setA(a.copyWith(position: v)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<HotAnimation>(
                      initialValue: a.animation,
                      decoration: InputDecoration(labelText: context.t('hot.animation'), border: const OutlineInputBorder()),
                      items: [for (final x in HotAnimation.values) DropdownMenuItem(value: x, child: Text(context.t('hot.anim.${x.name}')))],
                      onChanged: (v) => setA(a.copyWith(animation: v)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _field('ox', context.t('hot.offsetX'), '${a.offsetX.round()}', (v) => _c = _c.copyWith(appearance: a.copyWith(offsetX: double.tryParse(v) ?? 12)), kb: TextInputType.number)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('oy', context.t('hot.offsetY'), '${a.offsetY.round()}', (v) => _c = _c.copyWith(appearance: a.copyWith(offsetY: double.tryParse(v) ?? 16)), kb: TextInputType.number)),
                ],
              ),
              _field('badge', context.t('hot.badgeText'), a.badgeText, (v) => _set(_c.copyWith(appearance: a.copyWith(badgeText: v)))),
              HexColorField(label: context.t('hot.colBg'), value: a.backgroundColor, fallback: look.background, onChanged: (v) => setA(v == null ? a.copyWith(clearBackground: true) : a.copyWith(backgroundColor: v))),
              HexColorField(label: context.t('hot.colBorder'), value: a.borderColor, fallback: look.border, onChanged: (v) => setA(v == null ? a.copyWith(clearBorder: true) : a.copyWith(borderColor: v))),
              HexColorField(label: context.t('hot.colGlow'), value: a.glowColor, fallback: look.glow, onChanged: (v) => setA(v == null ? a.copyWith(clearGlow: true) : a.copyWith(glowColor: v))),
              HexColorField(label: context.t('hot.colIcon'), value: a.iconColor, fallback: look.icon, onChanged: (v) => setA(v == null ? a.copyWith(clearIconColor: true) : a.copyWith(iconColor: v))),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ref = await pickManagedImage(context, const MediaFieldSpec(feature: 'hot_campaign', category: MediaCategory.banners, allowAnimated: true));
                      if (ref != null && mounted) setA(a.copyWith(image: ref));
                    },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(context.t('hot.widgetImage')),
                  ),
                  if (a.image != null) IconButton(onPressed: () => setA(a.copyWith(clearImage: true)), icon: const Icon(Icons.close)),
                ],
              ),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('hot.showCountdown')), value: a.showCountdown, onChanged: (v) => setA(a.copyWith(showCountdown: v))),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('hot.showTeaser')), subtitle: Text(context.t('hot.showTeaserHelp')), value: a.showTeaser, onChanged: (v) => setA(a.copyWith(showTeaser: v))),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('hot.endNormal')), subtitle: Text(context.t('hot.endNormalHelp')), value: a.endBehavior == 'normal', onChanged: (v) => setA(a.copyWith(endBehavior: v ? 'normal' : 'hide'))),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: a.seasonMode == 'override' && seasons.any((s) => s.id == a.seasonId) ? a.seasonId : 'auto',
                decoration: InputDecoration(labelText: context.t('hot.season'), border: const OutlineInputBorder()),
                items: [
                  DropdownMenuItem(value: 'auto', child: Text(context.t('hot.seasonAuto'))),
                  for (final s in seasons) DropdownMenuItem(value: s.id, child: Text(context.isArabic ? s.nameAr : s.nameEn)),
                ],
                onChanged: (v) => setA(v == null || v == 'auto' ? a.copyWith(seasonMode: 'auto', clearSeason: true) : a.copyWith(seasonMode: 'override', seasonId: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---- notifications ------------------------------------------------------

  Widget _notify(BuildContext context) {
    final list = _c.notifications;
    void setN(int i, HotNotification n) => _set(_c.copyWith(notifications: [...list]..[i] = n));
    return _locked(
      'manage_notifications',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.t('hot.notifHelp'), style: AppText.caption),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _set(_c.copyWith(notifications: [...list, HotNotification(id: 'n${DateTime.now().microsecondsSinceEpoch}')])),
              icon: const Icon(Icons.add),
              label: Text(context.t('hot.addNotif')),
            ),
          ),
          for (final (i, n) in list.indexed)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<HotNotifyEvent>(
                            initialValue: n.event,
                            decoration: InputDecoration(labelText: context.t('hot.notifEvent'), border: const OutlineInputBorder()),
                            items: [for (final x in HotNotifyEvent.values) DropdownMenuItem(value: x, child: Text(context.t('hot.ev.${x.name}')))],
                            onChanged: (v) => setN(i, n.copyWith(event: v)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(width: 110, child: _field('no$i', context.t('hot.offsetMin'), '${n.offsetMinutes}', (v) => _c = _c.copyWith(notifications: [...list]..[i] = n.copyWith(offsetMinutes: int.tryParse(v) ?? 0)), kb: TextInputType.number)),
                        Switch(value: n.enabled, onChanged: (v) => setN(i, n.copyWith(enabled: v))),
                        IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _set(_c.copyWith(notifications: [...list]..removeAt(i)))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _field('nta$i', context.t('hot.f.titleAr'), n.titleAr, (v) => _c = _c.copyWith(notifications: [...list]..[i] = n.copyWith(titleAr: v))),
                    _field('nte$i', context.t('hot.f.titleEn'), n.titleEn, (v) => _c = _c.copyWith(notifications: [...list]..[i] = n.copyWith(titleEn: v))),
                    _field('nba$i', context.t('hot.bodyAr'), n.bodyAr, (v) => _c = _c.copyWith(notifications: [...list]..[i] = n.copyWith(bodyAr: v))),
                    _field('nbe$i', context.t('hot.bodyEn'), n.bodyEn, (v) => _c = _c.copyWith(notifications: [...list]..[i] = n.copyWith(bodyEn: v))),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
