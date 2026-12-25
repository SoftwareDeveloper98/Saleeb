import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/accounts/presentation/accounts_page.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/org/presentation/org_management_page.dart';

String _roleLabel(BuildContext c, UserRole r) => c.t(r.labelKey);

bool _canManageIn(AppUser me, String familyId) => Rbac.can(me, Permission.manageFamilyMembers, familyId: familyId, churchId: 'CH-001');

/// Whether [me] may change someone of [target]'s role (hierarchy rule; the
/// repository enforces it again).
bool _outranks(AppUser me, UserRole target) => me.role == UserRole.admin ? target != UserRole.admin : roleRank(me.role) > roleRank(target);

void _toast(BuildContext c, String key) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(c.t(key))));

/// Loads a result once, shows loading / error + retry, and offers `reload`.
class _Async<T> extends StatefulWidget {
  const _Async({required this.load, required this.builder, super.key});

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext, T, Future<void> Function() reload) builder;

  @override
  State<_Async<T>> createState() => _AsyncState<T>();
}

class _AsyncState<T> extends State<_Async<T>> {
  T? _data;
  Failure? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final r = await widget.load();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _data = r.valueOrNull;
      _err = r.failureOrNull;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SkeletonScreen();
    final data = _data;
    if (data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.t(_err is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), style: AppText.h3),
            const SizedBox(height: 10),
            PrimaryButton(
              label: context.t('common.retry'),
              onPressed: () {
                setState(() => _loading = true);
                _reload();
              },
            ),
          ],
        ),
      );
    }
    return widget.builder(context, data, _reload);
  }
}

class _Logo extends StatelessWidget {
  const _Logo(this.path, {this.size = 48});

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size / 4),
    child: path == null
        ? Container(width: size, height: size, color: AppColors.lavender, child: Icon(Icons.family_restroom, color: AppColors.wine, size: size * 0.55))
        : AppImage(path!, width: size, height: size),
  );
}

// ───────────────────────────── list + structure ─────────────────────────────

class DashFamiliesPage extends StatefulWidget {
  const DashFamiliesPage({super.key});

  @override
  State<DashFamiliesPage> createState() => _DashFamiliesPageState();
}

class _DashFamiliesPageState extends State<DashFamiliesPage> {
  bool _chart = false;
  int _rev = 0;

  Future<void> _edit([Family? f]) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => _FamilyDialog(existing: f));
    if (saved == true && mounted) setState(() => _rev++);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final repo = sl<FamilyRepository>();
    final canCreate = Rbac.has(me, Permission.manageFamilies);
    return ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(context.t('dash.m.families'), style: AppText.h1), Text(context.t('fam.hint'), style: AppText.bodyMuted)],
              ),
            ),
            if (canCreate) PrimaryButton(label: context.t('fam.new'), icon: Icons.add_rounded, dense: true, onPressed: () => _edit()),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(context.t('fam.tabList')), icon: const Icon(Icons.grid_view_rounded)),
            ButtonSegment(value: true, label: Text(context.t('fam.tabChart')), icon: const Icon(Icons.account_tree_outlined)),
          ],
          selected: {_chart},
          onSelectionChanged: (s) => setState(() => _chart = s.first),
        ),
        const SizedBox(height: 12),
        if (_chart)
          _Async<List<OrgFamily>>(
            key: ValueKey('c$_rev'),
            load: () => repo.structure(me),
            builder: (context, list, _) => list.isEmpty ? _empty(context) : Column(children: [for (final o in list) _OrgCard(o)]),
          )
        else
          _Async<List<Family>>(
            key: ValueKey('l$_rev'),
            load: () => repo.families(me),
            builder: (context, list, _) => list.isEmpty
                ? _empty(context)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Totals(list),
                      const SizedBox(height: 12),
                      AutoGrid(minWidth: 320, children: [for (final f in list) _FamilyCard(family: f, onEdit: canCreate ? () => _edit(f) : null)]),
                    ],
                  ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _empty(BuildContext context) => Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(context.t('fam.empty'), style: AppText.bodyMuted)));
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.family, this.onEdit});

  final Family family;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final s = family.stats;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.go(DashRoutes.family(family.id)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.lavender)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Logo(family.logo),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(family.displayName, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (family.displayTagline.isNotEmpty) Text(family.displayTagline, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (!family.enabled) Pill(context.t('fam.disabled')),
                if (onEdit != null) IconButton(icon: const Icon(Icons.edit_outlined), tooltip: context.t('common.edit'), onPressed: onEdit),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Pill('${context.t('role.secretary')}: ${s.secretaries}'),
                Pill('${context.t('role.assistant_secretary')}: ${s.assistants}'),
                Pill('${context.t('role.servant')}: ${s.servants}'),
                Pill('${context.t('role.student')}: ${s.students}'),
                Pill('${context.t('org.groups')}: ${s.classes}'),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(onPressed: () => context.go(DashRoutes.family(family.id)), icon: const Icon(Icons.open_in_new, size: 18), label: Text(context.t('fam.open'))),
                TextButton.icon(onPressed: () => context.go(DashRoutes.familySection(family.id, 'students')), icon: const Icon(Icons.groups_outlined, size: 18), label: Text(context.t('fam.members'))),
                TextButton.icon(onPressed: () => context.go(DashRoutes.familySection(family.id, 'stats')), icon: const Icon(Icons.bar_chart_rounded, size: 18), label: Text(context.t('fam.s.stats'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Totals across every family the viewer can see (the admin: all of them).
class _Totals extends StatelessWidget {
  const _Totals(this.list);

  final List<Family> list;

  @override
  Widget build(BuildContext context) {
    int sum(int Function(FamilyStats) f) => list.fold(0, (a, b) => a + f(b.stats));
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(14)),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(context.t('fam.totals'), style: AppText.h3),
          Pill('${context.t('dash.m.families')}: ${list.length}'),
          Pill('${context.t('role.secretary')}: ${sum((s) => s.secretaries)}'),
          Pill('${context.t('role.assistant_secretary')}: ${sum((s) => s.assistants)}'),
          Pill('${context.t('role.servant')}: ${sum((s) => s.servants)}'),
          Pill('${context.t('role.student')}: ${sum((s) => s.students)}'),
          Pill('${context.t('org.groups')}: ${sum((s) => s.classes)}'),
        ],
      ),
    );
  }
}

class _OrgCard extends StatelessWidget {
  const _OrgCard(this.o);

  final OrgFamily o;

  @override
  Widget build(BuildContext context) {
    Widget level(UserRole r, List<FamilyMember> ms, {int? extra}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(_roleLabel(context, r), style: AppText.caption.copyWith(fontWeight: FontWeight.w700))),
          Expanded(
            child: ms.isEmpty && extra == null
                ? Text(context.t('fam.vacant'), style: AppText.caption)
                : Wrap(spacing: 6, runSpacing: 6, children: [for (final m in ms) Chip(visualDensity: VisualDensity.compact, label: Text(m.name)), if (extra != null) Chip(visualDensity: VisualDensity.compact, label: Text('${context.t('role.student')}: $extra'))]),
          ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.lavender)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.go(DashRoutes.family(o.family.id)),
            child: Row(children: [_Logo(o.family.logo, size: 36), const SizedBox(width: 10), Expanded(child: Text(o.family.displayName, style: AppText.h3))]),
          ),
          level(UserRole.secretary, [if (o.secretary != null) o.secretary!]),
          level(UserRole.assistantSecretary, o.assistants),
          level(UserRole.servant, o.servants),
          level(UserRole.student, const [], extra: o.studentCount),
        ],
      ),
    );
  }
}

class _FamilyDialog extends StatefulWidget {
  const _FamilyDialog({this.existing});

  final Family? existing;

  @override
  State<_FamilyDialog> createState() => _FamilyDialogState();
}

class _FamilyDialogState extends State<_FamilyDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _tag = TextEditingController(text: widget.existing?.tagline ?? '');
  late final _desc = TextEditingController(text: widget.existing?.description ?? '');
  late String? _logo = widget.existing?.logo;
  late bool _enabled = widget.existing?.enabled ?? true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _tag.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final repo = sl<FamilyRepository>();
    final draft = FamilyDraft(
      name: _name.text,
      tagline: _tag.text,
      description: _desc.text,
      logo: _logo,
      enabled: _enabled,
      nameEn: widget.existing?.nameEn ?? '',
      descriptionEn: widget.existing?.descriptionEn ?? '',
      taglineEn: widget.existing?.taglineEn ?? '',
    );
    final r = widget.existing == null ? await repo.create(context.me, draft) : await repo.update(context.me, widget.existing!.id, draft);
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return;
    }
    Navigator.pop(context, true);
    _toast(context, 'fam.saved');
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t(widget.existing == null ? 'fam.new' : 'fam.edit')),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _Logo(_logo, size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    children: [
                      SecondaryButton(
                        label: context.t('fam.logoPick'),
                        icon: Icons.image_outlined,
                        onPressed: () async {
                          final p = await pickMedia(context);
                          if (p != null && mounted) setState(() => _logo = p);
                        },
                      ),
                      if (_logo != null) TextButton(onPressed: () => setState(() => _logo = null), child: Text(context.t('fam.logoRemove'))),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: context.t('fam.name'))),
            TextField(controller: _tag, maxLength: 80, decoration: InputDecoration(labelText: context.t('fam.tagline'))),
            TextField(controller: _desc, maxLength: 400, maxLines: 3, decoration: InputDecoration(labelText: context.t('fam.description'))),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('fam.enabled')), value: _enabled, onChanged: (v) => setState(() => _enabled = v)),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
      FilledButton(onPressed: _busy ? null : _save, child: Text(context.t('common.save'))),
    ],
  );
}

// ───────────────────────────── detail ─────────────────────────────

class DashFamilyDetailPage extends StatefulWidget {
  const DashFamilyDetailPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<DashFamilyDetailPage> createState() => _DashFamilyDetailPageState();
}

class _DashFamilyDetailPageState extends State<DashFamilyDetailPage> {
  int _rev = 0;
  final _repo = sl<FamilyRepository>();

  Future<void> _act(Future<Result<void>> Function() run, String doneKey) async {
    final r = await run();
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
    } else {
      _toast(context, doneKey);
    }
    if (mounted) setState(() => _rev++);
  }

  Future<UserRole?> _pickRole(List<UserRole> roles, UserRole? current) => showDialog<UserRole>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(ctx.t('fam.pickRole')),
      children: [for (final r in roles) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, r), child: Row(children: [Expanded(child: Text(_roleLabel(ctx, r))), if (r == current) const Icon(Icons.check, size: 18)]))],
    ),
  );

  List<UserRole> _assignable(AppUser me, {bool staff = true}) => [for (final r in familyRoles) if (r.isStaff == staff && _outranks(me, r)) r];

  Future<void> _setRole(FamilyMember m) async {
    final me = context.me;
    final role = await _pickRole(_assignable(me), m.role);
    if (role == null || role == m.role || !mounted) return;
    await _act(() => _repo.assign(me, familyId: widget.familyId, userId: m.id, role: role), 'fam.roleChanged');
  }

  Future<void> _move(FamilyMember m) async {
    final me = context.me;
    final fams = (await _repo.families(me)).valueOrNull ?? const <Family>[];
    if (!mounted) return;
    final targets = [for (final f in fams) if (f.id != widget.familyId && _canManageIn(me, f.id)) f];
    if (targets.isEmpty) {
      await AppDialogs.info(context, message: context.t('fam.noOtherFamily'));
      return;
    }
    final to = await showDialog<Family>(
      context: context,
      builder: (ctx) => SimpleDialog(title: Text(ctx.t('fam.moveTo')), children: [for (final f in targets) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, f), child: Text(f.displayName))]),
    );
    if (to == null || !mounted) return;
    final ok = await AppDialogs.confirm(context, destructive: true, message: context.t('fam.moveConfirm', {'name': m.name, 'to': to.displayName}));
    if (!ok || !mounted) return;
    await _act(() => _repo.move(me, userId: m.id, toFamilyId: to.id), 'fam.moved');
  }

  Future<void> _remove(FamilyMember m) async {
    final ok = await AppDialogs.confirm(context, destructive: true, message: context.t('fam.removeConfirm', {'name': m.name}), confirmLabel: context.t('fam.remove'));
    if (!ok || !mounted) return;
    await _act(() => _repo.remove(context.me, familyId: widget.familyId, userId: m.id), 'fam.removed');
  }

  Future<void> _add() async {
    final me = context.me;
    final done = await showDialog<bool>(context: context, builder: (_) => _AddMemberDialog(familyId: widget.familyId, roles: [..._assignable(me), ..._assignable(me, staff: false)]));
    if (done == true && mounted) setState(() => _rev++);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return _Async<FamilyDetail>(
      key: ValueKey('d$_rev'),
      load: () => _repo.detail(me, widget.familyId),
      builder: (context, d, _) {
        final f = d.family;
        final canMembers = _canManageIn(me, f.id);
        final canFamily = Rbac.has(me, Permission.manageFamilies);
        final canDelete = Rbac.scopeFor(me, Permission.manageFamilies) == Scope.all;
        final s = f.stats;
        return ListView(
          children: [
            Row(
              children: [
                IconButton(icon: const DirectionalIcon(Icons.arrow_back_rounded), onPressed: () => context.go(DashRoutes.families)),
                _Logo(f.logo, size: 52),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.displayName, style: AppText.h1), if (f.displayTagline.isNotEmpty) Text(f.displayTagline, style: AppText.bodyMuted)])),
                if (!f.enabled) Pill(context.t('fam.disabled')),
              ],
            ),
            if (f.displayDescription.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(f.displayDescription, style: AppText.body)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canFamily)
                  SecondaryButton(
                    label: context.t('common.edit'),
                    icon: Icons.edit_outlined,
                    onPressed: () async {
                      final saved = await showDialog<bool>(context: context, builder: (_) => _FamilyDialog(existing: f));
                      if (saved == true && mounted) setState(() => _rev++);
                    },
                  ),
                if (canFamily)
                  SecondaryButton(
                    label: context.t(f.enabled ? 'fam.disable' : 'fam.enable'),
                    icon: f.enabled ? Icons.pause_circle_outline : Icons.play_circle_outline,
                    onPressed: () async {
                      if (f.enabled && !await AppDialogs.confirm(context, destructive: true, message: context.t('fam.disableConfirm'))) return;
                      if (!mounted) return;
                      await _act(() => _repo.setEnabled(me, f.id, !f.enabled), 'fam.saved');
                    },
                  ),
                if (canDelete)
                  SecondaryButton(
                    label: context.t('common.delete'),
                    icon: Icons.delete_outline,
                    onPressed: () async {
                      if (!await AppDialogs.confirm(context, destructive: true, message: context.t('fam.deleteConfirm', {'name': f.displayName}), confirmLabel: context.t('common.delete'))) return;
                      if (!context.mounted) return;
                      final r = await _repo.delete(me, f.id);
                      if (!context.mounted) return;
                      final fail = r.failureOrNull;
                      if (fail != null) {
                        await AppDialogs.failure(context, fail);
                      } else {
                        _toast(context, 'fam.deleted');
                        context.go(DashRoutes.families);
                      }
                    },
                  ),
                if (canMembers) PrimaryButton(label: context.t('fam.addMember'), icon: Icons.person_add_alt_1_outlined, dense: true, onPressed: _add),
              ],
            ),
            const SizedBox(height: 16),
            AutoGrid(
              minWidth: 150,
              children: [
                StatCard(icon: Icons.groups_outlined, label: context.t('fam.members'), value: '${s.members}'),
                StatCard(icon: Icons.class_outlined, label: context.t('dash.m.classes'), value: '${s.classes}'),
                StatCard(icon: Icons.stars_outlined, label: context.t('fam.points'), value: '${s.points}'),
                StatCard(icon: Icons.fact_check_outlined, label: context.t('fam.attendance'), value: s.attendanceRate == null ? '—' : '${(s.attendanceRate! * 100).round()}%'),
              ],
            ),
            const SizedBox(height: 16),
            for (final role in familyRoles)
              Panel(
                title: '${_roleLabel(context, role)} (${d.byRole(role).length})',
                child: d.byRole(role).isEmpty
                    ? Text(context.t('fam.vacant'), style: AppText.bodyMuted)
                    : Column(
                        children: [
                          for (final m in d.byRole(role))
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(backgroundColor: AppColors.lavender, child: Text(m.name.isEmpty ? '?' : m.name.characters.first)),
                              title: Text(m.name),
                              subtitle: Text([if (m.className != null) m.className!, if (!m.active) context.t('fam.inactive')].join(' · ')),
                              trailing: canMembers && _outranks(me, m.role)
                                  ? PopupMenuButton<String>(
                                      onSelected: (v) {
                                        switch (v) {
                                          case 'role':
                                            _setRole(m);
                                          case 'move':
                                            _move(m);
                                          case 'remove':
                                            _remove(m);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        if (m.role.isStaff) PopupMenuItem(value: 'role', child: Text(context.t('fam.changeRole'))),
                                        PopupMenuItem(value: 'move', child: Text(context.t('fam.move'))),
                                        PopupMenuItem(value: 'remove', child: Text(context.t('fam.remove'))),
                                      ],
                                    )
                                  : null,
                            ),
                        ],
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _AddMemberDialog extends StatefulWidget {
  const _AddMemberDialog({required this.familyId, required this.roles});

  final String familyId;
  final List<UserRole> roles;

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final _repo = sl<FamilyRepository>();
  List<FamilyCandidate>? _all;
  Failure? _err;
  String _q = '';
  FamilyCandidate? _picked;
  UserRole? _role;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _repo.candidates(context.me, widget.familyId).then((r) {
      if (!mounted) return;
      setState(() {
        _all = r.valueOrNull ?? const [];
        _err = r.failureOrNull;
      });
    });
  }

  List<UserRole> get _rolesForPicked => [for (final r in widget.roles) if (_picked != null && r.isStudent == _picked!.role.isStudent) r];

  Future<void> _save() async {
    final p = _picked, role = _role;
    if (p == null || role == null) return;
    setState(() => _busy = true);
    final r = await _repo.assign(context.me, familyId: widget.familyId, userId: p.id, role: role);
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return;
    }
    Navigator.pop(context, true);
    _toast(context, 'fam.added');
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = [for (final c in _all ?? const <FamilyCandidate>[]) if (q.isEmpty || c.name.toLowerCase().contains(q)) c];
    return AlertDialog(
      title: Text(context.t('fam.addMember')),
      content: SizedBox(
        width: 460,
        height: (MediaQuery.sizeOf(context).height * 0.55)
            .clamp(240.0, 420.0)
            .toDouble(),
        child: _all == null
            ? const SkeletonScreen()
            : _err != null
            ? Center(child: Text(AppDialogs.failureMessage(context, _err!)))
            : Column(
                children: [
                  TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.t('common.search')), onChanged: (v) => setState(() => _q = v)),
                  const SizedBox(height: 8),
                  Expanded(
                    child: list.isEmpty
                        ? Center(child: Text(context.t('fam.noCandidates'), style: AppText.bodyMuted))
                        : WindowedListView<FamilyCandidate>(
                            pageSize: 40,
                            items: list,
                            itemBuilder: (context, c, _) =>
                                ListTile(
                                  dense: true,
                                  selected: _picked?.id == c.id,
                                  title: Text(c.name),
                                  subtitle: Text([_roleLabel(context, c.role), if (c.familyName != null) c.familyName!].join(' · ')),
                                  onTap: () => setState(() {
                                    _picked = c;
                                    final roles = _rolesForPicked;
                                    _role = roles.contains(c.role) ? c.role : (roles.isEmpty ? null : roles.last);
                                  }),
                                ),
                          ),
                  ),
                  if (_picked != null)
                    DropdownButtonFormField<UserRole>(
                      isExpanded: true,
                      initialValue: _role,
                      decoration: InputDecoration(labelText: context.t('fam.roleInFamily')),
                      items: [for (final r in _rolesForPicked) DropdownMenuItem(value: r, child: Text(_roleLabel(context, r)))],
                      onChanged: (v) => setState(() => _role = v),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
        FilledButton(onPressed: _busy || _picked == null || _role == null ? null : _save, child: Text(context.t('common.save'))),
      ],
    );
  }
}


// ───────────────────────────── family workspace ─────────────────────────────

/// Sections of one family's workspace, in display order.
const familySections = ['overview', 'secretary', 'stages', 'groups', 'assistants', 'servants', 'students', 'stats', 'settings'];

/// One family at a time: breadcrumb, family switcher, section tabs and the
/// section itself. Opening it as the admin remembers the family in
/// [FamilyContext]. The family is loaded through the scoped repository first,
/// so a family the user cannot see only ever shows "not allowed" (a changed
/// route or id reveals nothing).
class FamilyWorkspacePage extends StatefulWidget {
  const FamilyWorkspacePage({required this.familyId, this.section = 'overview', super.key});

  final String familyId;
  final String section;

  @override
  State<FamilyWorkspacePage> createState() => _FamilyWorkspacePageState();
}

class _FamilyWorkspacePageState extends State<FamilyWorkspacePage> {
  int _rev = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sl<FamilyContext>().select(context.me, widget.familyId);
    });
  }

  @override
  void didUpdateWidget(covariant FamilyWorkspacePage old) {
    super.didUpdateWidget(old);
    if (old.familyId != widget.familyId) sl<FamilyContext>().select(context.me, widget.familyId);
  }

  void _go(String familyId, String section) => context.go(section == 'overview' ? DashRoutes.family(familyId) : DashRoutes.familySection(familyId, section));

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final repo = sl<FamilyRepository>();
    final section = familySections.contains(widget.section) ? widget.section : 'overview';
    return _Async<FamilyDetail>(
      key: ValueKey('ws${widget.familyId}$_rev'),
      load: () => repo.detail(me, widget.familyId),
      builder: (context, d, _) {
        final f = d.family;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _crumbs(context, f, section),
            const SizedBox(height: 8),
            Row(
              children: [
                _Logo(f.logo, size: 40),
                const SizedBox(width: 10),
                Expanded(child: Text(f.displayName, style: AppText.h1, overflow: TextOverflow.ellipsis)),
                if (me.role == UserRole.admin) _switcher(context, f.id, section),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final s in familySections)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(label: Text(context.t('fam.s.$s')), selected: s == section, onSelected: (_) => _go(f.id, s)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: _body(context, f, section)),
          ],
        );
      },
    );
  }

  Widget _crumbs(BuildContext context, Family f, String section) {
    final me = context.me;
    Widget link(String label, VoidCallback? on) => InkWell(onTap: on, child: Text(label, style: AppText.caption.copyWith(color: on == null ? null : AppColors.wine, fontWeight: FontWeight.w700)));
    const sep = DirectionalIcon(Icons.chevron_right, size: 14);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        link(context.t(me.role == UserRole.admin ? 'fam.crumbRoot' : 'dash.m.overview'), () => context.go(DashRoutes.home)),
        sep,
        link(context.t('dash.m.families'), () {
          sl<FamilyContext>().select(me, null);
          context.go(DashRoutes.families);
        }),
        sep,
        link(f.displayName, section == 'overview' ? null : () => _go(f.id, 'overview')),
        if (section != 'overview') ...[sep, link(context.t('fam.s.$section'), null)],
      ],
    );
  }

  /// Switch family without going back to the dashboard; "All families" returns to the global view.
  Widget _switcher(BuildContext context, String current, String section) => FutureBuilder<Result<List<Family>>>(
    future: sl<FamilyRepository>().families(context.me),
    builder: (context, snap) {
      final list = snap.data?.valueOrNull ?? const <Family>[];
      if (list.length < 2) return const SizedBox.shrink();
      return PopupMenuButton<String>(
        tooltip: context.t('fam.switch'),
        onSelected: (id) {
          if (id == '*') {
            sl<FamilyContext>().select(context.me, null);
            context.go(DashRoutes.families);
          } else {
            _go(id, section);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: '*', child: Row(children: [const Icon(Icons.apps_rounded, size: 18), const SizedBox(width: 8), Flexible(child: Text(context.t('fam.all')))])),
          const PopupMenuDivider(),
          for (final f in list) PopupMenuItem(value: f.id, child: Row(children: [if (f.id == current) const Icon(Icons.check, size: 18) else const SizedBox(width: 18), const SizedBox(width: 8), Flexible(child: Text(f.displayName, maxLines: 1, overflow: TextOverflow.ellipsis))])),
        ],
        child: Chip(avatar: const Icon(Icons.swap_horiz, size: 18), label: Text(context.t('fam.switch'))),
      );
    },
  );

  Widget _body(BuildContext context, Family f, String section) {
    switch (section) {
      case 'secretary':
        return AccountsPage(key: ValueKey('${f.id}/secretary'), embedded: true, familyId: f.id, role: UserRole.secretary);
      case 'assistants':
        return AccountsPage(key: ValueKey('${f.id}/assistants'), embedded: true, familyId: f.id, role: UserRole.assistantSecretary);
      case 'servants':
        return AccountsPage(key: ValueKey('${f.id}/servants'), embedded: true, familyId: f.id, role: UserRole.servant);
      case 'students':
        return AccountsPage(key: ValueKey('${f.id}/students'), embedded: true, familyId: f.id, role: UserRole.student);
      case 'stages':
      case 'groups':
        return OrgManagementPage(key: ValueKey('${f.id}/org'), embedded: true, familyId: f.id);
      case 'stats':
        return _Stats(f);
      case 'settings':
        return _Settings(f, onSaved: () => setState(() => _rev++));
      default:
        return DashFamilyDetailPage(familyId: f.id);
    }
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.f);

  final Family f;

  @override
  Widget build(BuildContext context) {
    final s = f.stats;
    final rate = s.attendanceRate;
    return AutoGrid(
      minWidth: 180,
      children: [
        StatCard(icon: Icons.verified_user_outlined, label: context.t('role.secretary'), value: '${s.secretaries}'),
        StatCard(icon: Icons.support_agent, label: context.t('role.assistant_secretary'), value: '${s.assistants}'),
        StatCard(icon: Icons.volunteer_activism_outlined, label: context.t('role.servant'), value: '${s.servants}'),
        StatCard(icon: Icons.school_outlined, label: context.t('role.student'), value: '${s.students}'),
        StatCard(icon: Icons.groups_2_outlined, label: context.t('org.groups'), value: '${s.classes}'),
        StatCard(icon: Icons.stars_outlined, label: context.t('fam.points'), value: '${s.points}'),
        StatCard(icon: Icons.fact_check_outlined, label: context.t('dash.s.attendance'), value: rate == null ? '—' : '${(rate * 100).round()}%'),
      ],
    );
  }
}

class _Settings extends StatelessWidget {
  const _Settings(this.f, {required this.onSaved});

  final Family f;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final can = Rbac.has(context.me, Permission.manageFamilies);
    return ListView(
      children: [
        Text(f.displayName, style: AppText.h2),
        if (f.displayTagline.isNotEmpty) Text(f.displayTagline, style: AppText.bodyMuted),
        if (f.displayDescription.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(f.displayDescription)),
        const SizedBox(height: 12),
        Pill(context.t(f.enabled ? 'org.status.active' : 'org.status.inactive')),
        const SizedBox(height: 12),
        if (can)
          SecondaryButton(
            label: context.t('common.edit'),
            icon: Icons.edit_outlined,
            onPressed: () async {
              final saved = await showDialog<bool>(context: context, builder: (_) => _FamilyDialog(existing: f));
              if (saved == true) onSaved();
            },
          )
        else
          Text(context.t('state.unauthorizedMsg'), style: AppText.bodyMuted),
      ],
    );
  }
}
