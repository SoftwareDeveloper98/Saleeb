import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';
import 'package:saleeb_app/features/org/domain/org_access.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/features/org/domain/org_repository.dart';
import 'package:saleeb_app/features/org/presentation/org_widgets.dart';

/// Organisation management: Family ${context.l10n.inlineArrow} Secretary ${context.l10n.inlineArrow} Stages ${context.l10n.inlineArrow} Groups →
/// Assistants / Servants ${context.l10n.inlineArrow} Students. One page for web (`embedded`) and mobile.
/// Every button is hidden unless the actor holds the matching `org.*` action,
/// and the repository re-validates each call (UI is never the guard).
class OrgManagementPage extends StatefulWidget {
  const OrgManagementPage({this.embedded = false, this.familyId, super.key});

  final bool embedded;

  /// Family workspace mode: open this family and hide the family list. Only a
  /// starting point; the repository returns just the families the user may see.
  final String? familyId;

  @override
  State<OrgManagementPage> createState() => _OrgManagementPageState();
}

class _OrgManagementPageState extends State<OrgManagementPage> {
  final OrgRepository _repo = sl<OrgRepository>();
  List<FamilyNode>? _families;
  Failure? _error;
  bool _loading = true;
  late String? _familyId = widget.familyId;
  String _q = '';
  OrgStatus? _filter;
  bool _showAudit = false;
  List<OrgAuditEntry> _audit = const [];

  AppUser get _me => context.me;

  @override
  void initState() {
    super.initState();
    _repo.changes.addListener(_load);
    sl<AuthorizationService>().addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _repo.changes.removeListener(_load);
    sl<AuthorizationService>().removeListener(_load);
    super.dispose();
  }

  bool _can(String action) => OrgPolicy.holds(sl<AuthorizationService>(), _me, action);

  Future<void> _load() async {
    if (!mounted) return;
    final r = await _repo.tree(_me);
    final a = _showAudit ? await _repo.audit(_me, familyId: _familyId) : null;
    if (!mounted) return;
    setState(() {
      _loading = false;
      _families = r.valueOrNull;
      _error = r.failureOrNull;
      _audit = a?.valueOrNull ?? _audit;
      final list = _families ?? const <FamilyNode>[];
      // A secretary only has one family: open it straight away.
      if (_familyId == null && list.length == 1) _familyId = list.first.familyId;
      if (_familyId != null && !list.any((f) => f.familyId == _familyId)) _familyId = null;
    });
  }

  /// Runs a repository call and reports a failure as a friendly dialog.
  Future<bool> _do(Future<Result<Object?>> Function() call, {String? okKey}) async {
    final r = await call();
    if (!mounted) return false;
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return false;
    }
    if (okKey != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(okKey))));
    return true;
  }

  FamilyNode? get _family => _families?.where((f) => f.familyId == _familyId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final fam = _family;
    final multi = (_families?.length ?? 0) > 1;
    return ManagementFrame(
      title: context.t('org.title'),
      embedded: widget.embedded,
      actions: [
        IconButton(
          tooltip: context.t('org.audit'),
          icon: Icon(_showAudit ? Icons.account_tree_outlined : Icons.history),
          onPressed: () {
            setState(() => _showAudit = !_showAudit);
            _load();
          },
        ),
      ],
      child: _loading
          ? const SkeletonScreen()
          : _families == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.t(_error is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), style: AppText.h3),
                  const SizedBox(height: 10),
                  PrimaryButton(label: context.t('common.retry'), onPressed: _load),
                ],
              ),
            )
          : _showAudit
          ? _auditView()
          : ListView(
              padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
              children: [
                _breadcrumb(fam, multi),
                const SizedBox(height: 10),
                if (fam == null) ..._familyList() else ..._familyDetail(fam),
              ],
            ),
    );
  }

  Widget _breadcrumb(FamilyNode? fam, bool multi) => widget.familyId != null ? const SizedBox.shrink() : Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 4,
    children: [
      Icon(Icons.account_tree_outlined, size: 18, color: AppColors.wine),
      if (multi || fam == null)
        TextButton(onPressed: fam == null ? null : () => setState(() => _familyId = null), child: Text(context.t('org.families'))),
      if (fam != null) ...[
        if (multi) const DirectionalIcon(Icons.chevron_right, size: 16),
        Text(fam.displayName, style: AppText.h3),
      ],
    ],
  );

  // ───────────────────────── families (admin / multi-family)

  List<Widget> _familyList() {
    final all = _families!;
    final q = _q.toLowerCase();
    final shown = [for (final f in all) if (_q.isEmpty || f.name.contains(_q) || f.nameEn.toLowerCase().contains(q) || (f.secretary?.name.contains(_q) ?? false)) f];
    return [
      TextField(
        onChanged: (v) => setState(() => _q = v.trim()),
        decoration: InputDecoration(hintText: context.t('org.search'), prefixIcon: const Icon(Icons.search)),
      ),
      const SizedBox(height: 12),
      if (shown.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('org.noFamilies'), style: AppText.bodyMuted))),
      for (final f in shown)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _familyId = f.familyId),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(f.displayName, style: AppText.h3)),
                      StatusChip(context.t(f.enabled ? 'org.status.active' : 'org.status.inactive'), f.enabled ? Colors.green.shade700 : Colors.orange.shade800),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${context.t('org.secretary')}: ${f.secretary?.name ?? context.t('org.noSecretary')}', style: AppText.bodyMuted),
                  const SizedBox(height: 8),
                  _statsRow(f.stats),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  Widget _statsRow(OrgStats s) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      OrgStat(Icons.layers_outlined, '${s.stages}', context.t('org.stages')),
      OrgStat(Icons.groups_2_outlined, '${s.groups}', context.t('org.groups')),
      OrgStat(Icons.support_agent, '${s.assistants}', context.t('org.assistants')),
      OrgStat(Icons.volunteer_activism_outlined, '${s.servants}', context.t('org.servants')),
      OrgStat(Icons.school_outlined, '${s.students}', context.t('org.students')),
      OrgStat(Icons.star_outline, '${s.points}', context.t('org.points')),
      if (s.attendanceRate case final r?) OrgStat(Icons.fact_check_outlined, '${(r * 100).round()}%', context.t('org.attendance')),
    ],
  );

  // ───────────────────────── family detail

  List<Widget> _familyDetail(FamilyNode f) {
    final stages = [
      for (final s in f.stages)
        if ((_filter == null || s.stage.status == _filter) && (_q.isEmpty || _stageMatches(s, _q))) s,
    ];
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(f.displayName, style: AppText.h2)),
                  if (_can('send_notifications') || _me.role != UserRole.student)
                    IconButton(tooltip: context.t('org.notify'), icon: const Icon(Icons.campaign_outlined), onPressed: () => _notify('family:${f.familyId}', f.displayName)),
                ],
              ),
              if (f.displayDescription.isNotEmpty) Text(f.displayDescription, style: AppText.bodyMuted),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.badge_outlined, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${context.t('org.secretary')}: ${f.secretary?.name ?? context.t('org.noSecretary')}', style: AppText.body)),
                  if (_can('change_secretary'))
                    TextButton(onPressed: () => _changeSecretary(f), child: Text(context.t(f.secretary == null ? 'org.setSecretary' : 'org.changeSecretary'))),
                ],
              ),
              const SizedBox(height: 8),
              _statsRow(f.stats),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(hintText: context.t('org.search'), prefixIcon: const Icon(Icons.search)),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<OrgStatus?>(
            value: _filter,
            hint: Text(context.t('org.filterAll')),
            items: [
              DropdownMenuItem(value: null, child: Text(context.t('org.filterAll'))),
              for (final s in OrgStatus.values) DropdownMenuItem(value: s, child: Text(context.t(s.labelKey))),
            ],
            onChanged: (v) => setState(() => _filter = v),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (_can('manage_stages')) Align(alignment: AlignmentDirectional.centerStart, child: PrimaryButton(label: context.t('org.newStage'), icon: Icons.add_rounded, dense: true, onPressed: () => _newStage(f))),
      const SizedBox(height: 8),
      if (stages.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('org.noStages'), style: AppText.bodyMuted))),
      for (final s in stages) _stageTile(f, s),
      if (f.unplaced.isNotEmpty) ...[
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            leading: const Icon(Icons.person_search_outlined),
            title: Text('${context.t('org.unplaced')} (${f.unplaced.length})', style: AppText.h3),
            children: [for (final p in f.unplaced) _personTile(p, trailing: _can('assign_students') ? _placeButton(f, p) : null)],
          ),
        ),
      ],
    ];
  }

  bool _stageMatches(StageNode s, String q) {
    final lower = q.toLowerCase();
    return s.stage.name.contains(q) ||
        s.stage.nameEn.toLowerCase().contains(lower) ||
        s.groups.any((g) => g.group.name.contains(q) || g.group.nameEn.toLowerCase().contains(lower) || g.assistants.any((a) => a.name.contains(q)) || g.servants.any((v) => v.person.name.contains(q) || v.students.any((x) => x.name.contains(q))) || g.unassigned.any((x) => x.name.contains(q)));
  }

  Widget _stageTile(FamilyNode f, StageNode s) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ExpansionTile(
      initiallyExpanded: f.stages.length <= 3,
      leading: const Icon(Icons.layers_outlined),
      title: Row(
        children: [
          Flexible(child: Text(s.stage.displayName, style: AppText.h3)),
          const SizedBox(width: 8),
          StatusChip(context.t(s.stage.status.labelKey), orgStatusColor(s.stage.status)),
        ],
      ),
      subtitle: Text('${s.groups.length} ${context.t('org.groups')}', style: AppText.caption),
      trailing: PopupMenuButton<String>(
        onSelected: (v) => _stageAction(f, s, v),
        itemBuilder: (_) => [
          if (_can('manage_groups')) PopupMenuItem(value: 'group', child: Text(context.t('org.newGroup'))),
          if (_can('manage_stages')) PopupMenuItem(value: 'edit', child: Text(context.t('org.edit'))),
          if (_can('manage_stages'))
            for (final st in OrgStatus.values)
              if (st != s.stage.status) PopupMenuItem(value: st.name, child: Text(context.t('org.setStatus', {'s': context.t(st.labelKey)}))),
          PopupMenuItem(value: 'notify', child: Text(context.t('org.notify'))),
        ],
      ),
      children: [for (final g in s.groups) _groupTile(f, s, g)],
    ),
  );

  Widget _groupTile(FamilyNode f, StageNode s, GroupNode g) {
    final canPeople = _can('assign_assistants') || _can('assign_servants');
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
      child: ExpansionTile(
        leading: const Icon(Icons.groups_2_outlined),
        title: Row(
          children: [
            Flexible(child: Text(g.group.displayName, style: AppText.h3)),
            const SizedBox(width: 8),
            StatusChip(context.t(g.group.status.labelKey), orgStatusColor(g.group.status)),
          ],
        ),
        subtitle: Text('${g.assistants.length} ${context.t('org.assistants')} · ${g.servants.length} ${context.t('org.servants')} · ${g.studentCount} ${context.t('org.students')}', style: AppText.caption),
        trailing: PopupMenuButton<String>(
          onSelected: (v) => _groupAction(f, s, g, v),
          itemBuilder: (_) => [
            if (_can('assign_assistants')) PopupMenuItem(value: 'addAssistant', child: Text(context.t('org.addAssistant'))),
            if (_can('assign_servants')) PopupMenuItem(value: 'addServant', child: Text(context.t('org.addServant'))),
            if (_can('assign_students')) PopupMenuItem(value: 'addStudent', child: Text(context.t('org.addStudent'))),
            if (_can('manage_groups')) PopupMenuItem(value: 'edit', child: Text(context.t('org.edit'))),
            if (_can('manage_groups'))
              for (final st in OrgStatus.values)
                if (st != g.group.status) PopupMenuItem(value: st.name, child: Text(context.t('org.setStatus', {'s': context.t(st.labelKey)}))),
            PopupMenuItem(value: 'notify', child: Text(context.t('org.notify'))),
          ],
        ),
        children: [
          _sectionLabel(context.t('org.assistants')),
          if (g.assistants.isEmpty) _emptyLine(),
          for (final a in g.assistants)
            _personTile(a, trailing: _can('assign_assistants') ? IconButton(tooltip: context.t('org.remove'), icon: const Icon(Icons.person_remove_outlined), onPressed: () => _removeAssistant(g, a)) : null),
          _sectionLabel(context.t('org.servants')),
          if (g.servants.isEmpty) _emptyLine(),
          for (final v in g.servants) _servantTile(f, g, v),
          if (g.unassigned.isNotEmpty) ...[
            _sectionLabel(context.t('org.studentsNoServant')),
            for (final x in g.unassigned) _personTile(x, trailing: _studentMenu(f, g, x, null)),
          ],
          if (!canPeople && g.assistants.isEmpty && g.servants.isEmpty) const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _servantTile(FamilyNode f, GroupNode g, ServantNode v) => ExpansionTile(
    tilePadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
    leading: const Icon(Icons.volunteer_activism_outlined, size: 20),
    title: Text(v.person.name),
    subtitle: Text('${v.students.length} ${context.t('org.students')}', style: AppText.caption),
    trailing: PopupMenuButton<String>(
      onSelected: (a) => _servantAction(f, g, v, a),
      itemBuilder: (_) => [
        if (_can('assign_students')) PopupMenuItem(value: 'addStudent', child: Text(context.t('org.addStudent'))),
        if (_can('assign_servants')) PopupMenuItem(value: 'move', child: Text(context.t('org.moveServant'))),
        if (_can('assign_servants')) PopupMenuItem(value: 'remove', child: Text(context.t('org.remove'))),
      ],
    ),
    children: [for (final x in v.students) _personTile(x, trailing: _studentMenu(f, g, x, v))],
  );

  Widget? _studentMenu(FamilyNode f, GroupNode g, OrgPerson st, ServantNode? v) {
    if (!_can('assign_students')) return null;
    return PopupMenuButton<String>(
      onSelected: (a) => _studentAction(f, g, st, a),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'servant', child: Text(context.t('org.setPrimaryServant'))),
        PopupMenuItem(value: 'transfer', child: Text(context.t('org.transferStudent'))),
        PopupMenuItem(value: 'unplace', child: Text(context.t('org.unplaceStudent'))),
      ],
    );
  }

  Widget _placeButton(FamilyNode f, OrgPerson p) => TextButton(
    onPressed: () async {
      final gid = await _pickGroup(f, context.t('org.chooseGroup'));
      if (gid == null) return;
      if (await _do(() => _repo.placeStudent(_me, p.id, gid))) await _load();
    },
    child: Text(context.t('org.place')),
  );

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 20, top: 8, bottom: 2),
    child: Align(alignment: AlignmentDirectional.centerStart, child: Text(t, style: AppText.caption.copyWith(fontWeight: FontWeight.w700))),
  );

  Widget _emptyLine() => Padding(
    padding: const EdgeInsetsDirectional.only(start: 20, bottom: 4),
    child: Align(alignment: AlignmentDirectional.centerStart, child: Text('—', style: AppText.bodyMuted)),
  );

  Widget _personTile(OrgPerson p, {Widget? trailing}) => ListTile(
    dense: true,
    contentPadding: const EdgeInsetsDirectional.only(start: 28, end: 8),
    leading: CircleAvatar(radius: 14, backgroundColor: AppColors.lavender, child: Text(p.name.isEmpty ? '?' : p.name.characters.first, style: AppText.caption)),
    title: Text(p.name, style: AppText.body),
    subtitle: p.role.isStudent ? Text('${p.points} ${context.t('org.points')}', style: AppText.caption) : null,
    trailing: trailing,
  );

  // ───────────────────────── actions

  Future<String?> _pickGroup(FamilyNode f, String title, {String? except}) => pickOrg(
    context,
    title: title,
    items: [
      for (final s in f.stages)
        if (s.stage.status == OrgStatus.active)
          for (final g in s.groups)
            if (g.group.status == OrgStatus.active && g.group.id != except) OrgChoice(g.group.id, '${s.stage.displayName} › ${g.group.displayName}'),
    ],
    emptyKey: 'org.noGroups',
  );

  Future<String?> _pickPerson(FamilyNode f, OrgCandidateKind kind, String title, {String? groupId}) async {
    final r = await _repo.candidates(_me, familyId: f.familyId, kind: kind, groupId: groupId);
    if (!mounted) return null;
    final list = r.valueOrNull;
    if (list == null) {
      await AppDialogs.failure(context, r.failureOrNull ?? const UnexpectedFailure('candidates'));
      return null;
    }
    return pickOrg(context, title: title, items: [for (final c in list) OrgChoice(c.person.id, c.person.name, sub: c.note)]);
  }

  Future<void> _changeSecretary(FamilyNode f) async {
    final id = await _pickPerson(f, OrgCandidateKind.secretary, context.t('org.chooseSecretary'));
    if (id == null) return;
    if (await _do(() => _repo.changeSecretary(_me, f.familyId, id), okKey: 'org.saved')) await _load();
  }

  Future<void> _newStage(FamilyNode f) async {
    final v = await askNameDescription(context, title: context.t('org.newStage'));
    if (v == null) return;
    if (await _do(() => _repo.createStage(_me, f.familyId, v.$1, description: v.$2), okKey: 'org.saved')) await _load();
  }

  Future<void> _notify(String audience, String label) async {
    final v = await askMessage(context, title: context.t('org.notifyTo', {'n': label}));
    if (v == null) return;
    final r = await _repo.notify(_me, audience: audience, title: v.$1, body: v.$2);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return;
    }
    await AppDialogs.success(context, message: context.t('org.notified', {'n': '${r.valueOrNull ?? 0}'}));
  }

  Future<void> _stageAction(FamilyNode f, StageNode s, String a) async {
    switch (a) {
      case 'group':
        final v = await askNameDescription(context, title: context.t('org.newGroup'));
        if (v == null) return;
        if (await _do(() => _repo.createGroup(_me, s.stage.id, v.$1, description: v.$2), okKey: 'org.saved')) await _load();
      case 'edit':
        final v = await askNameDescription(context, title: context.t('org.editStage'), name: s.stage.name, description: s.stage.description);
        if (v == null) return;
        if (await _do(() => _repo.updateStage(_me, s.stage.id, v.$1, description: v.$2), okKey: 'org.saved')) await _load();
      case 'notify':
        await _notify('stage:${s.stage.id}', s.stage.displayName);
      default:
        final st = OrgStatus.parse(a);
        if (st != OrgStatus.active && !await AppDialogs.confirm(context, message: context.t('org.confirmStatus', {'n': s.stage.displayName, 's': context.t(st.labelKey)}), destructive: true)) return;
        if (await _do(() => _repo.setStageStatus(_me, s.stage.id, st), okKey: 'org.saved')) await _load();
    }
  }

  Future<void> _groupAction(FamilyNode f, StageNode s, GroupNode g, String a) async {
    switch (a) {
      case 'addAssistant':
        final id = await _pickPerson(f, OrgCandidateKind.assistant, context.t('org.addAssistant'), groupId: g.group.id);
        if (id != null && await _do(() => _repo.assignAssistant(_me, g.group.id, id), okKey: 'org.saved')) await _load();
      case 'addServant':
        final id = await _pickPerson(f, OrgCandidateKind.servant, context.t('org.addServant'), groupId: g.group.id);
        if (id != null && await _do(() => _repo.assignServant(_me, g.group.id, id), okKey: 'org.saved')) await _load();
      case 'addStudent':
        await _addStudent(f, g.group.id, null);
      case 'edit':
        final v = await askNameDescription(context, title: context.t('org.editGroup'), name: g.group.name, description: g.group.description);
        if (v == null) return;
        if (await _do(() => _repo.updateGroup(_me, g.group.id, v.$1, description: v.$2), okKey: 'org.saved')) await _load();
      case 'notify':
        await _notify('group:${g.group.id}', g.group.displayName);
      default:
        final st = OrgStatus.parse(a);
        if (st != OrgStatus.active && !await AppDialogs.confirm(context, message: context.t('org.confirmStatus', {'n': g.group.displayName, 's': context.t(st.labelKey)}), destructive: true)) return;
        if (await _do(() => _repo.setGroupStatus(_me, g.group.id, st), okKey: 'org.saved')) await _load();
    }
  }

  Future<void> _addStudent(FamilyNode f, String groupId, String? servantId) async {
    final id = await _pickPerson(f, OrgCandidateKind.student, context.t('org.addStudent'), groupId: groupId);
    if (id != null && await _do(() => _repo.placeStudent(_me, id, groupId, servantId: servantId), okKey: 'org.saved')) await _load();
  }

  Future<void> _removeAssistant(GroupNode g, OrgPerson a) async {
    if (!await AppDialogs.confirm(context, message: context.t('org.confirmRemove', {'n': a.name}), destructive: true)) return;
    if (await _do(() => _repo.unassignAssistant(_me, g.group.id, a.id), okKey: 'org.saved')) await _load();
  }

  Future<void> _servantAction(FamilyNode f, GroupNode g, ServantNode v, String a) async {
    switch (a) {
      case 'addStudent':
        await _addStudent(f, g.group.id, v.person.id);
      case 'move':
        final to = await _pickGroup(f, context.t('org.chooseGroup'), except: g.group.id);
        if (to != null && await _do(() => _repo.moveServant(_me, v.person.id, g.group.id, to), okKey: 'org.saved')) await _load();
      case 'remove':
        String? heir;
        if (v.students.isNotEmpty) {
          // Students are never orphaned silently: hand them to another servant of the group.
          heir = await pickOrg(
            context,
            title: context.t('org.handStudents', {'n': '${v.students.length}'}),
            items: [for (final o in g.servants) if (o.person.id != v.person.id) OrgChoice(o.person.id, o.person.name)],
            emptyKey: 'org.err.servantHasStudents',
          );
          if (heir == null) return;
        } else if (!await AppDialogs.confirm(context, message: context.t('org.confirmRemove', {'n': v.person.name}), destructive: true)) {
          return;
        }
        if (await _do(() => _repo.unassignServant(_me, g.group.id, v.person.id, moveStudentsTo: heir), okKey: 'org.saved')) await _load();
    }
  }

  Future<void> _studentAction(FamilyNode f, GroupNode g, OrgPerson st, String a) async {
    switch (a) {
      case 'servant':
        final items = [for (final v in g.servants) OrgChoice(v.person.id, v.person.name)];
        final id = await pickOrg(context, title: context.t('org.setPrimaryServant'), items: items, emptyKey: 'org.noServants');
        if (id != null && await _do(() => _repo.placeStudent(_me, st.id, g.group.id, servantId: id), okKey: 'org.saved')) await _load();
      case 'transfer':
        final to = await _pickGroup(f, context.t('org.chooseGroup'), except: g.group.id);
        if (to != null && await _do(() => _repo.placeStudent(_me, st.id, to), okKey: 'org.saved')) await _load();
      case 'unplace':
        if (!await AppDialogs.confirm(context, message: context.t('org.confirmRemove', {'n': st.name}), destructive: true)) return;
        if (await _do(() => _repo.unplaceStudent(_me, st.id), okKey: 'org.saved')) await _load();
    }
  }

  // ───────────────────────── audit

  Widget _auditView() => _audit.isEmpty
      ? Center(child: Text(context.t('org.noAudit'), style: AppText.bodyMuted))
      : WindowedListView<OrgAuditEntry>(
          pageSize: 30,
          padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
          items: _audit,
          itemBuilder: (context, e, _) =>
              ListTile(
                leading: const Icon(Icons.history),
                title: Text('${e.action} · ${e.detail}'),
                subtitle: Text('${formatWhen(context, e.at)} · ${e.actorId}${e.targetId == null ? '' : ' ${context.l10n.inlineArrow} ${e.targetId}'}', style: AppText.caption),
              ),
        );
}
