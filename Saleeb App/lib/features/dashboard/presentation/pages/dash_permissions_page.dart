import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/management_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_catalog.dart';
import 'package:saleeb_app/core/permissions/permission_grants.dart';
import 'package:saleeb_app/core/permissions/permission_manager.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

/// One editable area on this page: a management module for staff, or the
/// students' own-account abilities.
class _Area {
  const _Area({required this.id, required this.labelKey, required this.icon, required this.actions, required this.scoped});

  final String id;
  final String labelKey;
  final IconData icon;
  final List<String> actions;

  /// Staff modules have a reach (family / church / all); student abilities don't.
  final bool scoped;

  static final staff = [
    for (final m in ManagementCatalog.modules) _Area(id: m.id, labelKey: m.labelKey, icon: m.icon, actions: m.actions, scoped: true),
  ];

  static const student = [
    _Area(
      id: PermissionCatalog.selfModule,
      labelKey: 'perm.m.student',
      icon: Icons.school_outlined,
      actions: PermissionCatalog.studentActions,
      scoped: false,
    ),
  ];
}

/// Admin: decide exactly what secretaries, assistant secretaries, servants
/// and students may do. Pick a role (rule for everyone holding it) or one
/// person (exception), then set each action to default / allow / deny and,
/// for staff, how far it reaches. Every change is saved on the server at once
/// and is enforced there; the affected users' tools refresh.
class DashPermissionsPage extends StatefulWidget {
  const DashPermissionsPage({super.key});

  @override
  State<DashPermissionsPage> createState() => _DashPermissionsPageState();
}

class _DashPermissionsPageState extends State<DashPermissionsPage> {
  final _authz = sl<AuthorizationService>();
  final _mgr = sl<PermissionManager>();

  bool _byUser = false;
  String _roleKey = UserRole.secretary.id;
  ManagedUser? _user;
  List<ManagedUser> _people = const [];
  List<Family> _families = const [];
  bool _loading = true;
  Failure? _loadError;

  /// Areas with a save in flight (their controls are disabled meanwhile).
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _authz.addListener(_rebuild);
    _load();
  }

  @override
  void dispose() {
    _authz.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final me = context.me;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    // Start from the server's latest workspace: every save sends the whole
    // document, so editing a stale copy could undo someone else's change.
    final fresh = await _mgr.refresh();
    final users = await sl<UserAdminRepository>().list(me);
    final fams = await sl<FamilyRepository>().families(me);
    if (!mounted) return;
    final error = fresh.failureOrNull ?? users.failureOrNull;
    setState(() {
      _loading = false;
      _loadError = error;
      final people = [for (final u in users.valueOrNull ?? const <ManagedUser>[]) if (u.role != UserRole.admin) u]
        ..sort((a, b) {
          final r = b.role.index.compareTo(a.role.index);
          return r != 0 ? r : a.fullName.compareTo(b.fullName);
        });
      _people = people;
      _families = fams.valueOrNull ?? const [];
      _user = _people.isEmpty ? null : _people.firstWhere((u) => u.id == _user?.id, orElse: () => _people.first);
    });
  }

  // ------------------------------------------------------------------ target

  UserRole get _targetRole {
    if (_byUser) return _user?.role ?? UserRole.servant;
    if (_roleKey.startsWith('custom:')) return UserRole.servant;
    return UserRole.fromId(_roleKey);
  }

  List<_Area> get _areas => _targetRole == UserRole.student ? _Area.student : _Area.staff;

  ModuleGrant _grantOf(String area) =>
      (_byUser ? _authz.grants.userGrant(_user?.id ?? '', area) : _authz.grants.roleGrant(_roleKey, area)) ?? const ModuleGrant();

  AppUser? get _asAppUser {
    final u = _user;
    if (u == null) return null;
    return AppUser(id: u.id, role: u.role, fullName: u.fullName, displayName: u.displayName, phone: u.phone, familyId: u.familyId, churchId: 'CH-001', classIds: u.classIds);
  }

  bool? _effective(AppUser? who, _Area area, String action) {
    if (who == null) return null;
    return area.scoped ? _authz.can(who, area.id, action) : _authz.canSelf(who, action);
  }

  Future<void> _write(String area, ModuleGrant g) async {
    if (_busy.contains(area)) return;
    final me = context.me;
    final user = _user;
    if (_byUser && user == null) return;
    setState(() => _busy.add(area));
    final Result<void> res = _byUser
        ? await _mgr.setUserGrant(me, user!.id, user.role, area, g)
        : await _mgr.setRoleGrant(me, _roleKey, area, g);
    if (!mounted) return;
    setState(() => _busy.remove(area));
    final f = res.failureOrNull;
    if (f != null) await AppDialogs.failure(context, f);
  }

  Future<void> _resetAll() async {
    final me = context.me;
    final ok = await AppDialogs.confirm(context, destructive: true, message: context.t('perm.resetConfirm'));
    if (!ok || !mounted) return;
    final res = await _mgr.resetAll(me);
    if (!mounted) return;
    final f = res.failureOrNull;
    if (f != null) await AppDialogs.failure(context, f);
  }

  // ------------------------------------------------------------------ widgets

  Widget _targetPanel(BuildContext context) {
    final roles = [
      for (final r in PermissionManager.grantableRoles) (r.id, context.t(r.labelKey)),
      for (final c in Rbac.customRoles) ('custom:${c.id}', context.isArabic ? c.nameAr : c.nameEn),
    ];
    if (!roles.any((r) => r.$1 == _roleKey)) _roleKey = UserRole.secretary.id;
    return Panel(
      title: context.t('perm.target'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(context.t('perm.byRole')), icon: const Icon(Icons.badge_outlined)),
              ButtonSegment(value: true, label: Text(context.t('perm.byUser')), icon: const Icon(Icons.person_outline)),
            ],
            selected: {_byUser},
            onSelectionChanged: (s) => setState(() => _byUser = s.first),
          ),
          const SizedBox(height: 12),
          if (!_byUser)
            DropdownButtonFormField<String>(
              key: const ValueKey('perm-role'),
              isExpanded: true,
              initialValue: _roleKey,
              decoration: InputDecoration(labelText: context.t('perm.role')),
              items: [for (final r in roles) DropdownMenuItem(value: r.$1, child: Text(r.$2, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _roleKey = v ?? _roleKey),
            )
          else if (_people.isEmpty)
            Text(context.t('perm.noStaff'), style: AppText.bodyMuted)
          else
            LayoutBuilder(
              builder: (context, c) => DropdownMenu<String>(
                key: const ValueKey('perm-user'),
                width: c.maxWidth,
                initialSelection: _user?.id,
                enableFilter: true,
                requestFocusOnTap: true,
                menuHeight: 360,
                label: Text(context.t('perm.user')),
                leadingIcon: const Icon(Icons.search),
                dropdownMenuEntries: [
                  for (final u in _people) DropdownMenuEntry(value: u.id, label: '${u.fullName} · ${context.t(u.role.labelKey)}'),
                ],
                onSelected: (v) {
                  if (v == null) return;
                  setState(() => _user = _people.firstWhere((u) => u.id == v));
                },
              ),
            ),
          const SizedBox(height: 8),
          Text(
            context.t(_targetRole == UserRole.student ? 'perm.studentHint' : (_byUser ? 'perm.userHint' : 'perm.roleHint')),
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  String _summary(BuildContext context, ModuleGrant g) {
    final allowed = g.actions.values.where((e) => e == GrantEffect.allow).length;
    final denied = g.actions.values.where((e) => e == GrantEffect.deny).length;
    if (allowed == 0 && denied == 0 && g.scope == null) return context.t('perm.summary.default');
    return context.t('perm.summary.counts', {'allowed': allowed, 'denied': denied});
  }

  Widget _areaCard(BuildContext context, _Area area) {
    final g = _grantOf(area.id);
    final busy = _busy.contains(area.id);
    final who = _byUser ? _asAppUser : null;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // A new key per target so switching role/person starts collapsed.
        key: PageStorageKey('perm-${_byUser ? _user?.id : _roleKey}-${area.id}'),
        initiallyExpanded: _areas.length == 1,
        leading: Icon(area.icon),
        title: Text(context.t(area.labelKey), style: AppText.h3),
        subtitle: Text(_summary(context, g), style: AppText.caption),
        trailing: busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AbsorbPointer(
            absorbing: busy,
            child: Opacity(
              opacity: busy ? 0.5 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      TextButton(
                        onPressed: () => _write(area.id, ModuleGrant(actions: {for (final a in area.actions) a: GrantEffect.allow}, scope: g.scope, familyIds: g.familyIds)),
                        child: Text(context.t('perm.full')),
                      ),
                      TextButton(
                        onPressed: () => _write(area.id, ModuleGrant(actions: {for (final a in area.actions) a: GrantEffect.deny}, scope: g.scope, familyIds: g.familyIds)),
                        child: Text(context.t('perm.none')),
                      ),
                      TextButton(onPressed: () => _write(area.id, const ModuleGrant()), child: Text(context.t('perm.clear'))),
                    ],
                  ),
                  for (final a in area.actions) _actionRow(context, area, g, a, who),
                  if (area.scoped) ..._scopeRows(context, area, g),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow(BuildContext context, _Area area, ModuleGrant g, String a, AppUser? who) {
    final eff = _effective(who, area, a);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          SizedBox(width: 190, child: Text(context.t(ManagementModule.actionLabelKey(area.id, a)), style: AppText.body)),
          SegmentedButton<int>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(value: 0, label: Text(context.t('perm.inherit'))),
              ButtonSegment(value: 1, label: Text(context.t('perm.allow'))),
              ButtonSegment(value: 2, label: Text(context.t('perm.deny'))),
            ],
            selected: {switch (g.effectOf(a)) { null => 0, GrantEffect.allow => 1, GrantEffect.deny => 2 }},
            onSelectionChanged: (s) => _write(area.id, g.withAction(a, switch (s.first) { 1 => GrantEffect.allow, 2 => GrantEffect.deny, _ => null })),
          ),
          if (eff != null) Pill(context.t(eff ? 'perm.effYes' : 'perm.effNo'), color: eff ? AppColors.success : AppColors.danger),
        ],
      ),
    );
  }

  List<Widget> _scopeRows(BuildContext context, _Area area, ModuleGrant g) {
    final scope = g.scope;
    return [
      const Divider(height: 24),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(context.t('perm.scope'), style: AppText.h3),
          SegmentedButton<Scope?>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(value: null, label: Text(context.t('perm.inherit'))),
              ButtonSegment(value: Scope.family, label: Text(context.t('perm.scope.family'))),
              ButtonSegment(value: Scope.church, label: Text(context.t('perm.scope.church'))),
              ButtonSegment(value: Scope.all, label: Text(context.t('perm.scope.all'))),
            ],
            selected: {scope},
            onSelectionChanged: (s) => _write(area.id, g.withScope(s.first, g.familyIds)),
          ),
        ],
      ),
      if (scope == Scope.family) ...[
        const SizedBox(height: 8),
        Text(context.t('perm.familiesHint'), style: AppText.caption),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final f in _families)
              FilterChip(
                label: Text(f.name),
                selected: g.familyIds.contains(f.id),
                onSelected: (on) => _write(area.id, g.withScope(Scope.family, on ? [...g.familyIds, f.id] : [...g.familyIds]..remove(f.id))),
              ),
          ],
        ),
      ],
    ];
  }

  Future<void> _showAudit() async {
    final log = _authz.grants.audit;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('perm.audit')),
        content: SizedBox(
          width: 520,
          child: log.isEmpty
              ? Text(ctx.t('perm.auditEmpty'))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: log.length.clamp(0, 40),
                  itemBuilder: (_, i) {
                    final e = log[i];
                    return ListTile(
                      dense: true,
                      title: Text('${e.target} · ${e.module}'),
                      subtitle: Text('${e.summary}\n${e.at.toLocal().toString().split('.').first}'),
                    );
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.close')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SkeletonScreen();
    final error = _loadError;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(AppDialogs.failureMessage(context, error), textAlign: TextAlign.center, style: AppText.bodyMuted),
              const SizedBox(height: 12),
              SecondaryButton(label: context.t('common.retry'), icon: Icons.refresh, onPressed: _load),
            ],
          ),
        ),
      );
    }
    final areas = _areas;
    final header = <Widget>[
      Text(context.t('dash.m.permissions'), style: AppText.h1),
      Text(context.t('perm.hint'), style: AppText.bodyMuted),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SecondaryButton(label: context.t('perm.audit'), icon: Icons.history, onPressed: _showAudit),
          SecondaryButton(label: context.t('perm.resetAll'), icon: Icons.restore_rounded, onPressed: _resetAll),
        ],
      ),
      const SizedBox(height: 12),
      _targetPanel(context),
      const SizedBox(height: 12),
    ];
    // Built lazily: only the visible cards exist, and a card's controls only
    // while it is expanded (there are 200+ actions across the modules).
    return SaleebRefresh(
      onRefresh: _load,
      child: ListView.builder(
        itemCount: header.length + areas.length + 1,
        itemBuilder: (context, i) {
          if (i < header.length) return header[i];
          final j = i - header.length;
          if (j == areas.length) return const SizedBox(height: 24);
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: _areaCard(context, areas[j]));
        },
      ),
    );
  }
}
