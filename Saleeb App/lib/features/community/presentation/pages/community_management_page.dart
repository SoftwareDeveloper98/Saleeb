import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';

/// Community + Reels management for the web dashboard and the phone:
/// who may publish (students are OFF by default), the predefined-comment
/// engine, and the interaction switches / reactions of one family.
///
/// The screen only asks; every change is checked again by
/// [InteractionRepository] against the signed-in user's real family and
/// `community.*` rights, so a hidden or disabled control is never the guard.
class CommunityManagementPage extends StatefulWidget {
  const CommunityManagementPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<CommunityManagementPage> createState() => _CommunityManagementPageState();
}

class _CommunityManagementPageState extends State<CommunityManagementPage> {
  final _repo = sl<InteractionRepository>();
  List<({String id, String name})>? _families;
  String? _familyId;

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
    });
  }

  @override
  Widget build(BuildContext context) {
    final fams = _families;
    return ManagementFrame(
      title: context.t('comm.mgmt.title'),
      embedded: widget.embedded,
      child: fams == null
          ? const Center(child: CircularProgressIndicator())
          : fams.isEmpty
          ? Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.bodyMuted))
          : DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  if (fams.length > 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _familyId,
                        items: [for (final f in fams) DropdownMenuItem(value: f.id, child: Text(f.name))],
                        onChanged: (v) => setState(() => _familyId = v),
                      ),
                    ),
                  TabBar(
                    labelColor: AppColors.wine,
                    tabs: [Tab(text: context.t('comm.mgmt.publishing')), Tab(text: context.t('comm.mgmt.comments')), Tab(text: context.t('comm.mgmt.settings'))],
                  ),
                  Expanded(
                    // Keyed by family so switching family reloads everything.
                    child: TabBarView(
                      key: ValueKey(_familyId),
                      children: [
                        _PublishingTab(familyId: _familyId!),
                        _CommentsTab(familyId: _familyId!),
                        _SettingsTab(familyId: _familyId!),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

void _fail(BuildContext context, Failure f) => showAppSnack(context, AppDialogs.failureMessage(context, f), error: true);

// ───────────────────────────────────────────── student publishing

class _PublishingTab extends StatefulWidget {
  const _PublishingTab({required this.familyId});

  final String familyId;

  @override
  State<_PublishingTab> createState() => _PublishingTabState();
}

class _PublishingTabState extends State<_PublishingTab> {
  final _repo = sl<InteractionRepository>();
  List<PublishStudent>? _students;
  StudentPublishGrant? _default;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = context.me;
    final r = await _repo.publishStudents(me, widget.familyId);
    final d = await _repo.familyPublishingDefault(me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _students = r.valueOrNull ?? const [];
      _default = d.valueOrNull;
    });
  }

  Future<void> _run(Future<Result<void>> Function() action) async {
    final r = await action();
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) _fail(context, f);
    await _load();
  }

  Future<void> _showAudit() async {
    final r = await _repo.publishingAudit(context.me, widget.familyId);
    if (!mounted) return;
    final list = r.valueOrNull ?? const [];
    String who(String id) => id == StudentPublishGrant.familyDefault ? context.t('comm.mgmt.familyDefault') : (_students?.where((x) => x.id == id).firstOrNull?.name ?? id);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('comm.mgmt.audit')),
        content: SizedBox(
          width: 460,
          child: list.isEmpty
              ? Text(ctx.t('comm.mgmt.auditEmpty'), style: AppText.bodyMuted)
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final e in list.take(60))
                      ListTile(
                        dense: true,
                        title: Text('${who(e.studentId)} · ${ctx.t('comm.mgmt.perm.${e.permission}')}: ${e.previous ? '✔' : '✘'} ${ctx.l10n.inlineArrow} ${e.next ? '✔' : '✘'}'),
                        subtitle: Text('${ctx.t('comm.mgmt.by')} ${who(e.byId)} · ${ctx.t('comm.mgmt.scope.${e.scope}')} · ${e.familyId} · ${MaterialLocalizations.of(ctx).formatShortDate(e.at.toLocal())} ${MaterialLocalizations.of(ctx).formatTimeOfDay(TimeOfDay.fromDateTime(e.at.toLocal()))}', style: AppText.caption),
                      ),
                  ],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.close')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _students;
    if (list == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(context.t('comm.mgmt.publishHint'), style: AppText.bodyMuted),
        const SizedBox(height: 10),
        SaleebCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('comm.mgmt.familyDefault'), style: AppText.h3),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('comm.mgmt.studentPosts')),
                value: _default?.community ?? false,
                onChanged: (v) => _run(() => _repo.setFamilyPublishingDefault(context.me, familyId: widget.familyId, community: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('comm.mgmt.studentReels')),
                value: _default?.reels ?? false,
                onChanged: (v) => _run(() => _repo.setFamilyPublishingDefault(context.me, familyId: widget.familyId, reels: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('comm.mgmt.studentProfileContent')),
                subtitle: Text(context.t('comm.mgmt.profileContentHint'), style: AppText.caption),
                value: _default?.profileContent ?? false,
                onChanged: (v) => _run(() => _repo.setFamilyPublishingDefault(context.me, familyId: widget.familyId, profileContent: v)),
              ),
            ],
          ),
        ),
        Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: _showAudit, icon: const Icon(Icons.history, size: 18), label: Text(context.t('comm.mgmt.audit')))),
        const SizedBox(height: 4),
        Text(context.t('comm.mgmt.perStudent'), style: AppText.h3),
        if (list.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(context.t('comm.mgmt.noStudents'), style: AppText.bodyMuted)),
        for (final s in list)
          SaleebCard(
            margin: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppText.chip),
                Wrap(
                  children: [
                    SizedBox(
                      width: 190,
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(context.t('comm.mgmt.studentPosts'), style: AppText.caption),
                        value: s.community,
                        onChanged: (v) => _run(() => _repo.setStudentPublishing(context.me, familyId: widget.familyId, studentId: s.id, community: v ?? false)),
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(context.t('comm.mgmt.studentReels'), style: AppText.caption),
                        value: s.reels,
                        onChanged: (v) => _run(() => _repo.setStudentPublishing(context.me, familyId: widget.familyId, studentId: s.id, reels: v ?? false)),
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(context.t('comm.mgmt.studentProfileContent'), style: AppText.caption),
                        value: s.profileContent,
                        onChanged: (v) => _run(() => _repo.setStudentPublishing(context.me, familyId: widget.familyId, studentId: s.id, profileContent: v ?? false)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ───────────────────────────────────────────── predefined comments

class _CommentsTab extends StatefulWidget {
  const _CommentsTab({required this.familyId});

  final String familyId;

  @override
  State<_CommentsTab> createState() => _CommentsTabState();
}

class _CommentsTabState extends State<_CommentsTab> {
  final _repo = sl<InteractionRepository>();
  List<CommentCategory> _cats = const [];
  List<PredefinedComment> _tpls = const [];
  bool _loaded = false;
  String? _catId;
  ContentKind _previewKind = ContentKind.community;
  List<CategoryChoices> _preview = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final me = context.me;
    final c = await _repo.categories(me, widget.familyId);
    final t = await _repo.templates(me, widget.familyId);
    final p = await _repo.previewChoices(me, widget.familyId, _previewKind);
    if (!mounted) return;
    setState(() {
      _cats = c.valueOrNull ?? const [];
      _tpls = t.valueOrNull ?? const [];
      _preview = p.valueOrNull ?? const [];
      _loaded = true;
      if (!_cats.any((x) => x.id == _catId)) _catId = _cats.firstOrNull?.id;
    });
  }

  Future<void> _run(Future<Result<void>> Function() action) async {
    final r = await action();
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) _fail(context, f);
    await _load();
  }

  Future<void> _editCategory([CommentCategory? c]) async {
    final ar = TextEditingController(text: c?.nameAr ?? '');
    final en = TextEditingController(text: c?.nameEn ?? '');
    final emoji = TextEditingController(text: c?.emoji ?? '');
    var scope = c?.scope ?? CommentScope.both;
    var active = c?.active ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ctx.t(c == null ? 'comm.mgmt.addCategory' : 'comm.mgmt.editCategory')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: ar, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.nameAr')), maxLength: 40),
                TextField(controller: en, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.nameEn')), maxLength: 40),
                TextField(controller: emoji, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.emoji')), maxLength: 4),
                DropdownButton<CommentScope>(
                  isExpanded: true,
                  value: scope,
                  items: [for (final s in CommentScope.values) DropdownMenuItem(value: s, child: Text(ctx.t('comm.scope.${s.name}')))],
                  onChanged: (v) => set(() => scope = v ?? scope),
                ),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(ctx.t('comm.mgmt.active')), value: active, onChanged: (v) => set(() => active = v)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save'))),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final next = (c ?? CommentCategory(id: '', familyId: widget.familyId)).copyWith(nameAr: ar.text, nameEn: en.text, emoji: emoji.text, active: active, scope: scope);
    await _run(() => _repo.saveCategory(context.me, next));
  }

  Future<void> _editTemplate(String categoryId, [PredefinedComment? t]) async {
    final ar = TextEditingController(text: t?.textAr ?? '');
    final en = TextEditingController(text: t?.textEn ?? '');
    final emoji = TextEditingController(text: t?.emoji ?? '');
    var active = t?.active ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ctx.t(t == null ? 'comm.mgmt.addTemplate' : 'comm.mgmt.editTemplate')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ctx.t('comm.mgmt.safeTemplatesNote'),
                  style: AppText.caption,
                ),
                const SizedBox(height: 8),
                TextField(controller: ar, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.textAr')), maxLength: 140),
                TextField(controller: en, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.textEn')), maxLength: 140),
                TextField(controller: emoji, decoration: InputDecoration(labelText: ctx.t('comm.mgmt.emoji')), maxLength: 4),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(ctx.t('comm.mgmt.active')), value: active, onChanged: (v) => set(() => active = v)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save'))),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final next = (t ?? PredefinedComment(id: '', familyId: widget.familyId, categoryId: categoryId)).copyWith(textAr: ar.text, textEn: en.text, emoji: emoji.text, active: active);
    await _run(() => _repo.saveTemplate(context.me, next));
  }

  Future<void> _move(CommentCategory c, int delta) async {
    final ids = [for (final x in _cats) x.id];
    final i = ids.indexOf(c.id);
    final j = i + delta;
    if (j < 0 || j >= ids.length) return;
    ids.insert(j, ids.removeAt(i));
    await _run(() => _repo.reorderCategories(context.me, widget.familyId, ids));
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final ar = context.isArabic;
    final inCat = [for (final t in _tpls) if (t.categoryId == _catId) t];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            context.t('comm.mgmt.safeTemplatesNote'),
            style: AppText.caption,
          ),
        ),
        Row(
          children: [
            Expanded(child: Text(context.t('comm.mgmt.categories'), style: AppText.h3)),
            TextButton.icon(onPressed: _editCategory, icon: const Icon(Icons.add), label: Text(context.t('comm.mgmt.addCategory'))),
          ],
        ),
        for (final c in _cats)
          SaleebCard(
            margin: const EdgeInsets.only(bottom: 8),
            onTap: () => setState(() => _catId = c.id),
            child: Row(
              children: [
                Text(c.emoji.isEmpty ? '•' : c.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name(ar), style: AppText.chip.copyWith(color: c.id == _catId ? AppColors.wine : null)),
                      Text('${context.t('comm.scope.${c.scope.name}')}${c.active ? '' : ' · ${context.t('comm.mgmt.off')}'}', style: AppText.caption),
                    ],
                  ),
                ),
                IconButton(tooltip: context.t('comm.mgmt.up'), onPressed: () => _move(c, -1), icon: const Icon(Icons.arrow_upward, size: 18)),
                IconButton(tooltip: context.t('comm.mgmt.down'), onPressed: () => _move(c, 1), icon: const Icon(Icons.arrow_downward, size: 18)),
                IconButton(onPressed: () => _editCategory(c), icon: const Icon(Icons.edit_outlined, size: 18)),
                IconButton(
                  onPressed: () async {
                    if (!await AppDialogs.confirm(context, message: context.t('comm.mgmt.deleteCategory'))) return;
                    await _run(() => _repo.deleteCategory(context.me, widget.familyId, c.id));
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                ),
              ],
            ),
          ),
        if (_catId != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(context.t('comm.mgmt.templates'), style: AppText.h3)),
              TextButton.icon(onPressed: () => _editTemplate(_catId!), icon: const Icon(Icons.add), label: Text(context.t('comm.mgmt.addTemplate'))),
            ],
          ),
          for (final t in inCat)
            ListTile(
              dense: true,
              title: Text(t.snapshot(ar), style: AppText.body.copyWith(color: t.active ? null : AppColors.textMuted)),
              subtitle: t.active ? null : Text(context.t('comm.mgmt.off'), style: AppText.caption),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(onPressed: () => _editTemplate(_catId!, t), icon: const Icon(Icons.edit_outlined, size: 18)),
                  IconButton(
                    onPressed: () async {
                      if (!await AppDialogs.confirm(context, message: context.t('comm.mgmt.deleteTemplate'))) return;
                      await _run(() => _repo.deleteTemplate(context.me, widget.familyId, t.id));
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
                ],
              ),
            ),
        ],
        const Divider(height: 28),
        Row(
          children: [
            Expanded(child: Text(context.t('comm.mgmt.preview'), style: AppText.h3)),
            SegmentedButton<ContentKind>(
              segments: [
                ButtonSegment(value: ContentKind.community, label: Text(context.t('comm.scope.community'))),
                ButtonSegment(value: ContentKind.reel, label: Text(context.t('comm.scope.reels'))),
              ],
              selected: {_previewKind},
              onSelectionChanged: (s) {
                setState(() => _previewKind = s.first);
                _load();
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        // What a student sees: chips of categories, each with its comments, and no input.
        SaleebCard(
          child: _preview.isEmpty
              ? Text(context.t('comm.noneAvailable'), style: AppText.bodyMuted)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 8, children: [for (final c in _preview) Chip(label: Text('${c.category.emoji} ${c.category.name(ar)}'.trim()))]),
                    for (final c in _preview.take(1))
                      for (final t in c.comments) Padding(padding: const EdgeInsets.only(top: 6), child: Text('○ ${t.snapshot(ar)}', style: AppText.body)),
                  ],
                ),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────── interaction settings

class _SettingsTab extends StatefulWidget {
  const _SettingsTab({required this.familyId});

  final String familyId;

  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  final _repo = sl<InteractionRepository>();
  InteractionSettings? _s;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await _repo.settings(context.me, familyId: widget.familyId);
    if (!mounted) return;
    setState(() => _s = r.valueOrNull);
  }

  Future<void> _save(InteractionSettings next) async {
    final r = await _repo.saveSettings(context.me, next);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) _fail(context, f);
    await _load();
  }

  Widget _sw(String key, bool v, InteractionSettings Function(bool) apply) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(context.t(key)),
    value: v,
    onChanged: (x) => _save(apply(x)),
  );

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const Center(child: CircularProgressIndicator());
    final ar = context.isArabic;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(context.t('comm.mgmt.interactionsHint'), style: AppText.bodyMuted),
        const SizedBox(height: 8),
        SaleebCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('comm.scope.community'), style: AppText.h3),
              _sw('comm.mgmt.react', s.communityReact, (v) => s.copyWith(communityReact: v)),
              _sw('comm.mgmt.share', s.communityShare, (v) => s.copyWith(communityShare: v)),
              _sw('comm.mgmt.save', s.communitySave, (v) => s.copyWith(communitySave: v)),
              _sw('comm.mgmt.comment', s.communityComment, (v) => s.copyWith(communityComment: v)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SaleebCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('comm.scope.reels'), style: AppText.h3),
              _sw('comm.mgmt.react', s.reelsReact, (v) => s.copyWith(reelsReact: v)),
              _sw('comm.mgmt.share', s.reelsShare, (v) => s.copyWith(reelsShare: v)),
              _sw('comm.mgmt.save', s.reelsSave, (v) => s.copyWith(reelsSave: v)),
              _sw('comm.mgmt.comment', s.reelsComment, (v) => s.copyWith(reelsComment: v)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SaleebCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('comm.mgmt.grantRoles'), style: AppText.h3),
              Text(context.t('comm.mgmt.grantRolesHint'), style: AppText.caption),
              Wrap(
                spacing: 8,
                children: [
                  for (final role in const [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant])
                    FilterChip(
                      label: Text(context.t(role.labelKey)),
                      selected: s.grantRoles.contains(role.id),
                      // Only the Admin changes this; the repository checks it again.
                      onSelected: context.me.role != UserRole.admin ? null : (on) => _save(s.copyWith(grantRoles: on ? {...s.grantRoles, role.id} : ({...s.grantRoles}..remove(role.id)))),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SaleebCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('comm.mgmt.reactions'), style: AppText.h3),
              for (final r in s.reactions)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${r.emoji}  ${r.name(ar)}'),
                  value: r.active,
                  onChanged: (v) => _save(s.copyWith(reactions: [for (final x in s.reactions) x.id == r.id ? x.copyWith(active: v) : x])),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
