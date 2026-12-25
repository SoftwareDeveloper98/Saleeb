import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/auth/rbac_store.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_users_page.dart' show showAppSnackSafe;
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/dashboard/domain/dashboard_domain.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/settings/presentation/widgets/about_info_panel.dart';
import 'package:saleeb_app/features/staff/domain/staff_domain.dart';

/// Loads a future once and renders loading / error / data.
class _Load<T> extends StatefulWidget {
  const _Load({required this.load, required this.builder});

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext, T) builder;

  @override
  State<_Load<T>> createState() => _LoadState<T>();
}

class _LoadState<T> extends State<_Load<T>> {
  late Future<Result<T>> _f = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<Result<T>>(
    future: _f,
    builder: (context, snap) {
      if (!snap.hasData) return const SkeletonScreen();
      final r = snap.data!;
      final v = r.valueOrNull;
      if (v == null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(r.failureOrNull is UnauthorizedFailure ? context.t('state.unauthorizedMsg') : context.t('state.errorMsg'), style: AppText.h3),
              const SizedBox(height: 10),
              PrimaryButton(label: context.t('common.retry'), onPressed: () => setState(() => _f = widget.load())),
            ],
          ),
        );
      }
      return widget.builder(context, v);
    },
  );
}

class _Page extends StatelessWidget {
  const _Page({required this.title, this.subtitle, required this.children, this.actions = const []});

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // On phones the title lives in the gradient top bar, so the page starts
      // with the welcome line instead of repeating the title.
      final compact = c.maxWidth < Bp.compact;
      return ListView(
        children: [
          if (!compact)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(title, style: AppText.h1), if (subtitle != null) Text(subtitle!, style: AppText.bodyMuted)],
                  ),
                ),
                ...actions,
              ],
            )
          else if (subtitle != null || actions.isNotEmpty)
            Row(
              children: [
                Expanded(child: Text(subtitle ?? '', style: AppText.bodyMuted, maxLines: 2, overflow: TextOverflow.ellipsis)),
                ...actions,
              ],
            ),
          SizedBox(height: compact ? 12 : 16),
          ...children,
          const SizedBox(height: 24),
        ],
      );
    },
  );
}

String _pct(double? v) => v == null ? '—' : '${(v * 100).round()}%';

// ───────────────────────────── Overview ─────────────────────────────

class DashOverviewPage extends StatelessWidget {
  const DashOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return _Load<DashboardSummary>(
      load: () => sl<DashboardRepository>().summary(me),
      builder: (context, s) {
        final season = context.watch<SeasonCubit>().state;
        final chart = [for (final x in s.sessions.take(6).toList().reversed) MapEntry('${x.at.day}/${x.at.month}', (x.rate * 100).round())];
        return _Page(
          title: context.t('dash.title.${me.role.id}'),
          subtitle: context.t('dash.welcome', {'name': me.displayName}),
          children: [
            AutoGrid(
              children: [
                if (Rbac.has(me, Permission.viewStudents)) StatCard(tint: AppColors.wine, icon: Icons.groups_outlined, label: context.t(me.role == UserRole.servant ? 'dash.s.myStudents' : 'dash.s.students'), value: ar(s.students), onTap: () => context.go(DashRoutes.users)),
                if (s.servants != null && Rbac.has(me, Permission.manageStaff)) StatCard(tint: AppColors.info, icon: Icons.volunteer_activism_outlined, label: context.t('dash.s.servants'), value: ar(s.servants!)),
                if (s.families != null && Rbac.has(me, Permission.manageFamilyMembers)) StatCard(tint: AppColors.success, icon: Icons.family_restroom, label: context.t('dash.s.families'), value: ar(s.families!), onTap: () => context.go(DashRoutes.families)),
                if (s.classes != null && Rbac.has(me, Permission.manageClasses)) StatCard(tint: AppColors.purple, icon: Icons.class_outlined, label: context.t('dash.s.classes'), value: ar(s.classes!), onTap: () => context.go(DashRoutes.classes)),
                if (Rbac.has(me, Permission.viewAttendanceReports)) StatCard(tint: AppColors.info, icon: Icons.fact_check_outlined, label: context.t('dash.s.attendance'), value: _pct(s.attendanceRate), onTap: () => context.go(DashRoutes.attendance)),
                StatCard(tint: AppColors.gold, icon: Icons.stars_rounded, label: context.t('dash.s.points'), value: ar(s.pointsTotal)),
                if (Rbac.has(me, Permission.manageWheel)) _WheelStat(),
                if (Rbac.has(me, Permission.manageSeasons)) StatCard(tint: AppColors.success, icon: Icons.palette_outlined, label: context.t('dash.s.season'), value: season.season == null ? '—' : (context.isArabic ? season.season!.nameAr : season.season!.nameEn), onTap: () => context.go(DashRoutes.seasons)),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 900;
                final left = [
                  Panel(title: context.t('dash.p.attendanceTrend'), child: ColumnChart(entries: chart)),
                  const SizedBox(height: 12),
                  Panel(title: context.t('dash.p.byGrade'), child: BarList(entries: s.studentsByGrade)),
                ];
                final right = [
                  Panel(
                    title: context.t('dash.p.upcoming'),
                    child: s.upcoming.isEmpty
                        ? Text(context.t('dash.noData'), style: AppText.bodyMuted)
                        : Column(children: [for (final u in s.upcoming) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.event_outlined), title: Text(u.title), subtitle: Text('${u.className} · ${context.l10n.dayMonth(u.at)} ${context.l10n.time(u.at)}'))]),
                  ),
                  const SizedBox(height: 12),
                  Panel(title: context.t('dash.p.top'), child: BarList(entries: s.topStudents, maxRows: 5)),
                  const SizedBox(height: 12),
                  if (Rbac.has(me, Permission.viewStudents))
                    Panel(
                      title: context.t('dash.p.recent'),
                      child: Column(children: [for (final p in s.recentStudents) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.person_add_alt_1_outlined), title: Text(p.name), subtitle: Text(p.subtitle), onTap: () => context.push(AppRoutes.staffStudent(p.id)))]),
                    ),
                ];
                return wide
                    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: Column(children: left)), const SizedBox(width: 12), Expanded(flex: 2, child: Column(children: right))])
                    : Column(children: [...left, const SizedBox(height: 12), ...right]);
              },
            ),
            if (me.role == UserRole.servant) ...[
              const SizedBox(height: 12),
              Panel(
                title: context.t('dash.p.service'),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    PrimaryButton(icon: Icons.qr_code_scanner_rounded, label: context.t('dash.qa.scan'), onPressed: () => context.go(AppRoutes.servantAttendance)),
                    SecondaryButton(icon: Icons.groups_outlined, label: context.t('dash.s.myStudents'), onPressed: () => context.go(DashRoutes.users)),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _WheelStat extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Load<List<WheelSpin>>(
    load: () => sl<WheelRepository>().history(context.me, const SpinFilter()),
    builder: (context, spins) => StatCard(icon: Icons.casino_outlined, label: context.t('dash.s.spins'), value: ar(spins.length), hint: context.t('dash.s.winners', {'n': spins.where((e) => e.isWin).length}), onTap: () => context.go(DashRoutes.wheel)),
  );
}

// ───────────────────────────── People ─────────────────────────────

class DashGroupsPage extends StatelessWidget {
  const DashGroupsPage({required this.families, super.key});

  final bool families;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return _Page(
      title: context.t(families ? 'dash.m.families' : 'dash.m.classes'),
      subtitle: context.t('dash.scopeHint'),
      children: [
        _Load<List<GroupRow>>(
          load: () => families ? sl<StaffRepository>().families(me.id) : sl<StaffRepository>().classes(me.id),
          builder: (context, rows) => PagedTable<GroupRow>(
            rows: rows,
            searchText: (r) => '${r.title} ${r.subtitle}',
            onTap: (r) => context.push(families ? AppRoutes.staffFamily(r.id) : AppRoutes.staffClass(r.id)),
            cols: [
              TableCol(context.t('dash.c.name'), (r) => r.title, sort: (r) => r.title),
              TableCol(context.t('dash.c.details'), (r) => r.subtitle),
              TableCol(context.t('dash.c.count'), (r) => ar(r.count), sort: (r) => r.count, numeric: true),
            ],
          ),
        ),
      ],
    );
  }
}

class DashAttendancePage extends StatelessWidget {
  const DashAttendancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return _Load<DashboardSummary>(
      load: () => sl<DashboardRepository>().summary(me),
      builder: (context, s) => _Page(
        title: context.t('dash.m.attendance'),
        subtitle: context.t('dash.scopeHint'),
        actions: [if (Rbac.has(me, Permission.takeAttendance)) PrimaryButton(icon: Icons.qr_code_scanner_rounded, label: context.t('dash.qa.scan'), onPressed: () => context.go(AppRoutes.servantAttendance))],
        children: [
          AutoGrid(children: [
            StatCard(icon: Icons.fact_check_outlined, label: context.t('dash.s.attendance'), value: _pct(s.attendanceRate)),
            StatCard(icon: Icons.event_available_outlined, label: context.t('dash.s.sessions'), value: ar(s.sessions.length)),
          ]),
          const SizedBox(height: 16),
          PagedTable<SessionStat>(
            rows: s.sessions,
            searchText: (r) => '${r.title} ${r.className}',
            cols: [
              TableCol(context.t('dash.c.session'), (r) => r.title),
              TableCol(context.t('dash.c.class'), (r) => r.className, sort: (r) => r.className),
              TableCol(context.t('dash.c.date'), (r) => '${context.l10n.dayMonth(r.at)} ${context.l10n.time(r.at)}', sort: (r) => r.at.millisecondsSinceEpoch),
              TableCol(context.t('dash.c.present'), (r) => ar(r.present), sort: (r) => r.present, numeric: true),
              TableCol(context.t('dash.c.absent'), (r) => ar(r.absent), sort: (r) => r.absent, numeric: true),
              TableCol(context.t('dash.c.rate'), (r) => r.total == 0 ? '—' : _pct(r.rate), sort: (r) => r.rate, numeric: true),
            ],
          ),
        ],
      ),
    );
  }
}

class DashAnalyticsPage extends StatelessWidget {
  const DashAnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return _Load<DashboardSummary>(
      load: () => sl<DashboardRepository>().summary(me),
      builder: (context, s) => _Page(
        title: context.t('dash.m.analytics'),
        subtitle: context.t('dash.scopeHint'),
        children: [
          Panel(title: context.t('dash.p.attendanceTrend'), child: ColumnChart(entries: [for (final x in s.sessions.take(10).toList().reversed) MapEntry('${x.at.day}/${x.at.month}', (x.rate * 100).round())])),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final a = Panel(title: context.t('dash.p.byGrade'), child: BarList(entries: s.studentsByGrade));
              final b = Panel(title: context.t('dash.p.top'), child: BarList(entries: s.topStudents));
              return c.maxWidth > 800 ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]) : Column(children: [a, const SizedBox(height: 12), b]);
            },
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Tool hubs (existing admin tools) ─────────────────────────────

class DashToolHubPage extends StatelessWidget {
  const DashToolHubPage({required this.moduleId, required this.icon, required this.targets, super.key});

  final String moduleId;
  final IconData icon;
  final List<(String, String)> targets;

  @override
  Widget build(BuildContext context) => _Page(
    title: context.t('dash.m.$moduleId'),
    subtitle: context.t('dash.hub.$moduleId'),
    children: [
      Panel(
        title: context.t('dash.hub.open'),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final t in targets) PrimaryButton(icon: icon, label: context.t(t.$1), onPressed: () => context.pushGuarded(t.$2))],
        ),
      ),
    ],
  );
}

// ───────────────────────────── Roles & permissions ─────────────────────────────

class DashRolesPage extends StatefulWidget {
  const DashRolesPage({super.key});

  @override
  State<DashRolesPage> createState() => _DashRolesPageState();
}

class _DashRolesPageState extends State<DashRolesPage> {
  static const _roles = [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant];

  Future<void> _persist() => sl<RbacStore>().save();

  String _scopeLabel(BuildContext c, Scope s) => c.t('dash.scope.${s.name}');

  Future<void> _editCustom([CustomRole? role]) async {
    final saved = await showDialog<CustomRole>(context: context, builder: (_) => _CustomRoleDialog(existing: role));
    if (saved == null) return;
    Rbac.saveCustomRole(saved);
    await _persist();
    if (mounted) setState(() {});
  }

  Future<void> _deleteCustom(CustomRole r) async {
    if (!Rbac.deleteCustomRole(r.id)) {
      showAppSnackSafe(context, context.t('roles.inUse', {'n': Rbac.usersOfCustomRole(r.id)}));
      return;
    }
    await _persist();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    if (!Rbac.has(me, Permission.manageRoles)) return Center(child: Text(context.t('state.unauthorizedMsg')));
    final perms = Permission.values;
    final custom = Rbac.customRoles;
    return _Page(
      title: context.t('dash.m.roles'),
      subtitle: context.t('dash.rolesHint'),
      actions: [
        SecondaryButton(
          label: context.t('dash.resetRoles'),
          onPressed: () async {
            Rbac.clearOverrides();
            await _persist();
            if (mounted) setState(() {});
          },
        ),
        const SizedBox(width: 8),
        PrimaryButton(icon: Icons.add, label: context.t('roles.new'), onPressed: () => _editCustom()),
      ],
      children: [
        if (custom.isNotEmpty) ...[
          Panel(
            title: context.t('roles.custom'),
            child: Column(
              children: [
                for (final r in custom)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: Text(context.isArabic ? r.nameAr : r.nameEn),
                    subtitle: Text('${context.t('roles.base')}: ${context.t(r.baseRole.labelKey)} · ${context.t('roles.users', {'n': Rbac.usersOfCustomRole(r.id)})} · ${context.t('roles.permCount', {'n': r.scopes.values.where((s) => s != Scope.none).length})}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editCustom(r)),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteCustom(r)),
                    ]),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Panel(
          title: context.t('dash.matrix'),
          padding: const EdgeInsets.all(8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 18,
              columns: [
                DataColumn(label: Text(context.t('dash.c.permission'))),
                for (final r in _roles) DataColumn(label: Text(context.t(r.labelKey))),
              ],
              rows: [
                for (final p in perms)
                  DataRow(
                    cells: [
                      DataCell(Text(context.t('dash.perm.${p.name}'))),
                      for (final r in _roles)
                        DataCell(
                          DropdownButton<Scope>(
                            value: Rbac.scopeOf(r, p),
                            underline: const SizedBox.shrink(),
                            style: AppText.caption.copyWith(color: Rbac.scopeOf(r, p) == Rbac.defaultScopeOf(r, p) ? AppColors.textDark : AppColors.wine, fontWeight: FontWeight.w800),
                            items: [for (final s in Scope.values) DropdownMenuItem(value: s, child: Text(_scopeLabel(context, s)))],
                            onChanged: (v) async {
                              Rbac.setOverride(r, p, v);
                              await _persist();
                              if (mounted) setState(() {});
                            },
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(context.t('dash.rolesNote'), style: AppText.caption),
      ],
    );
  }
}

class _CustomRoleDialog extends StatefulWidget {
  const _CustomRoleDialog({this.existing});

  final CustomRole? existing;

  @override
  State<_CustomRoleDialog> createState() => _CustomRoleDialogState();
}

class _CustomRoleDialogState extends State<_CustomRoleDialog> {
  late final _ar = TextEditingController(text: widget.existing?.nameAr);
  late final _en = TextEditingController(text: widget.existing?.nameEn);
  late UserRole _base = widget.existing?.baseRole ?? UserRole.servant;
  late final Map<Permission, Scope> _scopes = {...?widget.existing?.scopes};
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.existing == null) _copyFrom(_base);
  }

  @override
  void dispose() {
    _ar.dispose();
    _en.dispose();
    super.dispose();
  }

  void _copyFrom(UserRole r) {
    _scopes
      ..clear()
      ..addAll({for (final p in Permission.values) if (Rbac.scopeOf(r, p) != Scope.none) p: Rbac.scopeOf(r, p)});
  }

  void _save() {
    if (_ar.text.trim().isEmpty || _en.text.trim().isEmpty) {
      setState(() => _error = context.t('roles.v.name'));
      return;
    }
    if (_scopes[Permission.accessDashboard] == null || _scopes[Permission.accessDashboard] == Scope.none) {
      // A staff role must at least reach its dashboard; keep the form honest.
      _scopes[Permission.accessDashboard] = Scope.self;
    }
    Navigator.pop(
      context,
      CustomRole(
        id: widget.existing?.id ?? 'ROLE-${DateTime.now().millisecondsSinceEpoch}',
        nameAr: _ar.text.trim(),
        nameEn: _en.text.trim(),
        baseRole: _base,
        scopes: {for (final e in _scopes.entries) if (e.value != Scope.none) e.key: e.value},
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t(widget.existing == null ? 'roles.new' : 'roles.edit')),
    content: SizedBox(
      width: 560,
      height: (MediaQuery.sizeOf(context).height * 0.55)
          .clamp(260.0, 560.0)
          .toDouble(),
      child: Column(
        children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            SizedBox(width: 260, child: TextField(controller: _ar, decoration: InputDecoration(labelText: context.t('wheel.a.nameAr'), isDense: true, border: const OutlineInputBorder()))),
            SizedBox(width: 260, child: TextField(controller: _en, decoration: InputDecoration(labelText: context.t('wheel.a.nameEn'), isDense: true, border: const OutlineInputBorder()))),
            SizedBox(
              width: 260,
              child: DropdownButtonFormField<UserRole>(
                initialValue: _base,
                decoration: InputDecoration(labelText: context.t('roles.base'), isDense: true, border: const OutlineInputBorder()),
                items: [for (final r in const [UserRole.servant, UserRole.assistantSecretary, UserRole.secretary]) DropdownMenuItem(value: r, child: Text(context.t(r.labelKey)))],
                onChanged: (v) => setState(() => _base = v ?? _base),
              ),
            ),
            SizedBox(
              width: 260,
              child: OutlinedButton(onPressed: () => setState(() => _copyFrom(_base)), child: Text(context.t('roles.copyFromBase'))),
            ),
          ]),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger))),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                for (final p in Permission.values)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.t('dash.perm.${p.name}')),
                    trailing: DropdownButton<Scope>(
                      value: _scopes[p] ?? Scope.none,
                      underline: const SizedBox.shrink(),
                      items: [for (final s in Scope.values) DropdownMenuItem(value: s, child: Text(context.t('dash.scope.${s.name}')))],
                      onChanged: (v) => setState(() => _scopes[p] = v ?? Scope.none),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
      FilledButton(onPressed: _save, child: Text(context.t('common.save'))),
    ],
  );
}

// ───────────────────────────── Application settings ─────────────────────────────

class DashAppSettingsPage extends StatelessWidget {
  const DashAppSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final wheelRepo = sl<WheelRepository>();
    final seasons = context.watch<SeasonCubit>();
    final canManageWheel = Rbac.has(me, Permission.manageWheel);
    final canManageSeasons = Rbac.has(me, Permission.manageSeasons);
    return _Page(
      title: context.t('dash.m.app'),
      subtitle: context.t('dash.appHint'),
      children: [
        if (canManageWheel || canManageSeasons) Panel(
          title: context.t('dash.features'),
          child: Column(
            children: [
              if (canManageWheel) _Load<WheelSettings>(
                load: wheelRepo.settings,
                builder: (context, ws) => StatefulBuilder(
                  builder: (context, set) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.t('dash.f.wheel')),
                    subtitle: Text(context.t('dash.f.wheelHint')),
                    value: ws.enabled,
                    onChanged: (v) async {
                      final r = await wheelRepo.saveSettings(me, ws.copyWith(enabled: v));
                      if (!context.mounted) return;
                      if (r is Err<void>) {
                        showFailure(context, r.failure);
                      } else {
                        ws = ws.copyWith(enabled: v);
                        set(() {});
                      }
                    },
                  ),
                ),
              ),
              if (canManageSeasons) SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('season.auto')),
                subtitle: Text(context.t('season.autoHint')),
                value: seasons.state.catalog.settings.autoEnabled,
                onChanged: (v) async => seasons.setAuto(me, v),
              ),
              if (canManageSeasons) SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('season.effects')),
                subtitle: Text(context.t('season.effectsHint')),
                value: seasons.state.catalog.settings.effectsEnabled,
                onChanged: (v) async => seasons.saveSettings(me, seasons.state.catalog.settings.copyWith(effectsEnabled: v)),
              ),
            ],
          ),
        ),
        // Admin only (the panel renders nothing for other roles).
        if (me.role == UserRole.admin) ...[const SizedBox(height: 12), const AboutInfoPanel()],
        const SizedBox(height: 12),
        Panel(
          title: context.t('dash.general'),
          child: Row(
            children: [
              Expanded(child: Text(context.t('dash.language'))),
              SecondaryButton(label: context.isArabic ? 'English' : 'العربية', onPressed: () => context.read<LocaleCubit>().toggle()),
            ],
          ),
        ),
      ],
    );
  }
}
