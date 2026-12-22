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
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/hex_color_field.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';
import 'package:saleeb_app/features/onboarding/presentation/onboarding_flow.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Admin: manage the onboarding pages, their look, seasonal overrides, and
/// preview / publish the result.
class DashOnboardingPage extends StatefulWidget {
  const DashOnboardingPage({super.key});

  @override
  State<DashOnboardingPage> createState() => _DashOnboardingPageState();
}

class _DashOnboardingPageState extends State<DashOnboardingPage> {
  final _repo = sl<OnboardingRepository>();
  OnboardingConfig? _cfg;
  bool _changes = false;
  bool _busy = false;
  Failure? _loadErr;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _repo.draft(context.me);
    if (!mounted) return;
    setState(() {
      _cfg = r.valueOrNull?.config;
      _changes = r.valueOrNull?.hasChanges ?? false;
      _loadErr = r.failureOrNull;
    });
  }

  Future<void> _apply(OnboardingConfig next) async {
    final before = _cfg;
    setState(() {
      _cfg = next;
      _busy = true;
    });
    final r = await _repo.saveDraft(context.me, next);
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
    final d = await _repo.draft(context.me);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _changes = d.valueOrNull?.hasChanges ?? true;
    });
  }

  Future<void> _publish() async {
    if (!await AppDialogs.confirm(context, message: context.t('onb.publishConfirm'), confirmLabel: context.t('home.publish'))) return;
    if (!mounted) return;
    final f = (await _repo.publish(context.me)).failureOrNull;
    if (!mounted) return;
    if (f != null) return AppDialogs.failure(context, f);
    await _load();
    if (!mounted) return;
    await AppDialogs.success(context, message: context.t('onb.published'));
  }

  Future<void> _discard() async {
    if (!await AppDialogs.confirm(context, destructive: true, message: context.t('home.discardConfirm'))) return;
    if (!mounted) return;
    final f = (await _repo.discardDraft(context.me)).failureOrNull;
    if (!mounted) return;
    if (f != null) return AppDialogs.failure(context, f);
    await _load();
  }

  Future<void> _reset() async {
    if (!await AppDialogs.confirm(context, destructive: true, message: context.t('home.resetConfirm'))) return;
    if (!mounted) return;
    final f = (await _repo.resetToDefault(context.me)).failureOrNull;
    if (!mounted) return;
    if (f != null) return AppDialogs.failure(context, f);
    await _load();
  }

  Future<void> _showAgain() async {
    if (!await AppDialogs.confirm(context, message: context.t('onb.showAgainConfirm'))) return;
    if (mounted) await _apply(_cfg!.copyWith(revision: _cfg!.revision + 1));
  }

  Future<void> _editPage([OnboardingPageConfig? page]) async {
    final cfg = _cfg!;
    final fresh = page ?? OnboardingPageConfig(id: cfg.newPageId());
    final saved = await showDialog<OnboardingPageConfig>(context: context, builder: (_) => _PageDialog(page: fresh, isNew: page == null));
    if (saved == null || !mounted) return;
    await _apply(page == null ? cfg.copyWith(pages: [...cfg.pages, saved]) : cfg.withPage(saved));
  }

  Future<void> _deletePage(OnboardingPageConfig p) async {
    if (!await AppDialogs.confirm(context, destructive: true, message: context.t('onb.deletePageConfirm'), confirmLabel: context.t('common.delete'))) return;
    if (mounted) await _apply(_cfg!.removePage(p.id));
  }

  Future<void> _editLabels() async {
    final saved = await showDialog<OnboardingSettings>(context: context, builder: (_) => _LabelsDialog(settings: _cfg!.settings));
    if (saved != null && mounted) await _apply(_cfg!.copyWith(settings: saved));
  }

  Future<void> _editSeason(SeasonDefinition s) async {
    final cfg = _cfg!;
    final saved = await showDialog<SeasonOnboarding>(context: context, builder: (_) => _SeasonDialog(season: s, base: cfg.pages, current: cfg.seasonal[s.id] ?? const SeasonOnboarding()));
    if (saved != null && mounted) await _apply(cfg.copyWith(seasonal: {...cfg.seasonal, s.id: saved}));
  }

  void _preview({String? seasonId}) => showDialog<void>(context: context, builder: (_) => _PreviewDialog(config: _cfg!, initialSeason: seasonId));

  @override
  Widget build(BuildContext context) {
    final cfg = _cfg;
    if (cfg == null) {
      if (_loadErr == null) return const SkeletonScreen();
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(AppDialogs.failureMessage(context, _loadErr!)), const SizedBox(height: 10), PrimaryButton(label: context.t('common.retry'), onPressed: _load)]));
    }
    final ar = context.isArabic;
    final seasons = context.watch<SeasonCubit>().state.catalog.seasons;
    return ListView(
      children: [
        Text(context.t('dash.m.onboarding'), style: AppText.h1),
        Text(context.t('onb.hint'), style: AppText.bodyMuted),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Pill(context.t(_changes ? 'home.unpublished' : 'home.upToDate'), color: _changes ? AppColors.gold : AppColors.success),
            PrimaryButton(label: context.t('home.publish'), icon: Icons.cloud_upload_outlined, dense: true, onPressed: _changes && !_busy ? _publish : null),
            SecondaryButton(label: context.t('home.preview'), icon: Icons.visibility_outlined, onPressed: () => _preview()),
            SecondaryButton(label: context.t('onb.addPage'), icon: Icons.add_rounded, onPressed: () => _editPage()),
            if (_changes) SecondaryButton(label: context.t('home.discard'), icon: Icons.undo_rounded, onPressed: _discard),
            SecondaryButton(label: context.t('home.reset'), icon: Icons.restore_rounded, onPressed: _reset),
            SecondaryButton(label: context.t('onb.showAgain'), icon: Icons.replay_rounded, onPressed: _showAgain),
          ],
        ),
        const SizedBox(height: 14),
        Panel(
          title: context.t('onb.settings'),
          action: TextButton(onPressed: _editLabels, child: Text(context.t('onb.labels'))),
          child: Column(
            children: [
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('onb.skipVisible')), value: cfg.settings.skipVisible, onChanged: (v) => _apply(cfg.copyWith(settings: cfg.settings.copyWith(skipVisible: v)))),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('onb.showPrevious')), value: cfg.settings.showPrevious, onChanged: (v) => _apply(cfg.copyWith(settings: cfg.settings.copyWith(showPrevious: v)))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          title: '${context.t('onb.pages')} (${cfg.pages.length})',
          padding: const EdgeInsets.all(8),
          child: cfg.pages.isEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: Text(context.t('onb.noPages'), style: AppText.bodyMuted))
              : ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: cfg.pages.length,
                  onReorder: (a, b) => _apply(cfg.movePage(a, b > a ? b - 1 : b)),
                  itemBuilder: (context, i) {
                    final p = cfg.pages[i];
                    return Container(
                      key: ValueKey(p.id),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(color: p.enabled ? AppColors.white : AppColors.lavender.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.lavender)),
                      child: ListTile(
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_indicator_rounded)),
                            const SizedBox(width: 8),
                            ClipRRect(borderRadius: BorderRadius.circular(8), child: p.image == null ? Container(width: 48, height: 36, color: AppColors.lavender, child: const Icon(Icons.image_outlined, size: 18)) : AppImage(p.image!, width: 48, height: 36)),
                          ],
                        ),
                        title: Text(p.title(ar).isEmpty ? p.id : p.title(ar), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${context.t('onb.layout.${p.layout}')} · ${context.t('dash.dlg.anim.${p.animation}')}', maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            IconButton(tooltip: context.t('home.moveUp'), icon: const Icon(Icons.arrow_upward_rounded, size: 20), onPressed: i == 0 ? null : () => _apply(cfg.movePage(i, i - 1))),
                            IconButton(tooltip: context.t('home.moveDown'), icon: const Icon(Icons.arrow_downward_rounded, size: 20), onPressed: i == cfg.pages.length - 1 ? null : () => _apply(cfg.movePage(i, i + 1))),
                            Switch(value: p.enabled, onChanged: (v) => _apply(cfg.withPage(p.copyWith(enabled: v)))),
                            IconButton(tooltip: context.t('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _editPage(p)),
                            IconButton(tooltip: context.t('common.delete'), icon: const Icon(Icons.delete_outline), onPressed: () => _deletePage(p)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 12),
        Panel(
          title: context.t('onb.seasonal'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('onb.seasonalOn')), subtitle: Text(context.t('onb.seasonalHint')), value: cfg.seasonalEnabled, onChanged: (v) => _apply(cfg.copyWith(seasonalEnabled: v))),
              for (final s in seasons)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ar ? s.nameAr : s.nameEn),
                  subtitle: Text(cfg.seasonal[s.id] == null ? context.t('onb.noOverride') : context.t('onb.overrideCount', {'n': '${cfg.seasonal[s.id]!.patches.length}'})),
                  trailing: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (cfg.seasonal[s.id] != null) Switch(value: cfg.seasonal[s.id]!.enabled, onChanged: cfg.seasonalEnabled ? (v) => _apply(cfg.copyWith(seasonal: {...cfg.seasonal, s.id: SeasonOnboarding(enabled: v, patches: cfg.seasonal[s.id]!.patches)})) : null),
                      IconButton(tooltip: context.t('home.preview'), icon: const Icon(Icons.visibility_outlined), onPressed: () => _preview(seasonId: s.id)),
                      IconButton(tooltip: context.t('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _editSeason(s)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ───────────────────────────── preview ─────────────────────────────

class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({required this.config, this.initialSeason});

  final OnboardingConfig config;
  final String? initialSeason;

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  late String? _season = widget.initialSeason;
  bool _auto = false;
  late bool _ar = context.isArabic;

  @override
  void initState() {
    super.initState();
    _auto = widget.initialSeason == null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SeasonCubit>().state;
    final seasons = state.catalog.seasons;
    final sid = _auto ? state.season?.id : _season;
    final pages = widget.config.resolve(seasonId: sid);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430, maxHeight: 800),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButton<String?>(
                      isExpanded: true,
                      value: _auto ? '__auto' : (_season ?? '__none'),
                      items: [
                        DropdownMenuItem(value: '__auto', child: Text(context.t('onb.seasonCurrent'))),
                        DropdownMenuItem(value: '__none', child: Text(context.t('onb.seasonNone'))),
                        for (final s in seasons) DropdownMenuItem(value: s.id, child: Text(context.isArabic ? s.nameAr : s.nameEn, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() {
                        _auto = v == '__auto';
                        _season = v == '__auto' || v == '__none' ? null : v;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ToggleButtons(
                    isSelected: [_ar, !_ar],
                    constraints: const BoxConstraints(minHeight: 36, minWidth: 44),
                    onPressed: (i) => setState(() => _ar = i == 0),
                    children: const [Text('ع'), Text('EN')],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.lavender)),
                clipBehavior: Clip.antiAlias,
                child: OnboardingFlow(key: ValueKey('$sid$_ar${pages.length}'), pages: pages, settings: widget.config.settings, arabic: _ar, onFinish: () {}),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── dialogs ─────────────────────────────

Widget _imagePicker(BuildContext context, String? image, ValueChanged<String?> set) => Row(
  children: [
    if (image != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(image, width: 64, height: 40)),
    const SizedBox(width: 8),
    SecondaryButton(
      label: context.t('home.pickImage'),
      icon: Icons.image_outlined,
      onPressed: () async {
        final p = await pickManagedImage(context, const MediaFieldSpec(feature: 'onboarding', category: MediaCategory.home, aspect: 1.5));
        if (p != null) set(p);
      },
    ),
    if (image != null) TextButton(onPressed: () => set(null), child: Text(context.t('home.removeImage'))),
  ],
);

InputDecoration _dec(BuildContext c, String key) => InputDecoration(labelText: c.t(key), isDense: true, border: const OutlineInputBorder());

class _PageDialog extends StatefulWidget {
  const _PageDialog({required this.page, required this.isNew});

  final OnboardingPageConfig page;
  final bool isNew;

  @override
  State<_PageDialog> createState() => _PageDialogState();
}

class _PageDialogState extends State<_PageDialog> {
  late OnboardingPageConfig _p = widget.page;
  late final _tAr = TextEditingController(text: _p.titleAr);
  late final _tEn = TextEditingController(text: _p.titleEn);
  late final _sAr = TextEditingController(text: _p.subtitleAr);
  late final _sEn = TextEditingController(text: _p.subtitleEn);

  @override
  void dispose() {
    _tAr.dispose();
    _tEn.dispose();
    _sAr.dispose();
    _sEn.dispose();
    super.dispose();
  }

  OnboardingPageConfig get _result => _p.copyWith(titleAr: _tAr.text.trim(), titleEn: _tEn.text.trim(), subtitleAr: _sAr.text.trim(), subtitleEn: _sEn.text.trim());

  Widget _drop(String labelKey, String value, List<String> values, String prefix, ValueChanged<String> set) => SizedBox(
    width: 260,
    child: DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      decoration: _dec(context, labelKey),
      items: [for (final v in values) DropdownMenuItem(value: v, child: Text(context.t('$prefix$v')))],
      onChanged: (v) => set(v ?? value),
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t(widget.isNew ? 'onb.newPage' : 'onb.editPage')),
    content: SizedBox(
      width: 560,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(width: 260, child: TextField(controller: _tAr, decoration: _dec(context, 'home.titleAr'))),
                SizedBox(width: 260, child: TextField(controller: _tEn, decoration: _dec(context, 'home.titleEn'))),
                SizedBox(width: 260, child: TextField(controller: _sAr, maxLines: 3, minLines: 1, decoration: _dec(context, 'home.subtitleAr'))),
                SizedBox(width: 260, child: TextField(controller: _sEn, maxLines: 3, minLines: 1, decoration: _dec(context, 'home.subtitleEn'))),
                _drop('onb.layout', _p.layout, onboardingLayouts, 'onb.layout.', (v) => setState(() => _p = _p.copyWith(layout: v))),
                _drop('onb.align', _p.align, onboardingAligns, 'onb.align.', (v) => setState(() => _p = _p.copyWith(align: v))),
                _drop('dash.dlg.animation', _p.animation, onboardingAnimations, 'dash.dlg.anim.', (v) => setState(() => _p = _p.copyWith(animation: v))),
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _p.icon,
                    decoration: _dec(context, 'home.icon'),
                    items: [
                      DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.auto'))),
                      for (final e in homeIcons.entries) DropdownMenuItem<String?>(value: e.key, child: Text(e.key)),
                    ],
                    onChanged: (v) => setState(() => _p = v == null ? _p.copyWith(clearIcon: true) : _p.copyWith(icon: v)),
                  ),
                ),
                SizedBox(width: 260, child: HexColorField(label: context.t('onb.background'), value: _p.background, fallback: AppColors.cream, onChanged: (v) => setState(() => _p = v == null ? _p.copyWith(clearBackground: true) : _p.copyWith(background: v)))),
              ],
            ),
            const SizedBox(height: 10),
            _imagePicker(context, _p.image, (v) => setState(() => _p = v == null ? _p.copyWith(clearImage: true) : _p.copyWith(image: v))),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
      FilledButton(onPressed: () => Navigator.pop(context, _result), child: Text(context.t('common.save'))),
    ],
  );
}

class _LabelsDialog extends StatefulWidget {
  const _LabelsDialog({required this.settings});

  final OnboardingSettings settings;

  @override
  State<_LabelsDialog> createState() => _LabelsDialogState();
}

class _LabelsDialogState extends State<_LabelsDialog> {
  late final _c = {
    'nextAr': TextEditingController(text: widget.settings.nextAr),
    'nextEn': TextEditingController(text: widget.settings.nextEn),
    'prevAr': TextEditingController(text: widget.settings.prevAr),
    'prevEn': TextEditingController(text: widget.settings.prevEn),
    'startAr': TextEditingController(text: widget.settings.startAr),
    'startEn': TextEditingController(text: widget.settings.startEn),
    'skipAr': TextEditingController(text: widget.settings.skipAr),
    'skipEn': TextEditingController(text: widget.settings.skipEn),
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t('onb.labels')),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          children: [
            Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('onb.labelsHint'), style: AppText.caption)),
            const SizedBox(height: 8),
            for (final k in ['next', 'prev', 'start', 'skip'])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(child: TextField(controller: _c['${k}Ar'], decoration: InputDecoration(labelText: '${context.t('onb.label.$k')} (ع)', isDense: true, border: const OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _c['${k}En'], decoration: InputDecoration(labelText: '${context.t('onb.label.$k')} (EN)', isDense: true, border: const OutlineInputBorder()))),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          widget.settings.copyWith(
            nextAr: _c['nextAr']!.text.trim(),
            nextEn: _c['nextEn']!.text.trim(),
            prevAr: _c['prevAr']!.text.trim(),
            prevEn: _c['prevEn']!.text.trim(),
            startAr: _c['startAr']!.text.trim(),
            startEn: _c['startEn']!.text.trim(),
            skipAr: _c['skipAr']!.text.trim(),
            skipEn: _c['skipEn']!.text.trim(),
          ),
        ),
        child: Text(context.t('common.save')),
      ),
    ],
  );
}

class _SeasonDialog extends StatefulWidget {
  const _SeasonDialog({required this.season, required this.base, required this.current});

  final SeasonDefinition season;
  final List<OnboardingPageConfig> base;
  final SeasonOnboarding current;

  @override
  State<_SeasonDialog> createState() => _SeasonDialogState();
}

class _SeasonDialogState extends State<_SeasonDialog> {
  late SeasonOnboarding _s = widget.current;
  final _ctl = <String, TextEditingController>{};

  TextEditingController _c(String pageId, String field, String initial) => _ctl.putIfAbsent('$pageId/$field', () => TextEditingController(text: initial));

  @override
  void dispose() {
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  PagePatch _read(OnboardingPageConfig b) {
    final p = _s.patches[b.id] ?? const PagePatch();
    return p.copyWith(titleAr: _c(b.id, 'tAr', p.titleAr).text.trim(), titleEn: _c(b.id, 'tEn', p.titleEn).text.trim(), subtitleAr: _c(b.id, 'sAr', p.subtitleAr).text.trim(), subtitleEn: _c(b.id, 'sEn', p.subtitleEn).text.trim());
  }

  SeasonOnboarding get _result {
    var r = SeasonOnboarding(enabled: _s.enabled, patches: _s.patches);
    for (final b in widget.base) {
      r = r.withPatch(b.id, _read(b));
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return AlertDialog(
      title: Text(context.t('onb.seasonEdit', {'name': ar ? widget.season.nameAr : widget.season.nameEn})),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('onb.seasonEditHint'), style: AppText.caption),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('onb.overrideOn')), value: _s.enabled, onChanged: (v) => setState(() => _s = SeasonOnboarding(enabled: v, patches: _s.patches))),
              for (final b in widget.base)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(b.title(ar).isEmpty ? b.id : b.title(ar)),
                  subtitle: Text((_s.patches[b.id]?.isEmpty ?? true) ? context.t('onb.inherits') : context.t('onb.overridden')),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        children: [
                          DropdownButtonFormField<bool?>(
                            isExpanded: true,
                            initialValue: _s.patches[b.id]?.enabled,
                            decoration: _dec(context, 'onb.pageState'),
                            items: [
                              DropdownMenuItem<bool?>(value: null, child: Text(context.t('onb.inherits'))),
                              DropdownMenuItem<bool?>(value: true, child: Text(context.t('onb.forceShow'))),
                              DropdownMenuItem<bool?>(value: false, child: Text(context.t('onb.forceHide'))),
                            ],
                            onChanged: (v) {
                              final p = _read(b);
                              setState(() => _s = _s.withPatch(b.id, v == null ? p.copyWith(clearEnabled: true) : p.copyWith(enabled: v)));
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(child: TextField(controller: _c(b.id, 'tAr', _s.patches[b.id]?.titleAr ?? ''), decoration: _dec(context, 'home.titleAr'))),
                            const SizedBox(width: 8),
                            Expanded(child: TextField(controller: _c(b.id, 'tEn', _s.patches[b.id]?.titleEn ?? ''), decoration: _dec(context, 'home.titleEn'))),
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(child: TextField(controller: _c(b.id, 'sAr', _s.patches[b.id]?.subtitleAr ?? ''), decoration: _dec(context, 'home.subtitleAr'))),
                            const SizedBox(width: 8),
                            Expanded(child: TextField(controller: _c(b.id, 'sEn', _s.patches[b.id]?.subtitleEn ?? ''), decoration: _dec(context, 'home.subtitleEn'))),
                          ]),
                          const SizedBox(height: 8),
                          HexColorField(
                            label: context.t('onb.background'),
                            value: _s.patches[b.id]?.background,
                            fallback: b.background == null ? AppColors.cream : Color(b.background!),
                            onChanged: (v) {
                              final p = _read(b);
                              setState(() => _s = _s.withPatch(b.id, v == null ? p.copyWith(clearBackground: true) : p.copyWith(background: v)));
                            },
                          ),
                          const SizedBox(height: 8),
                          _imagePicker(context, _s.patches[b.id]?.image, (v) {
                            final p = _read(b);
                            setState(() => _s = _s.withPatch(b.id, v == null ? p.copyWith(clearImage: true) : p.copyWith(image: v)));
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        FilledButton(onPressed: () => Navigator.pop(context, _result), child: Text(context.t('common.save'))),
      ],
    );
  }
}
