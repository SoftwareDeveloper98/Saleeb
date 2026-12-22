import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';
import 'package:saleeb_app/features/my_account/presentation/account_layout.dart';
import 'package:saleeb_app/features/my_account/presentation/account_sections.dart';
import 'package:saleeb_app/features/my_account/presentation/my_account_page.dart' show AccountHeader;

/// Dashboard / phone screen that decides what the student My Account page of
/// ONE family shows: which sections, in which order, which fields are visible
/// or editable. Edits go to a DRAFT; students only see the PUBLISHED layout.
class ProfileLayoutAdminPage extends StatefulWidget {
  const ProfileLayoutAdminPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<ProfileLayoutAdminPage> createState() => _ProfileLayoutAdminPageState();
}

class _ProfileLayoutAdminPageState extends State<ProfileLayoutAdminPage> {
  final _repo = sl<MyAccountRepository>();
  final _authz = sl<AuthorizationService>();
  List<({String id, String name})>? _families;
  String? _familyId;
  LayoutPair? _pair;
  ProfileLayout? _work;
  bool _dirty = false;
  bool _busy = false;

  bool _can(String a) => _authz.can(context.me, ProfileLayoutPerm.module, a);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final f = await _repo.managedFamilies(context.me);
      if (!mounted) return;
      setState(() {
        _families = f;
        _familyId = f.firstOrNull?.id;
      });
      await _load();
    });
  }

  Future<void> _load() async {
    final fam = _familyId;
    if (fam == null) return;
    final r = await _repo.layouts(context.me, fam);
    if (!mounted) return;
    setState(() {
      _pair = r.valueOrNull;
      _work = r.valueOrNull?.working.copyWith(sections: r.valueOrNull?.working.completeSections);
      _dirty = false;
    });
  }

  void _edit(ProfileLayout next) => setState(() {
    _work = next;
    _dirty = true;
  });

  Future<void> _run(Future<Result<void>> Function() action, {String? okKey}) async {
    setState(() => _busy = true);
    final r = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) {
      showAppSnack(context, AppDialogs.failureMessage(context, f), error: true);
    } else if (okKey != null) {
      showAppSnack(context, context.t(okKey));
    }
    await _load();
  }

  Future<void> _saveDraft() async {
    final w = _work;
    if (w == null) return;
    await _run(() => _repo.saveDraft(context.me, w), okKey: 'acct.adm.draftSaved');
  }

  Future<void> _publish() async {
    final w = _work;
    if (w == null) return;
    if (_dirty) {
      final r = await _repo.saveDraft(context.me, w);
      if (!mounted) return;
      if (r.isErr) {
        showAppSnack(context, AppDialogs.failureMessage(context, r.failureOrNull!), error: true);
        return;
      }
    }
    if (!await AppDialogs.confirm(context, message: context.t('acct.adm.publishConfirm'))) return;
    await _run(() => _repo.publish(context.me, w.familyId), okKey: 'acct.adm.published');
  }

  @override
  Widget build(BuildContext context) {
    final fams = _families;
    final w = _work;
    return ManagementFrame(
      title: context.t('acct.adm.title'),
      embedded: widget.embedded,
      child: fams == null
          ? const SkeletonScreen()
          : fams.isEmpty || w == null
          ? Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.bodyMuted))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                if (fams.length > 1)
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _familyId,
                    items: [for (final f in fams) DropdownMenuItem(value: f.id, child: Text(f.name))],
                    onChanged: (v) {
                      setState(() => _familyId = v);
                      _load();
                    },
                  ),
                _status(context),
                const SizedBox(height: 10),
                _sections(context, w),
                const SizedBox(height: 12),
                _options(context, w),
                const SizedBox(height: 12),
                _talents(context, w),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(onPressed: _busy || !_dirty || !_can(ProfileLayoutPerm.manage) && !_can(ProfileLayoutPerm.manageFamily) ? null : _saveDraft, icon: const Icon(Icons.save_outlined), label: Text(context.t('acct.adm.saveDraft'))),
                    OutlinedButton.icon(onPressed: _busy || !(_can(ProfileLayoutPerm.preview) || _can(ProfileLayoutPerm.view)) ? null : () => _preview(w), icon: const Icon(Icons.visibility_outlined), label: Text(context.t('acct.adm.preview'))),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.wine),
                      onPressed: _busy || !_can(ProfileLayoutPerm.publish) || (_pair?.draft == null && !_dirty) ? null : _publish,
                      icon: const Icon(Icons.publish_outlined),
                      label: Text(context.t('acct.adm.publish')),
                    ),
                    TextButton.icon(
                      onPressed: _busy || !_can(ProfileLayoutPerm.manage) || !_can(ProfileLayoutPerm.manageFamily) ? null : () async {
                        if (!await AppDialogs.confirm(context, message: context.t('acct.adm.restoreConfirm'))) return;
                        await _run(() => _repo.restoreDefault(context.me, w.familyId), okKey: 'acct.adm.restored');
                      },
                      icon: const Icon(Icons.restart_alt),
                      label: Text(context.t('acct.adm.restore')),
                    ),
                    if (_pair?.draft != null)
                      TextButton.icon(onPressed: _busy || !_can(ProfileLayoutPerm.manage) ? null : () => _run(() => _repo.discardDraft(context.me, w.familyId), okKey: 'acct.adm.discarded'), icon: const Icon(Icons.undo), label: Text(context.t('acct.adm.discard'))),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _status(BuildContext context) {
    final p = _pair;
    if (p == null) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      children: [
        StatusChip('${context.t('acct.adm.published')}  v${p.published.version}', AppColors.success),
        if (p.draft != null || _dirty) StatusChip(context.t('acct.adm.hasDraft'), AppColors.gold),
      ],
    );
  }

  Widget _sections(BuildContext context, ProfileLayout w) {
    final can = _can(ProfileLayoutPerm.manage);
    final list = w.completeSections;
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('acct.adm.sections'), style: AppText.h3),
          Text(context.t('acct.adm.sectionsHint'), style: AppText.caption),
          const SizedBox(height: 8),
          ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.lock_outline, size: 20), title: Text(context.t('acct.adm.headerFixed'), style: AppText.bodyMuted)),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: can,
            onReorder: (from, to) {
              if (!can) return;
              final next = [...list];
              if (to > from) to -= 1;
              next.insert(to, next.removeAt(from));
              _edit(w.copyWith(sections: next));
            },
            children: [
              for (final (i, c) in list.indexed)
                ListTile(
                  key: ValueKey(c.section.id),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(sectionIcon(c.section), color: c.visible ? AppColors.wine : AppColors.textMuted),
                  title: Text(context.t(sectionLabelKey(c.section)), style: AppText.body.copyWith(color: c.visible ? null : AppColors.textMuted)),
                  subtitle: Text('#${context.l10n.number(i + 1)}', style: AppText.caption),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: c.visible,
                        onChanged: can ? (v) => _edit(w.copyWith(sections: [for (final x in list) x.section == c.section ? x.copyWith(visible: v) : x])) : null,
                      ),
                      if (can) SizedBox(width: 40, child: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle))),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _options(BuildContext context, ProfileLayout w) {
    final can = _can(ProfileLayoutPerm.manageFamily);
    String fieldLabel(String f) => context.t('acct.f.$f');
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('acct.adm.options'), style: AppText.h3),
          if (!can) Text(context.t('acct.adm.noFamilyRight'), style: AppText.caption),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acct.adm.walletTx')), value: w.walletTransactions, onChanged: can ? (v) => _edit(w.copyWith(walletTransactions: v)) : null),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.t('acct.adm.bioMax', {'n': context.l10n.number(w.bioMaxLength)})),
            subtitle: Slider(value: w.bioMaxLength.toDouble(), min: 20, max: 500, divisions: 24, onChanged: can ? (v) => _edit(w.copyWith(bioMaxLength: v.round())) : null),
          ),
          Text(context.t('acct.adm.basicFields'), style: AppText.caption),
          Wrap(
            spacing: 8,
            children: [
              for (final f in basicFieldIds)
                FilterChip(label: Text(fieldLabel(f)), selected: w.visibleBasicFields.contains(f), onSelected: can ? (on) => _edit(w.copyWith(visibleBasicFields: (on ? ({...w.visibleBasicFields, f}) : ({...w.visibleBasicFields}..remove(f))))) : null),
            ],
          ),
          const SizedBox(height: 8),
          Text(context.t('acct.adm.editableFields'), style: AppText.caption),
          Wrap(
            spacing: 8,
            children: [
              for (final f in AccountField.all)
                FilterChip(label: Text(context.t('acct.f.$f')), selected: w.editable.contains(f), onSelected: can ? (on) => _edit(w.copyWith(editable: (on ? ({...w.editable, f}) : ({...w.editable}..remove(f))))) : null),
            ],
          ),
          const SizedBox(height: 4),
          Text(context.t('acct.adm.protectedNote'), style: AppText.caption),
        ],
      ),
    );
  }

  Widget _talents(BuildContext context, ProfileLayout w) {
    final can = _can(ProfileLayoutPerm.manageFamily);
    final ar = context.isArabic;
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(context.t('acct.adm.talentCatalog'), style: AppText.h3)),
              TextButton.icon(onPressed: can ? () => _addTalent(w) : null, icon: const Icon(Icons.add), label: Text(context.t('acct.adm.addTalent'))),
            ],
          ),
          for (final t in w.talents)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(t.name(ar)),
              value: t.active,
              onChanged: can ? (v) => _edit(w.copyWith(talents: [for (final x in w.talents) x.id == t.id ? Talent(id: x.id, nameAr: x.nameAr, nameEn: x.nameEn, active: v) : x])) : null,
            ),
        ],
      ),
    );
  }

  Future<void> _addTalent(ProfileLayout w) async {
    final arC = TextEditingController();
    final enC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('acct.adm.addTalent')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: arC, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.nameAr')), maxLength: 30),
            TextField(controller: enC, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.nameEn')), maxLength: 30),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save')))],
      ),
    );
    if (ok != true || (arC.text.trim().isEmpty && enC.text.trim().isEmpty)) return;
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    _edit(w.copyWith(talents: [...w.talents, Talent(id: id, nameAr: arC.text.trim(), nameEn: enC.text.trim())]));
  }

  void _preview(ProfileLayout w) => showDialog<void>(context: context, builder: (_) => _PreviewDialog(layout: w, familyName: _families?.where((f) => f.id == w.familyId).firstOrNull?.name ?? ''));
}

/// Mobile / web and Arabic RTL / English LTR preview of the working layout.
/// It draws the SAME arranger as the student page, with sample data.
class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({required this.layout, required this.familyName});

  final ProfileLayout layout;
  final String familyName;

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  bool _web = false;
  late bool _ar = context.isArabic;

  @override
  Widget build(BuildContext context) {
    final l = widget.layout;
    final locale = _ar ? AppLocales.ar : AppLocales.en;
    final width = _web ? 1000.0 : 390.0;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080, maxHeight: 760),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(context.t('acct.adm.preview'), style: AppText.h2),
                  SegmentedButton<bool>(segments: [ButtonSegment(value: false, label: Text(context.t('acct.adm.mobile')), icon: const Icon(Icons.smartphone)), ButtonSegment(value: true, label: Text(context.t('acct.adm.web')), icon: const Icon(Icons.desktop_windows_outlined))], selected: {_web}, onSelectionChanged: (s) => setState(() => _web = s.first)),
                  SegmentedButton<bool>(segments: const [ButtonSegment(value: true, label: Text('العربية RTL')), ButtonSegment(value: false, label: Text('English LTR'))], selected: {_ar}, onSelectionChanged: (s) => setState(() => _ar = s.first)),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Container(
                color: AppColors.ivory,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: width,
                  child: Localizations.override(
                    context: context,
                    locale: locale,
                    child: Directionality(
                      textDirection: _ar ? TextDirection.rtl : TextDirection.ltr,
                      child: Builder(
                        builder: (ctx) {
                          final sample = MyAccountView(
                            studentId: 'sample',
                            familyId: l.familyId,
                            fullName: _ar ? 'مينا ماجد صبحي' : 'Mina Maged Sobhy',
                            displayName: 'Mina',
                            bio: _ar ? 'بحب الموسيقى والرسم' : 'I love music and drawing',
                            familyName: widget.familyName,
                            stageName: _ar ? 'ثانية إعدادي' : 'Prep 2',
                            groupName: _ar ? 'فصل أ' : 'Class A',
                            layout: l,
                            friendCount: 6,
                          );
                          return AccountPageBody(
                            header: AccountHeader(view: sample, onEdit: null),
                            sections: l.visibleSections,
                            sectionBuilder: (s) => AccountCard(section: s, child: Text(ctx.t('acct.adm.sampleCard'), style: AppText.bodyMuted)),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
