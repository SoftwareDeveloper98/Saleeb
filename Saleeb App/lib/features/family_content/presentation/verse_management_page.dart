import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';

/// Daily Verse management of one family: Published / Scheduled / Draft /
/// Expired lists, the editor, the approval and publish actions, and the
/// order of the upcoming verses. Every action goes through
/// [DailyVerseRepository], which re-checks the family and the permission.
class VerseManagementPage extends StatefulWidget {
  const VerseManagementPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<VerseManagementPage> createState() => _VerseManagementPageState();
}

class _VerseManagementPageState extends State<VerseManagementPage> {
  final _repo = sl<DailyVerseRepository>();
  final _access = sl<FamilyContentAccess>();
  int _rev = 0;

  bool _can(String a) => _access.can(context.me, homeModule, a, widget.familyId);

  Future<void> _run(Future<Result<Object?>> f, {String? ok}) async {
    final r = await f;
    if (!mounted) return;
    final fail = r.failureOrNull;
    if (fail != null) {
      await AppDialogs.failure(context, fail);
      return;
    }
    setState(() => _rev++);
    if (ok != null) await AppDialogs.success(context, message: context.t(ok));
  }

  Future<void> _edit([DailyVerse? v]) async {
    final next = await _repo.nextFreeStart(context.me, widget.familyId);
    if (!mounted) return;
    final fresh = v ?? DailyVerse(id: '', familyId: widget.familyId, startsAt: next.valueOrNull);
    final saved = await showDialog<DailyVerse>(context: context, builder: (_) => _VerseDialog(verse: fresh, canSchedule: _can('schedule_verse')));
    if (saved == null || !mounted) return;
    await _run(_repo.save(context.me, saved), ok: 'verse.saved');
  }

  Future<void> _preview(DailyVerse v) => showDialog<void>(
    context: context,
    builder: (ctx) {
      final ar = ctx.isArabic;
      return AlertDialog(
        title: Text(ctx.t('verse.preview')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (v.image != null) ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(v.image!, height: 120, width: double.infinity)),
            const SizedBox(height: 8),
            Text(v.text(ar), style: AppText.h2),
            const SizedBox(height: 6),
            Text(v.reference(ar), style: AppText.caption),
            if (v.reflection(ar).isNotEmpty) ...[const SizedBox(height: 8), Text(v.reflection(ar), style: AppText.body)],
            if (v.attribution(ar).isNotEmpty) ...[const SizedBox(height: 6), Text(v.attribution(ar), style: AppText.caption)],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.close')))],
      );
    },
  );

  Future<void> _review(DailyVerse v, ReviewDecision d) async {
    final c = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('content.review.${d.name}')),
        content: TextField(controller: c, maxLines: 3, decoration: InputDecoration(labelText: ctx.t('content.comment'))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.confirm')))],
      ),
    );
    final text = c.text;
    c.dispose();
    if (go == true && mounted) await _run(_repo.review(context.me, v.id, d, comment: text));
  }

  Future<void> _copy(DailyVerse v) async {
    final fams = (await sl<FamilyRepository>().families(context.me)).valueOrNull ?? const <Family>[];
    if (!mounted) return;
    final to = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.t('content.copyTo')),
        children: [for (final f in fams) if (f.id != v.familyId) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, f.id), child: Text(f.name))],
      ),
    );
    if (to != null && mounted) await _run(_repo.copyToFamily(context.me, v.id, to), ok: 'content.copied');
  }

  List<Widget> _actions(DailyVerse v, VerseState st) {
    final canPublish = _can('publish_verse');
    Widget btn(String key, IconData i, VoidCallback f) => TextButton.icon(onPressed: f, icon: Icon(i, size: 18), label: Text(context.t(key)));
    final me = context.me;
    final mine = v.createdBy == me.id;
    return [
      btn('verse.preview', Icons.visibility_outlined, () => _preview(v)),
      if (_can('edit') || (mine && st == VerseState.draft && _can('manage_verse'))) btn('common.edit', Icons.edit_outlined, () => _edit(v)),
      if ((st == VerseState.draft || st == VerseState.rejected) && (_can('submit') || (mine && _can('manage_verse')))) btn('content.submit', Icons.send_outlined, () => _run(_repo.submit(me, v.id), ok: 'content.submitted')),
      if (st == VerseState.pending && _can('review')) ...[
        btn('content.approve', Icons.check_circle_outline, () => _review(v, ReviewDecision.approve)),
        btn('content.reject', Icons.cancel_outlined, () => _review(v, ReviewDecision.reject)),
        btn('content.requestChanges', Icons.edit_note, () => _review(v, ReviewDecision.requestChanges)),
      ],
      if (canPublish && (st == VerseState.draft || st == VerseState.approved || st == VerseState.pending || st == VerseState.rejected)) btn(v.startsAt != null && v.startsAt!.isAfter(DateTime.now().toUtc()) ? 'verse.schedule' : 'verse.publishNow', Icons.cloud_upload_outlined, () => _run(_repo.publish(me, v.id), ok: 'verse.published')),
      if (canPublish && (st == VerseState.active || st == VerseState.scheduled)) btn('verse.unpublish', Icons.unpublished_outlined, () => _run(_repo.unpublish(me, v.id))),
      if (_can('edit') && st != VerseState.archived) btn('content.archive', Icons.archive_outlined, () => _run(_repo.archive(me, v.id))),
      if (_can('edit') && st == VerseState.archived) btn('content.restore', Icons.unarchive_outlined, () => _run(_repo.restore(me, v.id))),
      if (me.role == UserRole.admin) btn('content.copyTo', Icons.copy_all_outlined, () => _copy(v)),
      if (_can('delete') || (mine && st == VerseState.draft)) btn('common.delete', Icons.delete_outline, () async {
        if (await AppDialogs.confirm(context, destructive: true, message: context.t('verse.deleteConfirm'), confirmLabel: context.t('common.delete')) && mounted) await _run(_repo.delete(me, v.id));
      }),
    ];
  }

  Widget _tile(DailyVerse v, VerseState st, {Key? key}) {
    final ar = context.isArabic;
    final period = '${cairo(v.startsAt)}  ${context.l10n.inlineArrow}  ${cairo(v.effectiveEnd)}';
    return Card(
      key: key,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Expanded(child: Text(v.reference(ar), style: AppText.h3)), Pill(context.t('verse.state.${st.name}'), color: _stateColor(st))]),
            const SizedBox(height: 4),
            Text(v.text(ar), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(period, style: AppText.caption),
            Wrap(spacing: 4, children: _actions(v, st)),
          ],
        ),
      ),
    );
  }

  Color _stateColor(VerseState s) => switch (s) {
    VerseState.active => AppColors.success,
    VerseState.scheduled => AppColors.slate,
    VerseState.pending => AppColors.warning,
    VerseState.approved => AppColors.teal,
    VerseState.rejected => AppColors.danger,
    VerseState.expired || VerseState.archived || VerseState.draft => AppColors.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ContentAsync<List<DailyVerse>>(
      key: ValueKey('verses${widget.familyId}$_rev'),
      load: () => _repo.list(me, widget.familyId),
      builder: (context, all, _) {
        final now = DateTime.now().toUtc();
        final by = <VerseState, List<DailyVerse>>{};
        for (final v in all) {
          by.putIfAbsent(v.stateAt(now), () => []).add(v);
        }
        final upcoming = [...?by[VerseState.scheduled]]..sort((a, b) => a.startsAt!.compareTo(b.startsAt!));
        Widget group(String key, List<VerseState> states) {
          final items = [for (final s in states) for (final v in by[s] ?? const <DailyVerse>[]) (v, s)];
          if (items.isEmpty) return const SizedBox.shrink();
          return Panel(title: '${context.t(key)} (${items.length})', child: Column(children: [for (final (v, s) in items) _tile(v, s)]));
        }

        return ListView(
          children: [
            Text(context.t('content.s.home.verse'), style: AppText.h1),
            Text(context.t('verse.hint'), style: AppText.bodyMuted),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_can('manage_verse') || _can('add')) PrimaryButton(label: context.t('verse.add'), icon: Icons.add, dense: true, onPressed: () => _edit()),
                _FallbackPicker(familyId: widget.familyId, enabled: _can('schedule_verse')),
              ],
            ),
            const SizedBox(height: 12),
            group('verse.group.active', [VerseState.active]),
            if (upcoming.length > 1 && _can('schedule_verse'))
              Panel(
                title: '${context.t('verse.reorder')} (${upcoming.length})',
                child: ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  onReorder: (a, b) async {
                    final ids = [for (final v in upcoming) v.id];
                    ids.insert(b > a ? b - 1 : b, ids.removeAt(a));
                    await _run(_repo.reorderUpcoming(me, widget.familyId, ids));
                  },
                  children: [for (final v in upcoming) ListTile(key: ValueKey(v.id), leading: const Icon(Icons.drag_indicator_rounded), title: Text(v.reference(context.isArabic)), subtitle: Text(cairo(v.startsAt)))],
                ),
              )
            else
              group('verse.group.scheduled', [VerseState.scheduled]),
            group('verse.group.pending', [VerseState.pending, VerseState.approved]),
            group('verse.group.draft', [VerseState.draft, VerseState.rejected]),
            group('verse.group.expired', [VerseState.expired]),
            group('verse.group.archived', [VerseState.archived]),
            if (all.isEmpty) Panel(title: context.t('content.s.home.verse'), child: Text(context.t('verse.empty'), style: AppText.bodyMuted)),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

class _FallbackPicker extends StatelessWidget {
  const _FallbackPicker({required this.familyId, required this.enabled});

  final String familyId;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ContentAsync<VerseFallback>(
    key: ValueKey('fb$familyId'),
    load: () => sl<DailyVerseRepository>().fallbackOf(context.me, familyId),
    builder: (context, f, reload) => SizedBox(
      width: 320,
      child: DropdownButtonFormField<VerseFallback>(
        isExpanded: true,
        initialValue: f,
        decoration: InputDecoration(labelText: context.t('verse.fallback'), helperText: context.t('verse.fallbackHint'), isDense: true),
        items: [for (final v in VerseFallback.values) DropdownMenuItem(value: v, child: Text(context.t('verse.fallback.${v.name}')))],
        onChanged: !enabled
            ? null
            : (v) async {
                if (v == null) return;
                final r = await sl<DailyVerseRepository>().setFallback(context.me, familyId, v);
                if (!context.mounted) return;
                final fail = r.failureOrNull;
                if (fail != null) await AppDialogs.failure(context, fail);
                await reload();
              },
      ),
    ),
  );
}

// ───────────────────────────── editor

class _VerseDialog extends StatefulWidget {
  const _VerseDialog({required this.verse, required this.canSchedule});

  final DailyVerse verse;
  final bool canSchedule;

  @override
  State<_VerseDialog> createState() => _VerseDialogState();
}

class _VerseDialogState extends State<_VerseDialog> {
  late DailyVerse _v = widget.verse;
  late final _textAr = TextEditingController(text: _v.textAr);
  late final _textEn = TextEditingController(text: _v.textEn);
  late final _bookAr = TextEditingController(text: _v.bookAr);
  late final _bookEn = TextEditingController(text: _v.bookEn);
  late final _chapter = TextEditingController(text: _v.chapter == 0 ? '' : '${_v.chapter}');
  late final _verse = TextEditingController(text: _v.verse);
  late final _reflAr = TextEditingController(text: _v.reflectionAr);
  late final _reflEn = TextEditingController(text: _v.reflectionEn);
  late final _attrAr = TextEditingController(text: _v.attributionAr);
  late final _attrEn = TextEditingController(text: _v.attributionEn);

  @override
  void dispose() {
    for (final c in [_textAr, _textEn, _bookAr, _bookEn, _chapter, _verse, _reflAr, _reflEn, _attrAr, _attrEn]) {
      c.dispose();
    }
    super.dispose();
  }

  DailyVerse get _result => _v.copyWith(textAr: _textAr.text, textEn: _textEn.text, bookAr: _bookAr.text, bookEn: _bookEn.text, chapter: int.tryParse(_chapter.text.trim()) ?? 0, verse: _verse.text, reflectionAr: _reflAr.text, reflectionEn: _reflEn.text, attributionAr: _attrAr.text, attributionEn: _attrEn.text);

  /// Picks a date and a time and reads them as **Cairo** wall time.
  Future<DateTime?> _pick(DateTime? initial) async {
    final w = CairoTime.wall(initial ?? DateTime.now().toUtc());
    final d = await showDatePicker(context: context, initialDate: DateTime(w.year, w.month, w.day), firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: w.hour, minute: w.minute));
    if (t == null) return null;
    return CairoTime.fromWall(d.year, d.month, d.day, t.hour, t.minute);
  }

  Widget _field(TextEditingController c, String label, {int lines = 1, int? max, TextInputType? type}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(controller: c, maxLines: lines, maxLength: max, keyboardType: type, decoration: InputDecoration(labelText: label)),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.t(widget.verse.id.isEmpty ? 'verse.add' : 'verse.edit')),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(_textAr, context.t('verse.textAr'), lines: 3, max: 600),
              _field(_textEn, context.t('verse.textEn'), lines: 3, max: 600),
              Row(children: [Expanded(child: _field(_bookAr, context.t('verse.bookAr'))), const SizedBox(width: 8), Expanded(child: _field(_bookEn, context.t('verse.bookEn')))]),
              Row(children: [Expanded(child: _field(_chapter, context.t('verse.chapter'), type: TextInputType.number)), const SizedBox(width: 8), Expanded(child: _field(_verse, context.t('verse.number')))]),
              _field(_reflAr, context.t('verse.reflectionAr'), lines: 2, max: 800),
              _field(_reflEn, context.t('verse.reflectionEn'), lines: 2, max: 800),
              Row(children: [Expanded(child: _field(_attrAr, context.t('verse.attributionAr'))), const SizedBox(width: 8), Expanded(child: _field(_attrEn, context.t('verse.attributionEn')))]),
              Row(
                children: [
                  if (_v.image != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(_v.image!, width: 64, height: 40)),
                  const SizedBox(width: 8),
                  SecondaryButton(
                    label: context.t('home.pickImage'),
                    icon: Icons.image_outlined,
                    onPressed: () async {
                      final p = await pickManagedImage(context, const MediaFieldSpec(feature: 'home.verse', category: MediaCategory.home, aspect: 1.8));
                      if (p != null && mounted) setState(() => _v = _v.copyWith(image: p));
                    },
                  ),
                  if (_v.image != null) TextButton(onPressed: () => setState(() => _v = _v.copyWith(image: null)), child: Text(context.t('home.removeImage'))),
                ],
              ),
              const Divider(height: 24),
              Text('${context.t('verse.period')} · ${context.t('verse.cairoTime')}', style: AppText.h3),
              Text(context.t('verse.periodHint'), style: AppText.caption),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('verse.startsAt')),
                subtitle: Text(cairo(_v.startsAt)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                enabled: widget.canSchedule,
                onTap: !widget.canSchedule ? null : () async => _pick(_v.startsAt).then((d) => d == null || !mounted ? null : setState(() => _v = _v.copyWith(startsAt: d))),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('verse.endsAt')),
                subtitle: Text(_v.endsAt == null ? '${context.t('verse.endAuto')} (${cairo(_v.effectiveEnd)})' : cairo(_v.endsAt)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [if (_v.endsAt != null && widget.canSchedule) IconButton(onPressed: () => setState(() => _v = _v.copyWith(endsAt: null)), icon: const Icon(Icons.clear)), const Icon(Icons.edit_calendar_outlined)]),
                enabled: widget.canSchedule,
                onTap: !widget.canSchedule ? null : () async => _pick(_v.endsAt ?? _v.effectiveEnd).then((d) => d == null || !mounted ? null : setState(() => _v = _v.copyWith(endsAt: d))),
              ),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))), TextButton(onPressed: () => Navigator.pop(context, _result), child: Text(context.t('common.save')))],
    );
  }
}
