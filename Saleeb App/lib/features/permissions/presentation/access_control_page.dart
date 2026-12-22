import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/delegation_manager.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/permissions/presentation/permission_editor_page.dart';

String accStamp(DateTime t) {
  final l = t.toLocal();
  String two(int n) => localizeDigits(n.toString().padLeft(2, '0'));
  return '${localizeDigits(l.year.toString())}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

String accFamilyName(String id) {
  final cached = familyNameCache[id];
  if (cached != null) return cached;
  return id;
}

/// Delegated permission management for everybody who may manage someone:
/// the Admin (all families), a Secretary (her family), an Assistant Secretary
/// (servants of her groups) and a Servant who was given the authority.
///
/// The screen only *shows and proposes*; every change goes through
/// [DelegationManager], which re-checks every rule.
class AccessControlPage extends StatefulWidget {
  const AccessControlPage({super.key});

  @override
  State<AccessControlPage> createState() => _AccessControlPageState();
}

class _AccessControlPageState extends State<AccessControlPage> {
  final _engine = sl<AccessEngine>();
  final _mgr = sl<DelegationManager>();
  final _authz = sl<AuthorizationService>();

  String? _family;
  String _query = '';
  UserRole? _role;

  @override
  void initState() {
    super.initState();
    _authz.addListener(_rebuild);
    _mgr.ensureSeeded().then((_) => _mgr.sweepExpired());
  }

  @override
  void dispose() {
    _authz.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Widget _framed(Widget child) {
    if (context.findAncestorWidgetOfExactType<Scaffold>() != null) return child;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('acc.title'))),
      body: SafeArea(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final admin = me.role == UserRole.admin;
    final verdict = _engine.hasPermission(me, 'permissions.view');
    if (!verdict.allowed) return _framed(_AccessDenied(reason: verdict.reason));
    final families = _engine.familiesOf(me).toList()..sort();
    _family ??= admin ? (families.isEmpty ? null : families.first) : me.familyId;
    final tabs = [
      (context.t('acc.tab.people'), Icons.groups_outlined),
      (context.t('acc.tab.templates'), Icons.copy_all_outlined),
      if (admin) (context.t('acc.tab.policy'), Icons.tune),
      (context.t('acc.tab.audit'), Icons.history),
    ];
    return _framed(DefaultTabController(
      length: tabs.length,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            Expanded(child: Text(context.t('acc.title'), style: AppText.h1)),
            if (admin && families.length > 1)
              DropdownButton<String>(
                value: _family,
                items: [for (final f in families) DropdownMenuItem(value: f, child: Text(accFamilyName(f)))],
                onChanged: (v) => setState(() => _family = v),
              ),
          ]),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TabBar(isScrollable: true, tabs: [for (final t in tabs) Tab(icon: Icon(t.$2, size: 18), text: t.$1)]),
        ),
        Expanded(
          child: TabBarView(children: [
            _PeopleTab(family: _family, query: _query, role: _role, onQuery: (v) => setState(() => _query = v), onRole: (r) => setState(() => _role = r)),
            _TemplatesTab(family: _family),
            if (admin) _PolicyTab(family: _family),
            _AuditTab(family: _family),
          ]),
        ),
      ]),
    ));
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.lock_outline, size: 48),
        const SizedBox(height: 12),
        Text(context.t('acc.denied.title'), style: AppText.h2, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(context.t(reason), style: AppText.bodyMuted, textAlign: TextAlign.center),
      ]),
    ),
  );
}

// ───────────────────────────────────────────────────────── people

class _PeopleTab extends StatelessWidget {
  const _PeopleTab({required this.family, required this.query, required this.role, required this.onQuery, required this.onRole});

  final String? family;
  final String query;
  final UserRole? role;
  final ValueChanged<String> onQuery;
  final ValueChanged<UserRole?> onRole;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final engine = sl<AccessEngine>();
    if (family == null) return Center(child: Text(context.t('acc.noFamily')));
    final all = [
      for (final p in engine.directory.people(familyId: family))
        if (p.role != UserRole.admin && p.id != me.id && AccessEngine.rank(p.role) < AccessEngine.rank(me.role) + (me.role == UserRole.admin ? 1 : 0)) p,
    ];
    final q = query.trim().toLowerCase();
    final shown = [
      for (final p in all)
        if ((role == null || p.role == role) && (q.isEmpty || p.fullName.toLowerCase().contains(q) || p.id.toLowerCase().contains(q))) p,
    ]..sort((a, b) {
      final r = AccessEngine.rank(b.role).compareTo(AccessEngine.rank(a.role));
      return r != 0 ? r : a.fullName.compareTo(b.fullName);
    });
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('acc.search'), isDense: true, border: const OutlineInputBorder()), onChanged: onQuery),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              ChoiceChip(label: Text(context.t('acc.allRoles')), selected: role == null, onSelected: (_) => onRole(null)),
              for (final r in [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student])
                Padding(padding: const EdgeInsetsDirectional.only(start: 6), child: ChoiceChip(label: Text(context.t(r.labelKey)), selected: role == r, onSelected: (_) => onRole(r))),
            ]),
          ),
        ]),
      ),
      Expanded(
        child: shown.isEmpty
            ? Center(child: Text(context.t('acc.noPeople'), style: AppText.bodyMuted))
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: shown.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final p = shown[i];
                  final d = engine.canManageUser(me, p);
                  final direct = sl<AuthorizationService>().grants.users[p.id]?.values.fold<int>(0, (a, g) => a + g.actions.length) ?? 0;
                  return ListTile(
                    enabled: d.allowed,
                    leading: CircleAvatar(child: Text(p.fullName.isEmpty ? '?' : p.fullName.characters.first)),
                    title: Text(p.fullName),
                    subtitle: Text(d.allowed ? '${context.t(p.role.labelKey)} · ${context.t('acc.direct', {'n': direct})}' : '${context.t(p.role.labelKey)} · ${context.t(d.reason)}'),
                    trailing: d.allowed
                        ? const DirectionalIcon(Icons.chevron_right)
                        : const Icon(Icons.lock_outline),
                    onTap: d.allowed ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PermissionEditorPage(targetId: p.id))) : null,
                  );
                },
              ),
      ),
    ]);
  }
}

// ───────────────────────────────────────────────────────── templates

class _TemplatesTab extends StatefulWidget {
  const _TemplatesTab({required this.family});

  final String? family;

  @override
  State<_TemplatesTab> createState() => _TemplatesTabState();
}

class _TemplatesTabState extends State<_TemplatesTab> {
  final _mgr = sl<DelegationManager>();
  final _authz = sl<AuthorizationService>();

  @override
  void initState() {
    super.initState();
    _authz.addListener(_r);
  }

  @override
  void dispose() {
    _authz.removeListener(_r);
    super.dispose();
  }

  void _r() {
    if (mounted) setState(() {});
  }

  Future<void> _edit(PermissionTemplate? t) async {
    final me = context.me;
    final result = await showDialog<PermissionTemplate>(context: context, builder: (_) => _TemplateDialog(initial: t, family: widget.family ?? '', me: me));
    if (result == null || !mounted) return;
    final r = await _mgr.saveTemplate(me, result);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) await AppDialogs.failure(context, f);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final list = _mgr.templatesFor(me).where((t) => me.role != UserRole.admin || t.familyId.isEmpty || t.familyId == widget.family).toList();
    final canMake = me.role == UserRole.admin || _mgr.templatesFor(me).isNotEmpty || me.role == UserRole.secretary;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canMake ? FloatingActionButton.extended(onPressed: () => _edit(null), icon: const Icon(Icons.add), label: Text(context.t('acc.tpl.new'))) : null,
      body: list.isEmpty
          ? Center(child: Text(context.t('acc.tpl.none'), style: AppText.bodyMuted))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final t = list[i];
                final editable = me.role == UserRole.admin || (t.familyId == me.familyId && AccessEngine.rank(UserRole.fromId(t.role)) < AccessEngine.rank(me.role));
                return Card(
                  child: ListTile(
                    title: Text(t.name),
                    subtitle: Text('${context.t(UserRole.fromId(t.role).labelKey)} · ${t.permissions.length} ${context.t('acc.tpl.perms')} · ${t.familyId.isEmpty ? context.t('acc.tpl.global') : accFamilyName(t.familyId)}${t.description.isEmpty ? '' : '\n${t.description}'}'),
                    isThreeLine: t.description.isNotEmpty,
                    trailing: editable
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(icon: const Icon(Icons.edit_outlined), tooltip: context.t('common.edit'), onPressed: () => _edit(t)),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              tooltip: context.t('common.delete'),
                              onPressed: () async {
                                if (!await AppDialogs.confirm(context, message: context.t('acc.tpl.deleteAsk', {'name': t.name}), destructive: true)) return;
                                await _mgr.deleteTemplate(me, t.id);
                              },
                            ),
                          ])
                        : null,
                  ),
                );
              },
            ),
    );
  }
}

class _TemplateDialog extends StatefulWidget {
  const _TemplateDialog({required this.initial, required this.family, required this.me});

  final PermissionTemplate? initial;
  final String family;
  final AppUser me;

  @override
  State<_TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<_TemplateDialog> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _desc = TextEditingController(text: widget.initial?.description ?? '');
  late String _role = widget.initial?.role ?? _roles.first.id;
  late final Set<String> _keys = {...?widget.initial?.permissions.entries.where((e) => e.value == GrantEffect.allow).map((e) => e.key)};
  late bool _global = widget.initial == null ? widget.me.role == UserRole.admin && false : widget.initial!.familyId.isEmpty;

  List<UserRole> get _roles => [for (final r in [UserRole.assistantSecretary, UserRole.servant, UserRole.student, UserRole.secretary]) if (AccessEngine.rank(r) < AccessEngine.rank(widget.me.role) + (widget.me.role == UserRole.admin ? 1 : 0)) r];

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = sl<AccessEngine>();
    final role = UserRole.fromId(_role);
    final defs = [
      for (final d in PermissionCatalog.all)
        if (d.appliesTo(role) && (widget.me.role == UserRole.admin || (d.delegatable && !d.requiresApproval && engine.authzHolds(widget.me, d)))) d,
    ];
    return AlertDialog(
      title: Text(context.t(widget.initial == null ? 'acc.tpl.new' : 'acc.tpl.edit')),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: _name, maxLength: 80, decoration: InputDecoration(labelText: context.t('acc.tpl.name'))),
            TextField(controller: _desc, decoration: InputDecoration(labelText: context.t('acc.tpl.desc'))),
            const SizedBox(height: 8),
            if (widget.initial == null)
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: InputDecoration(labelText: context.t('acc.tpl.role')),
                items: [for (final r in _roles) DropdownMenuItem(value: r.id, child: Text(context.t(r.labelKey)))],
                onChanged: (v) => setState(() {
                  _role = v ?? _role;
                  _keys.clear();
                }),
              ),
            if (widget.me.role == UserRole.admin && widget.initial == null)
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acc.tpl.global')), value: _global, onChanged: (v) => setState(() => _global = v)),
            const Divider(),
            for (final c in PermissionCatalog.categories)
              if (defs.any((d) => d.category == c))
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('${context.t(PermCategory.labelKey(c))} (${defs.where((d) => d.category == c && _keys.contains(d.key)).length})'),
                  children: [
                    for (final d in defs.where((d) => d.category == c))
                      CheckboxListTile(
                        dense: true,
                        value: _keys.contains(d.key),
                        title: Text(context.isArabic ? d.nameAr : d.nameEn),
                        secondary: d.sensitive ? const Icon(Icons.warning_amber_rounded, size: 18) : null,
                        onChanged: (v) => setState(() => v == true ? _keys.add(d.key) : _keys.remove(d.key)),
                      ),
                  ],
                ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        FilledButton(
          onPressed: () {
            final i = widget.initial;
            Navigator.pop(
              context,
              PermissionTemplate(
                id: i?.id ?? '',
                name: _name.text,
                role: _role,
                familyId: i != null ? i.familyId : (_global && widget.me.role == UserRole.admin ? '' : (widget.me.role == UserRole.admin ? widget.family : (widget.me.familyId ?? ''))),
                permissions: {for (final k in _keys) k: GrantEffect.allow},
                description: _desc.text,
                createdBy: widget.me.id,
                updatedAt: DateTime.now(),
              ),
            );
          },
          child: Text(context.t('common.save')),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────── policy (Admin)

class _PolicyTab extends StatefulWidget {
  const _PolicyTab({required this.family});

  final String? family;

  @override
  State<_PolicyTab> createState() => _PolicyTabState();
}

class _PolicyTabState extends State<_PolicyTab> {
  final _authz = sl<AuthorizationService>();
  Set<String>? _modules; // null = all
  bool _students = false;
  Set<String> _locked = {};
  String? _loadedFor;

  void _load() {
    final f = widget.family;
    if (f == _loadedFor) return;
    _loadedFor = f;
    final p = _authz.grants.policyOf(f);
    _modules = p?.allowedModules?.toSet();
    _students = p?.studentPermissionsEnabled ?? false;
    _locked = {...?p?.lockedDeny};
  }

  Future<void> _lockPicker() async {
    final chosen = {..._locked};
    final r = await showDialog<Set<String>>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: Text(context.t('acc.pol.locked')),
          content: SizedBox(
            width: 480,
            child: ListView(shrinkWrap: true, children: [
              for (final d in PermissionCatalog.all)
                if (d.moduleId != PermissionCatalog.selfModule)
                  CheckboxListTile(dense: true, value: chosen.contains(d.key), title: Text(context.isArabic ? d.nameAr : d.nameEn), subtitle: Text(context.t('perm.m.${d.moduleId}')), onChanged: (v) => set(() => v == true ? chosen.add(d.key) : chosen.remove(d.key))),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
            FilledButton(onPressed: () => Navigator.pop(context, chosen), child: Text(context.t('common.confirm'))),
          ],
        ),
      ),
    );
    if (r != null) setState(() => _locked = r);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.family;
    if (f == null) return const SizedBox.shrink();
    _load();
    final prev = _authz.grants.policyOf(f);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(context.t('acc.pol.title', {'family': accFamilyName(f)}), style: AppText.h2),
      const SizedBox(height: 4),
      Text(context.t('acc.pol.hint'), style: AppText.bodyMuted),
      const SizedBox(height: 12),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acc.pol.students')), subtitle: Text(context.t('acc.pol.studentsHint')), value: _students, onChanged: (v) => setState(() => _students = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acc.pol.allModules')), value: _modules == null, onChanged: (v) => setState(() => _modules = v ? null : {for (final m in ManagementCatalog.modules) m.id})),
      if (_modules != null)
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final m in ManagementCatalog.modules)
            if (m.id != 'permissions') FilterChip(label: Text(context.t('perm.m.${m.id}')), selected: _modules!.contains(m.id), onSelected: (v) => setState(() => v ? _modules!.add(m.id) : _modules!.remove(m.id))),
        ]),
      const SizedBox(height: 12),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.block),
        title: Text(context.t('acc.pol.locked')),
        subtitle: Text(context.t('acc.pol.lockedCount', {'n': _locked.length})),
        trailing: OutlinedButton(onPressed: _lockPicker, child: Text(context.t('common.edit'))),
      ),
      const SizedBox(height: 12),
      Row(children: [
        FilledButton.icon(
          icon: const Icon(Icons.save_outlined),
          label: Text(context.t('common.save')),
          onPressed: () async {
            final r = await sl<DelegationManager>().setPolicy(context.me, f, FamilyPermissionPolicy(familyId: f, allowedModules: _modules?.toList(), delegation: prev?.delegation ?? const {}, studentPermissionsEnabled: _students, lockedDeny: _locked.toList()));
            if (!context.mounted) return;
            final fail = r.failureOrNull;
            if (fail != null) {
              await AppDialogs.failure(context, fail);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('acc.saved'))));
            }
          },
        ),
        const SizedBox(width: 8),
        TextButton(onPressed: () => setState(() => _loadedFor = null), child: Text(context.t('common.cancel'))),
      ]),
    ]);
  }
}

// ───────────────────────────────────────────────────────── audit

class _AuditTab extends StatelessWidget {
  const _AuditTab({required this.family});

  final String? family;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final engine = sl<AccessEngine>();
    final mine = engine.familiesOf(me);
    final rows = [
      for (final a in sl<AuthorizationService>().grants.audit)
        if (a.action.isNotEmpty && (a.familyId.isEmpty ? me.role == UserRole.admin : mine.contains(a.familyId)) && (family == null || a.familyId.isEmpty || a.familyId == family)) a,
    ];
    if (rows.isEmpty) return Center(child: Text(context.t('acc.audit.none'), style: AppText.bodyMuted));
    String who(String id) => id == 'system' ? context.t('acc.system') : (engine.directory.user(id)?.fullName ?? id);
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final a = rows[i];
        final d = PermissionCatalog.byKey(a.permissionKey);
        final target = a.target.startsWith('user:') ? who(a.target.substring(5)) : '';
        return ListTile(
          dense: true,
          leading: Icon(switch (a.action) {
            'grant' => Icons.add_circle_outline,
            'revoke' => Icons.remove_circle_outline,
            'deny' => Icons.block,
            'restore' => Icons.restore,
            'template' => Icons.copy_all_outlined,
            'expire' => Icons.timer_off_outlined,
            'override' => Icons.gavel,
            'policy' => Icons.tune,
            _ => Icons.edit_note,
          }),
          title: Text('${context.t('acc.act.${a.action}')} · ${d == null ? a.permissionKey : (context.isArabic ? d.nameAr : d.nameEn)}'),
          subtitle: Text('${who(a.actorId)}${target.isEmpty ? '' : ' ${context.l10n.inlineArrow} $target'} · ${a.previous.isEmpty ? '' : '${a.previous} ${context.l10n.inlineArrow} '}${a.next}${a.reason.isEmpty ? '' : ' · ${a.reason}'}'),
          trailing: Text(accStamp(a.at), style: AppText.caption),
        );
      },
    );
  }
}
