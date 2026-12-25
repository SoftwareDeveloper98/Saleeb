import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/home_config/domain/home_routes.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_dialog.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Admin: manage the in-app (after-login) onboarding campaigns. Independent
/// from the first-install onboarding page; both use the same permission
/// system with their own module (`onboarding_internal`).
class DashToursPage extends StatefulWidget {
  const DashToursPage({super.key, required this.familyId});

  /// The family whose introduction is edited. Every repository call is scoped to it.
  final String familyId;

  @override
  State<DashToursPage> createState() => _DashToursPageState();
}

class _DashToursPageState extends State<DashToursPage> {
  final _repo = sl<InternalOnboardingRepository>();
  final _authz = sl<AuthorizationService>();
  final _access = sl<FamilyContentAccess>();
  TourConfig? _cfg;
  Map<String, TourStats> _stats = const {};
  bool _changes = false;
  bool _busy = false;
  Failure? _loadErr;
  List<ManagedUser> _users = const [];
  List<TourGroupOption> _groups = const [];

  bool _can(String a) => _access.can(context.me, introModule, a, widget.familyId);

  @override
  void initState() {
    super.initState();
    _authz.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _authz.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final me = context.me;
    final r = await _repo.draft(me, widget.familyId);
    final st = await _repo.stats(me, widget.familyId);
    final u = await sl<UserAdminRepository>().list(me);
    final g = await _repo.targetableGroups(me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _cfg = r.valueOrNull?.config;
      _changes = r.valueOrNull?.hasChanges ?? false;
      _loadErr = r.failureOrNull;
      _stats = st.valueOrNull ?? const {};
      _users = [for (final x in u.valueOrNull ?? const <ManagedUser>[]) if (x.familyId == widget.familyId) x];
      _groups = g.valueOrNull ?? const [];
    });
  }

  Future<void> _apply(TourConfig next) async {
    final before = _cfg;
    setState(() {
      _cfg = next;
      _busy = true;
    });
    final r = await _repo.saveDraft(context.me, widget.familyId, next);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() {
        _cfg = before;
        _busy = false;
      });
      await AppDialogs.failure(context, f);
      return;
    }
    final d = await _repo.draft(context.me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _changes = d.valueOrNull?.hasChanges ?? true;
    });
  }

  Future<void> _run(Future<dynamic> Function() f, {String? ok}) async {
    final res = await f();
    if (!mounted) return;
    final fail = (res as dynamic).failureOrNull;
    if (fail != null) {
      await AppDialogs.failure(context, fail);
      return;
    }
    await _load();
    if (ok != null && mounted) await AppDialogs.success(context, message: context.t(ok));
  }

  Future<void> _publish() async {
    if (await AppDialogs.confirm(context, message: context.t('tour.publishConfirm'), confirmLabel: context.t('home.publish')) && mounted) {
      await _run(() => _repo.publish(context.me, widget.familyId), ok: 'tour.published');
    }
  }

  Future<void> _discard() async {
    if (await AppDialogs.confirm(context, destructive: true, message: context.t('home.discardConfirm')) && mounted) await _run(() => _repo.discardDraft(context.me, widget.familyId));
  }

  Future<void> _reset() async {
    if (await AppDialogs.confirm(context, destructive: true, message: context.t('home.resetConfirm')) && mounted) await _run(() => _repo.resetToDefault(context.me, widget.familyId));
  }

  Future<void> _edit([TourCampaign? c]) async {
    final cfg = _cfg!;
    final fresh = c ?? TourCampaign(id: cfg.newCampaignId(), nameEn: 'New campaign', nameAr: 'حملة جديدة', slides: [TourSlide(id: 's1')]);
    final saved = await showDialog<TourCampaign>(
      context: context,
      builder: (_) => _CampaignEditor(campaign: fresh, isNew: c == null, users: _users, groups: _groups, canSchedule: _can('schedule'), canTarget: _can('target_audience'), canSeasonal: _can('manage_seasonal_content'), canUpload: _can('upload_assets')),
    );
    if (saved != null && mounted) await _apply(cfg.withCampaign(saved));
  }

  Future<void> _delete(TourCampaign c) async {
    if (await AppDialogs.confirm(context, destructive: true, message: context.t('tour.deleteConfirm'), confirmLabel: context.t('common.delete')) && mounted) await _apply(_cfg!.withoutCampaign(c.id));
  }

  Future<void> _showAgain(TourCampaign c) async {
    if (await AppDialogs.confirm(context, message: context.t('tour.showAgainConfirm')) && mounted) await _apply(_cfg!.withCampaign(c.copyWith(revision: c.revision + 1)));
  }

  Future<void> _preview(TourCampaign c) async {
    await showDialog<void>(context: context, builder: (_) => _PreviewPicker(campaign: c, config: _cfg!));
  }

  String _audience(BuildContext context, TourCampaign c) {
    if (c.targetsEveryone) return context.t('tour.everyone');
    return [
      if (c.roles.isNotEmpty) c.roles.map((r) => context.t('role.$r')).join(context.t('common.listSeparator')),
      if (c.groupIds.isNotEmpty) '${context.t('tour.groups')}: ${c.groupIds.length}',
      if (c.userIds.isNotEmpty) '${context.t('tour.users')}: ${c.userIds.length}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    if (_loadErr != null) return Center(child: Text(context.t(_loadErr is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg')));
    final cfg = _cfg;
    if (cfg == null) return const SkeletonScreen();
    final seasons = context.watch<SeasonCubit>().state.catalog.seasons;
    final canEdit = _can('edit');
    return ListView(
      children: [
        Text(context.t('dash.m.tours'), style: AppText.h1),
        Text(context.t('tour.hint'), style: AppText.bodyMuted),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (_can('create')) PrimaryButton(label: context.t('tour.new'), icon: Icons.add, dense: true, onPressed: _busy ? null : _edit),
            if (_can('publish')) SecondaryButton(label: context.t('home.publish'), icon: Icons.publish, onPressed: _busy || !_changes ? null : _publish),
            if (canEdit) SecondaryButton(label: context.t('home.discard'), icon: Icons.undo, onPressed: _busy || !_changes ? null : _discard),
            if (canEdit) SecondaryButton(label: context.t('home.reset'), icon: Icons.restore, onPressed: _busy ? null : _reset),
            if (_changes) Pill(context.t('home.unpublished'), color: AppColors.warning),
          ],
        ),
        const SizedBox(height: 12),
        if (_can('manage_seasonal_content'))
          Panel(
            title: context.t('tour.seasonal'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('tour.seasonalOn')), value: cfg.seasonalEnabled, onChanged: (v) => _apply(cfg.copyWith(seasonalEnabled: v))),
                DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: cfg.forcedSeasonId,
                  decoration: InputDecoration(labelText: context.t('tour.forceSeason'), helperText: context.t('tour.forceSeasonHint')),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(context.t('tour.autoSeason'))),
                    for (final s in seasons) DropdownMenuItem<String?>(value: s.id, child: Text(context.isArabic ? s.nameAr : s.nameEn, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => _apply(cfg.copyWith(forcedSeasonId: v)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (cfg.campaigns.isEmpty)
          Panel(title: context.t('tour.campaigns'), child: Text(context.t('tour.empty')))
        else
          for (final c in cfg.campaigns)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                title: c.name(context.isArabic),
                action: canEdit ? Switch(value: c.enabled, onChanged: _busy ? null : (v) => _apply(cfg.withCampaign(c.copyWith(enabled: v)))) : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(context.t('tour.trigger.${c.trigger.name}')),
                        Pill(context.t('tour.freq.${c.frequency.name}')),
                        Pill('${context.t('tour.priority')}: ${c.priority}'),
                        Pill('${context.t('tour.slides')}: ${c.slides.length}'),
                        if (c.seasonal.isNotEmpty) Pill(context.t('tour.hasSeasonal'), color: AppColors.gold),
                        if (c.startsAt != null || c.endsAt != null) Pill(context.t('tour.scheduled'), color: AppColors.slate),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('${context.t('tour.audience')}: ${_audience(context, c)}', style: AppText.caption),
                    Text(
                      '${context.t('tour.stats')}: ${context.t('tour.shown')} ${_stats[c.id]?.shown ?? 0} · ${context.t('tour.completed')} ${_stats[c.id]?.completed ?? 0} · ${context.t('tour.skipped')} ${_stats[c.id]?.skipped ?? 0}',
                      style: AppText.caption,
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        TextButton.icon(onPressed: () => _preview(c), icon: const Icon(Icons.play_circle_outline, size: 18), label: Text(context.t('tour.preview'))),
                        if (canEdit) TextButton.icon(onPressed: _busy ? null : () => _edit(c), icon: const Icon(Icons.edit_outlined, size: 18), label: Text(context.t('common.edit'))),
                        if (canEdit) TextButton.icon(onPressed: _busy ? null : () => _showAgain(c), icon: const Icon(Icons.replay, size: 18), label: Text(context.t('tour.showAgain'))),
                        if (_can('delete')) TextButton.icon(onPressed: _busy ? null : () => _delete(c), icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger), label: Text(context.t('common.delete'))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _PreviewPicker extends StatefulWidget {
  const _PreviewPicker({required this.campaign, required this.config});

  final TourCampaign campaign;
  final TourConfig config;

  @override
  State<_PreviewPicker> createState() => _PreviewPickerState();
}

class _PreviewPickerState extends State<_PreviewPicker> {
  String? _season;
  bool _ar = true;

  @override
  Widget build(BuildContext context) {
    final seasons = context.read<SeasonCubit>().state.catalog.seasons;
    return AlertDialog(
      title: Text(context.t('tour.preview')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: _season,
            decoration: InputDecoration(labelText: context.t('tour.previewSeason')),
            items: [
              DropdownMenuItem<String?>(value: null, child: Text(context.t('tour.defaultContent'))),
              for (final s in seasons) DropdownMenuItem<String?>(value: s.id, child: Text(context.isArabic ? s.nameAr : s.nameEn, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _season = v),
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: true, label: Text('العربية')), ButtonSegment(value: false, label: Text('English'))],
            selected: {_ar},
            onSelectionChanged: (s) => setState(() => _ar = s.first),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.close'))),
        TextButton(
          onPressed: () async {
            final slides = widget.campaign.slidesFor(_season, seasonalOn: widget.config.seasonalEnabled);
            if (slides.isEmpty) return;
            await showTourDialog(context, plan: TourPlan(campaign: widget.campaign, slides: slides, seasonId: _season), arabic: _ar);
          },
          child: Text(context.t('tour.play')),
        ),
      ],
    );
  }
}

class _CampaignEditor extends StatefulWidget {
  const _CampaignEditor({
    required this.campaign,
    required this.isNew,
    required this.users,
    required this.groups,
    required this.canSchedule,
    required this.canTarget,
    required this.canSeasonal,
    required this.canUpload,
  });

  final TourCampaign campaign;
  final bool isNew;
  final List<ManagedUser> users;
  final List<TourGroupOption> groups;
  final bool canSchedule;
  final bool canTarget;
  final bool canSeasonal;
  final bool canUpload;

  @override
  State<_CampaignEditor> createState() => _CampaignEditorState();
}

class _CampaignEditorState extends State<_CampaignEditor> {
  late TourCampaign _c = widget.campaign;
  late final _nameAr = TextEditingController(text: _c.nameAr);
  late final _nameEn = TextEditingController(text: _c.nameEn);
  late final _priority = TextEditingController(text: '${_c.priority}');
  late final _interval = TextEditingController(text: '${_c.intervalDays}');
  late final _route = TextEditingController(text: _c.featureRoute ?? '');
  String? _addUser;

  @override
  void dispose() {
    for (final c in [_nameAr, _nameEn, _priority, _interval, _route]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(bool start) async {
    final cur = start ? _c.startsAt : _c.endsAt;
    final d = await showDatePicker(context: context, initialDate: cur ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d == null) return;
    setState(() => _c = start ? _c.copyWith(startsAt: DateTime(d.year, d.month, d.day)) : _c.copyWith(endsAt: DateTime(d.year, d.month, d.day, 23, 59)));
  }

  TourCampaign _collect() => _c.copyWith(
    nameAr: _nameAr.text,
    nameEn: _nameEn.text,
    priority: int.tryParse(_priority.text.trim()) ?? 0,
    intervalDays: (int.tryParse(_interval.text.trim()) ?? 7).clamp(1, 365),
    featureRoute: _c.trigger == TourTrigger.featureOpen ? (_route.text.trim().isEmpty ? null : _route.text.trim()) : null,
  );

  @override
  Widget build(BuildContext context) {
    final seasons = context.read<SeasonCubit>().state.catalog.seasons;
    final chosenUsers = [for (final id in _c.userIds) widget.users.where((u) => u.id == id).firstOrNull].whereType<ManagedUser>().toList();
    final addable = [for (final u in widget.users) if (!_c.userIds.contains(u.id)) u];
    final dateLabel = MaterialLocalizations.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
        child: Column(
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 4), child: Row(children: [Expanded(child: Text(context.t(widget.isNew ? 'tour.new' : 'tour.edit'), style: AppText.h2))])),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextField(controller: _nameAr, decoration: InputDecoration(labelText: context.t('tour.nameAr'))),
                  TextField(controller: _nameEn, decoration: InputDecoration(labelText: context.t('tour.nameEn'))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _priority, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('tour.priority'), helperText: context.t('tour.priorityHint')))),
                      const SizedBox(width: 12),
                      Expanded(child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('tour.enabled')), value: _c.enabled, onChanged: (v) => setState(() => _c = _c.copyWith(enabled: v)))),
                    ],
                  ),
                  if (widget.canSchedule) ...[
                    const Divider(height: 28),
                    Text(context.t('tour.display'), style: AppText.h3),
                    DropdownButtonFormField<TourTrigger>(
                      isExpanded: true,
                      initialValue: _c.trigger,
                      decoration: InputDecoration(labelText: context.t('tour.triggerLabel')),
                      items: [for (final t in TourTrigger.values) DropdownMenuItem(value: t, child: Text(context.t('tour.trigger.${t.name}'), overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _c = _c.copyWith(trigger: v)),
                    ),
                    if (_c.trigger == TourTrigger.featureOpen)
                      TextField(controller: _route, decoration: InputDecoration(labelText: context.t('tour.featureRoute'), helperText: '/shared/events')),
                    DropdownButtonFormField<TourFrequency>(
                      isExpanded: true,
                      initialValue: _c.frequency,
                      decoration: InputDecoration(labelText: context.t('tour.freqLabel')),
                      items: [for (final t in TourFrequency.values) DropdownMenuItem(value: t, child: Text(context.t('tour.freq.${t.name}'), overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _c = _c.copyWith(frequency: v)),
                    ),
                    if (_c.frequency == TourFrequency.interval) TextField(controller: _interval, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('tour.intervalDays'))),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(onPressed: () => _pickDate(true), icon: const Icon(Icons.event_available), label: Text('${context.t('tour.startsAt')}: ${_c.startsAt == null ? '—' : dateLabel.formatMediumDate(_c.startsAt!)}')),
                        if (_c.startsAt != null) IconButton(onPressed: () => setState(() => _c = _c.copyWith(startsAt: null)), icon: const Icon(Icons.clear)),
                        OutlinedButton.icon(onPressed: () => _pickDate(false), icon: const Icon(Icons.event_busy), label: Text('${context.t('tour.endsAt')}: ${_c.endsAt == null ? '—' : dateLabel.formatMediumDate(_c.endsAt!)}')),
                        if (_c.endsAt != null) IconButton(onPressed: () => setState(() => _c = _c.copyWith(endsAt: null)), icon: const Icon(Icons.clear)),
                      ],
                    ),
                  ],
                  if (widget.canTarget) ...[
                    const Divider(height: 28),
                    Text(context.t('tour.audience'), style: AppText.h3),
                    Text(context.t('tour.audienceHint'), style: AppText.caption),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final r in UserRole.values)
                          FilterChip(
                            label: Text(context.t(r.labelKey)),
                            selected: _c.roles.contains(r.id),
                            onSelected: (on) => setState(() => _c = _c.copyWith(roles: on ? [..._c.roles, r.id] : [..._c.roles]..remove(r.id))),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final g in widget.groups)
                          FilterChip(label: Text(g.name), selected: _c.groupIds.contains(g.id), onSelected: (on) => setState(() => _c = _c.copyWith(groupIds: on ? [..._c.groupIds, g.id] : [..._c.groupIds]..remove(g.id)))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _addUser,
                            decoration: InputDecoration(labelText: context.t('tour.addUser')),
                            items: [for (final u in addable) DropdownMenuItem(value: u.id, child: Text('${u.fullName} · ${context.t(u.role.labelKey)}', overflow: TextOverflow.ellipsis))],
                            onChanged: (v) => setState(() => _addUser = v),
                          ),
                        ),
                        IconButton(onPressed: _addUser == null ? null : () => setState(() {
                          _c = _c.copyWith(userIds: [..._c.userIds, _addUser!]);
                          _addUser = null;
                        }), icon: const Icon(Icons.person_add_alt_1)),
                      ],
                    ),
                    Wrap(spacing: 6, children: [for (final u in chosenUsers) InputChip(label: Text(u.fullName), onDeleted: () => setState(() => _c = _c.copyWith(userIds: [..._c.userIds]..remove(u.id))))]),
                  ],
                  const Divider(height: 28),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('tour.canSkip')), value: _c.canSkip, onChanged: (v) => setState(() => _c = _c.copyWith(canSkip: v))),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('tour.canReplay')), value: _c.canReplay, onChanged: (v) => setState(() => _c = _c.copyWith(canReplay: v))),
                  const Divider(height: 28),
                  Text(context.t('tour.slidesTitle'), style: AppText.h3),
                  _SlidesEditor(slides: _c.slides, canUpload: widget.canUpload, onChanged: (s) => setState(() => _c = _c.copyWith(slides: s))),
                  if (widget.canSeasonal) ...[
                    const Divider(height: 28),
                    Text(context.t('tour.seasonal'), style: AppText.h3),
                    Text(context.t('tour.seasonalHint'), style: AppText.caption),
                    for (final s in seasons)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(context.isArabic ? s.nameAr : s.nameEn),
                        subtitle: Text(context.t(_c.seasonal[s.id] == null ? 'tour.noOverride' : (_c.seasonal[s.id]!.enabled ? 'tour.overrideOn' : 'tour.overrideOff')), style: AppText.caption),
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(context.t('tour.useOverride')),
                            value: _c.seasonal[s.id]?.enabled ?? false,
                            onChanged: (v) => setState(() => _c = _c.copyWith(seasonal: {..._c.seasonal, s.id: SeasonalSlides(enabled: v, slides: _c.seasonal[s.id]?.slides ?? const [])})),
                          ),
                          _SlidesEditor(
                            slides: _c.seasonal[s.id]?.slides ?? const [],
                            canUpload: widget.canUpload,
                            onChanged: (sl) => setState(() => _c = _c.copyWith(seasonal: {..._c.seasonal, s.id: SeasonalSlides(enabled: _c.seasonal[s.id]?.enabled ?? true, slides: sl)})),
                          ),
                          if (_c.seasonal[s.id] != null) TextButton(onPressed: () => setState(() => _c = _c.copyWith(seasonal: {..._c.seasonal}..remove(s.id))), child: Text(context.t('tour.removeOverride'))),
                        ],
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
                  TextButton(onPressed: () => Navigator.pop(context, _collect()), child: Text(context.t('common.save'))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlidesEditor extends StatelessWidget {
  const _SlidesEditor({required this.slides, required this.onChanged, required this.canUpload});

  final List<TourSlide> slides;
  final ValueChanged<List<TourSlide>> onChanged;
  final bool canUpload;

  String _newId() {
    var n = slides.length + 1;
    while (slides.any((s) => s.id == 's$n')) {
      n++;
    }
    return 's$n';
  }

  Future<void> _edit(BuildContext context, [int? i]) async {
    final slide = i == null ? TourSlide(id: _newId()) : slides[i];
    final saved = await showDialog<TourSlide>(context: context, builder: (_) => _SlideDialog(slide: slide, canUpload: canUpload));
    if (saved == null) return;
    final l = [...slides];
    i == null ? l.add(saved) : l[i] = saved;
    onChanged(l);
  }

  void _move(int i, int d) {
    final j = i + d;
    if (j < 0 || j >= slides.length) return;
    final l = [...slides];
    final t = l.removeAt(i);
    l.insert(j, t);
    onChanged(l);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (i, s) in slides.indexed)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
          title: Text(s.title(context.isArabic).isEmpty ? context.t('tour.untitled') : s.title(context.isArabic), overflow: TextOverflow.ellipsis),
          trailing: Wrap(
            children: [
              IconButton(onPressed: i == 0 ? null : () => _move(i, -1), icon: const Icon(Icons.arrow_upward, size: 18)),
              IconButton(onPressed: i == slides.length - 1 ? null : () => _move(i, 1), icon: const Icon(Icons.arrow_downward, size: 18)),
              IconButton(onPressed: () => _edit(context, i), icon: const Icon(Icons.edit_outlined, size: 18)),
              IconButton(onPressed: () => onChanged([...slides]..removeAt(i)), icon: const Icon(Icons.delete_outline, size: 18)),
            ],
          ),
        ),
      TextButton.icon(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: Text(context.t('tour.addSlide'))),
    ],
  );
}

class _SlideDialog extends StatefulWidget {
  const _SlideDialog({required this.slide, required this.canUpload});

  final TourSlide slide;
  final bool canUpload;

  @override
  State<_SlideDialog> createState() => _SlideDialogState();
}

class _SlideDialogState extends State<_SlideDialog> {
  late TourSlide _s = widget.slide;
  late final _tAr = TextEditingController(text: _s.titleAr);
  late final _tEn = TextEditingController(text: _s.titleEn);
  late final _bAr = TextEditingController(text: _s.bodyAr);
  late final _bEn = TextEditingController(text: _s.bodyEn);
  late final _route = TextEditingController(text: _s.actionRoute ?? '');
  late final _lAr = TextEditingController(text: _s.actionLabelAr);
  late final _lEn = TextEditingController(text: _s.actionLabelEn);
  String? _err;

  @override
  void dispose() {
    for (final c in [_tAr, _tEn, _bAr, _bEn, _route, _lAr, _lEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final ref = await pickManagedImage(context, const MediaFieldSpec(feature: 'onboarding.tour', category: MediaCategory.home, aspect: 1.5));
    if (ref != null && mounted) setState(() => _s = _s.copyWith(image: ref));
  }

  void _save() {
    final r = _route.text.trim();
    if (r.isNotEmpty && !homeRouteValid(r)) {
      setState(() => _err = context.t('tour.err.route'));
      return;
    }
    Navigator.pop(
      context,
      _s.copyWith(titleAr: _tAr.text, titleEn: _tEn.text, bodyAr: _bAr.text, bodyEn: _bEn.text, actionRoute: r.isEmpty ? null : r, actionLabelAr: _lAr.text, actionLabelEn: _lEn.text),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t('tour.slideTitle')),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _tAr, decoration: InputDecoration(labelText: context.t('tour.titleAr'))),
            TextField(controller: _tEn, decoration: InputDecoration(labelText: context.t('tour.titleEn'))),
            TextField(controller: _bAr, maxLines: 3, decoration: InputDecoration(labelText: context.t('tour.bodyAr'))),
            TextField(controller: _bEn, maxLines: 3, decoration: InputDecoration(labelText: context.t('tour.bodyEn'))),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _s.icon,
              decoration: InputDecoration(labelText: context.t('tour.icon')),
              items: [
                DropdownMenuItem<String?>(value: null, child: Text(context.t('tour.noIcon'))),
                for (final e in homeIcons.entries) DropdownMenuItem<String?>(value: e.key, child: Row(children: [Icon(e.value, size: 18), const SizedBox(width: 8), Expanded(child: Text(e.key, overflow: TextOverflow.ellipsis))])),
              ],
              onChanged: (v) => setState(() => _s = _s.copyWith(icon: v)),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _s.animation,
              decoration: InputDecoration(labelText: context.t('tour.animation')),
              items: [for (final a in const ['fade', 'slide', 'scale', 'none']) DropdownMenuItem(value: a, child: Text(context.t('tour.anim.$a')))],
              onChanged: (v) => setState(() => _s = _s.copyWith(animation: v)),
            ),
            const SizedBox(height: 8),
            if (widget.canUpload)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.image_outlined), label: Text(context.t(_s.image == null ? 'evm.addImage' : 'evm.changeImage'))),
                  if (_s.image != null) TextButton(onPressed: () => setState(() => _s = _s.copyWith(image: null)), child: Text(context.t('evm.removeImage'))),
                ],
              ),
            if (_s.image != null) Padding(padding: const EdgeInsets.only(top: 8), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(_s.image!, height: 100, width: 180))),
            TextField(controller: _route, decoration: InputDecoration(labelText: context.t('tour.actionRoute'), helperText: context.t('tour.actionRouteHint'), errorText: _err)),
            TextField(controller: _lAr, decoration: InputDecoration(labelText: context.t('tour.actionLabelAr'))),
            TextField(controller: _lEn, decoration: InputDecoration(labelText: context.t('tour.actionLabelEn'))),
          ],
        ),
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))), TextButton(onPressed: _save, child: Text(context.t('common.save')))],
  );
}
