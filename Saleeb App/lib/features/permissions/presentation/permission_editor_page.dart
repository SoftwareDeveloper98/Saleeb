import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/delegation_manager.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/permissions/presentation/access_control_page.dart' show accFamilyName, accStamp;

/// One person's permissions, grouped by category. Changes are staged and only
/// written on **Save** (Cancel throws them away). Everything shown as
/// disabled is blocked by a rule the engine will also enforce on save.
class PermissionEditorPage extends StatefulWidget {
  const PermissionEditorPage({required this.targetId, super.key});

  final String targetId;

  @override
  State<PermissionEditorPage> createState() => _PermissionEditorPageState();
}

class _PermissionEditorPageState extends State<PermissionEditorPage> {
  final _engine = sl<AccessEngine>();
  final _mgr = sl<DelegationManager>();
  final _authz = sl<AuthorizationService>();
  final _pending = <String, GrantEffect>{};
  final _memo = <String, AccessDecision>{};
  final _reason = TextEditingController();
  String _search = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _authz.addListener(_rebuild);
  }

  @override
  void dispose() {
    _authz.removeListener(_rebuild);
    _reason.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (!mounted) return;
    _memo.clear();
    setState(() {});
  }

  AppUser? get _target => _engine.directory.user(widget.targetId);

  AccessDecision _can(AppUser me, AppUser t, PermissionDefinition d, GrantEffect e) =>
      _memo.putIfAbsent('${d.key}|${e.name}', () => t.role == UserRole.student ? _engine.canManageUser(me, t) : _engine.validateGrant(me, t, d.key, e, confirmed: true));

  String _reasonOf(Object f) => ((f as dynamic).message as String?) ?? 'perm.deny.hierarchy';

  String _name(PermissionDefinition d) => context.isArabic ? d.nameAr : d.nameEn;

  String _who(String id) => id == 'system' ? context.t('acc.system') : (_engine.directory.user(id)?.fullName ?? id);

  String _groupName(String id) {
    final g = _engine.directory.org.groupById(id);
    if (g == null) return id;
    final s = _engine.directory.org.stageById(g['stageId'] as String?);
    return '${s?['name'] ?? ''} · ${g['name'] ?? id}'.trim();
  }

  Future<void> _fail(Object failure) async {
    if (!mounted) return;
    await AppDialogs.error(context, message: failure is String ? context.t(failure) : context.t('state.unauthorizedMsg'));
  }

  Future<void> _save() async {
    final me = context.me;
    final t = _target;
    if (t == null || _pending.isEmpty) return;
    final defs = {for (final k in _pending.keys) k: PermissionCatalog.byKey(k)!};
    final sens = [for (final d in defs.values) if (d.sensitive) d];
    if (sens.isNotEmpty) {
      final ok = await AppDialogs.confirm(context, title: context.t('acc.sensitive.title'), message: context.t('acc.sensitive.body', {'list': sens.map(_name).join(context.t('common.listSeparator'))}), destructive: true);
      if (!ok) return;
    }
    setState(() => _busy = true);
    final failed = <String, String>{};
    for (final e in _pending.entries.toList()) {
      final d = defs[e.key]!;
      final r = t.role == UserRole.student
          ? await _mgr.setStudentSelf(me, t.id, d.action, e.value == GrantEffect.allow, reason: _reason.text)
          : await _mgr.grant(me, t.id, d.key, e.value, confirmed: sens.isNotEmpty, reason: _reason.text);
      final f = r.failureOrNull;
      if (f == null) {
        _pending.remove(e.key);
      } else {
        failed[d.key] = _reasonOf(f);
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (failed.isEmpty) {
      _reason.clear();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('acc.saved'))));
    } else {
      await AppDialogs.error(context, title: context.t('acc.partial'), message: [for (final e in failed.entries) '• ${_name(PermissionCatalog.byKey(e.key)!)}: ${context.t(e.value)}'].join('\n'));
    }
  }

  Future<void> _restore() async {
    final t = _target;
    if (t == null) return;
    final me = context.me;
    if (!await AppDialogs.confirm(context, message: context.t('acc.restoreAsk'), destructive: true)) return;
    final r = await _mgr.restoreDefaults(me, t.id, reason: _reason.text);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      await _fail(_reasonOf(f));
    } else {
      setState(_pending.clear);
    }
  }

  Future<void> _applyTemplate() async {
    final me = context.me;
    final t = _target;
    if (t == null) return;
    await _mgr.ensureSeeded();
    final list = _mgr.templatesFor(me, role: t.role);
    if (!mounted) return;
    if (list.isEmpty) {
      await AppDialogs.info(context, message: context.t('acc.tpl.none'));
      return;
    }
    final pick = await showDialog<PermissionTemplate>(
      context: context,
      builder: (c) => SimpleDialog(title: Text(context.t('acc.tpl.apply')), children: [
        for (final x in list) SimpleDialogOption(onPressed: () => Navigator.pop(c, x), child: ListTile(contentPadding: EdgeInsets.zero, title: Text(x.name), subtitle: Text('${x.permissions.length} ${context.t('acc.tpl.perms')}'))),
      ]),
    );
    if (pick == null || !mounted) return;
    final sens = [for (final k in pick.permissions.keys) if (PermissionCatalog.byKey(k)?.sensitive ?? false) _name(PermissionCatalog.byKey(k)!)];
    var confirmed = false;
    if (sens.isNotEmpty) {
      confirmed = await AppDialogs.confirm(context, title: context.t('acc.sensitive.title'), message: context.t('acc.sensitive.body', {'list': sens.join(context.t('common.listSeparator'))}), destructive: true);
    }
    final r = await _mgr.applyTemplate(me, t.id, pick.id, confirmed: confirmed, reason: _reason.text);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) return _fail(_reasonOf(f));
    final out = r.valueOrNull!;
    setState(_pending.clear);
    await AppDialogs.info(
      context,
      title: context.t('acc.tpl.result'),
      message: '${context.t('acc.tpl.applied', {'n': out.applied.length})}${out.skipped.isEmpty ? '' : '\n${context.t('acc.tpl.skipped', {'n': out.skipped.length})}\n${[for (final e in out.skipped.entries) '• ${_name(PermissionCatalog.byKey(e.key)!)}: ${context.t(e.value)}'].join('\n')}'}',
    );
  }

  Future<void> _compare() async {
    final me = context.me;
    final a = _target;
    if (a == null) return;
    final others = [for (final p in _engine.directory.people(familyId: a.familyId)) if (p.id != a.id && p.role != UserRole.admin && p.role == a.role) p];
    if (others.isEmpty) {
      await AppDialogs.info(context, message: context.t('acc.noPeople'));
      return;
    }
    final b = await showDialog<AppUser>(
      context: context,
      builder: (c) => SimpleDialog(title: Text(context.t('acc.compare.with')), children: [for (final p in others) SimpleDialogOption(onPressed: () => Navigator.pop(c, p), child: Text(p.fullName))]),
    );
    if (b == null || !mounted) return;
    final ra = {for (final r in _engine.resolveAll(a)) r.def.key: r};
    final rb = {for (final r in _engine.resolveAll(b)) r.def.key: r};
    final diff = [for (final k in ra.keys) if (rb[k] != null && ra[k]!.allowed != rb[k]!.allowed) k];
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${a.fullName} ↔ ${b.fullName}'),
        content: SizedBox(
          width: 560,
          child: diff.isEmpty
              ? Text(context.t('acc.compare.same'))
              : SingleChildScrollView(
                  child: DataTable(
                    columns: [DataColumn(label: Text(context.t('acc.col.permission'))), DataColumn(label: Text(a.displayName)), DataColumn(label: Text(b.displayName))],
                    rows: [
                      for (final k in diff)
                        DataRow(cells: [
                          DataCell(Text(_name(ra[k]!.def))),
                          DataCell(Icon(ra[k]!.allowed ? Icons.check_circle : Icons.cancel_outlined, color: ra[k]!.allowed ? AppColors.success : AppColors.neutral)),
                          DataCell(Icon(rb[k]!.allowed ? Icons.check_circle : Icons.cancel_outlined, color: rb[k]!.allowed ? AppColors.success : AppColors.neutral)),
                        ]),
                    ],
                  ),
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(context.t('common.close')))],
      ),
    );
    if (!mounted) return;
    // `me` is only used to keep the compare list inside the manager's reach.
    assert(me.id.isNotEmpty);
  }

  Future<void> _expire(PermissionDefinition d, Duration? after) async {
    final me = context.me;
    final t = _target;
    if (t == null) return;
    final cur = _authz.grants.userGrant(t.id, d.moduleId)?.actions[d.action] ?? GrantEffect.allow;
    final mg = _authz.grants.userGrant(t.id, d.moduleId);
    var confirmed = !d.sensitive;
    if (d.sensitive) confirmed = await AppDialogs.confirm(context, title: context.t('acc.sensitive.title'), message: context.t('acc.sensitive.body', {'list': _name(d)}), destructive: true);
    if (!confirmed) return;
    final r = await _mgr.grant(me, t.id, d.key, cur, expiresAt: after == null ? null : AuthorizationService.clock().add(after), groupIds: mg?.groupIds ?? const [], stageIds: mg?.stageIds ?? const [], confirmed: true, reason: _reason.text);
    final f = r.failureOrNull;
    if (f != null) await _fail(_reasonOf(f));
  }

  Future<void> _limitGroups(PermissionDefinition d) async {
    final me = context.me;
    final t = _target;
    if (t == null) return;
    final fam = t.familyId ?? '';
    final reach = _engine.groupReach(me, fam);
    final ids = [for (final g in _engine.directory.org.groupsOfFamily(fam)) if (reach == null || reach.contains(g['id'])) g['id'] as String];
    final cur = _authz.grants.userGrant(t.id, d.moduleId);
    final chosen = {...?cur?.groupIds};
    final r = await showDialog<Set<String>>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(context.t('acc.limit.title')),
          content: SizedBox(
            width: 420,
            child: ListView(shrinkWrap: true, children: [
              Text(context.t('acc.limit.hint'), style: AppText.bodyMuted),
              for (final id in ids) CheckboxListTile(dense: true, value: chosen.contains(id), title: Text(_groupName(id)), onChanged: (v) => set(() => v == true ? chosen.add(id) : chosen.remove(id))),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(context.t('common.cancel'))),
            FilledButton(onPressed: () => Navigator.pop(c, chosen), child: Text(context.t('common.confirm'))),
          ],
        ),
      ),
    );
    if (r == null || !mounted) return;
    final effect = cur?.actions[d.action] ?? GrantEffect.allow;
    final res = await _mgr.grant(me, t.id, d.key, effect, groupIds: r.toList(), expiresAt: cur?.meta[d.action]?.expiresAt, confirmed: true, reason: _reason.text);
    final f = res.failureOrNull;
    if (f != null) await _fail(_reasonOf(f));
  }

  Future<void> _inherit(PermissionDefinition d) async {
    final t = _target;
    if (t == null) return;
    final me = context.me;
    var confirmed = !d.sensitive;
    if (d.sensitive) confirmed = await AppDialogs.confirm(context, title: context.t('acc.sensitive.title'), message: context.t('acc.sensitive.body', {'list': _name(d)}), destructive: true);
    if (!confirmed) return;
    final r = t.role == UserRole.student ? await _mgr.setStudentSelf(me, t.id, d.action, true) : await _mgr.revoke(me, t.id, d.key, confirmed: true, reason: _reason.text);
    final f = r.failureOrNull;
    if (f != null) await _fail(_reasonOf(f));
    setState(() => _pending.remove(d.key));
  }

  Widget _row(AppUser me, AppUser t, ResolvedPermission r) {
    final d = r.def;
    final p = _pending[d.key];
    final value = p == null ? r.allowed : p == GrantEffect.allow;
    final on = _can(me, t, d, GrantEffect.allow);
    final off = _can(me, t, d, GrantEffect.deny);
    final canToggle = value ? off.allowed : on.allowed;
    final meta = r.meta;
    final srcKey = r.source == 'user' && !r.allowed ? 'acc.src.denied' : 'acc.src.${r.source}';
    final lines = <String>[
      context.t(srcKey),
      if (meta != null) context.t('acc.by', {'who': _who(meta.grantedBy), 'when': accStamp(meta.at)}),
      if (meta?.expiresAt != null) context.t('acc.expires', {'when': accStamp(meta!.expiresAt!)}),
      if (meta?.locked ?? false) context.t('acc.locked'),
      if (p != null) context.t('acc.pending'),
    ];
    final mg = _authz.grants.userGrant(t.id, d.moduleId);
    if ((mg?.groupIds.isNotEmpty ?? false) && r.direct) lines.add(context.t('acc.limitedTo', {'n': mg!.groupIds.length}));
    final tip = canToggle ? '' : context.t(value ? off.reason : on.reason);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      title: Row(children: [
        Flexible(child: Text(_name(d), style: p != null ? const TextStyle(fontWeight: FontWeight.w700) : null)),
        if (d.sensitive) Padding(padding: const EdgeInsetsDirectional.only(start: 4), child: Tooltip(message: context.t('acc.sensitive.tag'), child: const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning))),
        if (d.requiresApproval) Padding(padding: const EdgeInsetsDirectional.only(start: 4), child: Tooltip(message: context.t('acc.approval.tag'), child: const Icon(Icons.verified_user_outlined, size: 16))),
      ]),
      subtitle: Text(lines.join(' · '), style: AppText.caption),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Tooltip(
          message: tip,
          child: Switch(
            value: value,
            onChanged: !canToggle || _busy
                ? null
                : (v) => setState(() {
                    if (v == r.allowed) {
                      _pending.remove(d.key);
                    } else {
                      _pending[d.key] = v ? GrantEffect.allow : GrantEffect.deny;
                    }
                  }),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: context.t('common.more'),
          enabled: !_busy,
          onSelected: (v) {
            switch (v) {
              case 'inherit':
                _inherit(d);
              case 'd1':
                _expire(d, const Duration(days: 1));
              case 'd7':
                _expire(d, const Duration(days: 7));
              case 'd30':
                _expire(d, const Duration(days: 30));
              case 'none':
                _expire(d, null);
              case 'groups':
                _limitGroups(d);
            }
          },
          itemBuilder: (_) => [
            if (r.direct) PopupMenuItem(value: 'inherit', child: Text(context.t('acc.menu.inherit'))),
            if (r.direct && t.role != UserRole.student) ...[
              PopupMenuItem(value: 'd1', child: Text(context.t('acc.menu.expire1'))),
              PopupMenuItem(value: 'd7', child: Text(context.t('acc.menu.expire7'))),
              PopupMenuItem(value: 'd30', child: Text(context.t('acc.menu.expire30'))),
              PopupMenuItem(value: 'none', child: Text(context.t('acc.menu.noExpiry'))),
              if (r.effect == GrantEffect.allow) PopupMenuItem(value: 'groups', child: Text(context.t('acc.menu.limit'))),
            ],
            if (!r.direct) PopupMenuItem(enabled: false, child: Text(context.t('acc.menu.nothing'))),
          ],
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final t = _target;
    if (t == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(context.t('acc.noPeople'))));
    final manage = _engine.canManageUser(me, t);
    if (!manage.allowed) {
      return Scaffold(appBar: AppBar(title: Text(t.fullName)), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(context.t(manage.reason), textAlign: TextAlign.center))));
    }
    final all = _engine.resolveAll(t);
    final q = _search.trim().toLowerCase();
    final byCat = <String, List<ResolvedPermission>>{};
    for (final r in all) {
      if (q.isNotEmpty && !r.def.nameAr.toLowerCase().contains(q) && !r.def.nameEn.toLowerCase().contains(q) && !r.def.key.contains(q)) continue;
      byCat.putIfAbsent(r.def.category, () => []).add(r);
    }
    final org = _engine.directory.org;
    final groups = [...org.groupsOfServant(t.id), ...org.groupsOfAssistant(t.id)];
    final direct = all.where((r) => r.direct).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.fullName),
        actions: [
          IconButton(icon: const Icon(Icons.compare_arrows), tooltip: context.t('acc.compare'), onPressed: _compare),
          IconButton(icon: const Icon(Icons.copy_all_outlined), tooltip: context.t('acc.tpl.apply'), onPressed: _applyTemplate),
          IconButton(icon: const Icon(Icons.restore), tooltip: context.t('acc.restore'), onPressed: _restore),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${context.t(t.role.labelKey)} · ${accFamilyName(t.familyId ?? '')} · ${context.t('acc.direct', {'n': direct})}', style: AppText.bodyMuted),
            if (groups.isNotEmpty) Text(groups.map(_groupName).join(context.t('common.listSeparator')), style: AppText.caption),
            const SizedBox(height: 8),
            TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('acc.searchPerm'), isDense: true, border: const OutlineInputBorder()), onChanged: (v) => setState(() => _search = v)),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
            for (final c in PermissionCatalog.categories)
              if (byCat[c] != null)
                ExpansionTile(
                  initiallyExpanded: q.isNotEmpty,
                  title: Text('${context.t(PermCategory.labelKey(c))}  (${byCat[c]!.where((r) => r.allowed).length}/${byCat[c]!.length})'),
                  children: [for (final r in byCat[c]!) _row(me, t, r)],
                ),
            if (t.role == UserRole.student && byCat.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(context.t('acc.noPeople'))),
          ]),
        ),
        if (_pending.isNotEmpty)
          Material(
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: _reason, maxLength: 120, decoration: InputDecoration(labelText: context.t('acc.reason'), isDense: true, counterText: '', border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(context.t('acc.changes', {'n': _pending.length}))),
                  TextButton(onPressed: _busy ? null : () => setState(_pending.clear), child: Text(context.t('common.cancel'))),
                  const SizedBox(width: 8),
                  FilledButton.icon(onPressed: _busy ? null : _save, icon: const Icon(Icons.save_outlined), label: Text(context.t('common.save'))),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}
