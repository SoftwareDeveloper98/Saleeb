import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/core/widgets/copy_widgets.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/account_policy.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/accounts/domain/accounts_repository.dart';
import 'package:saleeb_app/features/accounts/presentation/account_created_dialog.dart';
import 'package:saleeb_app/features/accounts/presentation/export_texts.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';

/// User directory and account management: search, filters, selection, copy
/// (one, selected, all filtered), bulk status / reassignment, creation and the
/// audit history. Every button is only a convenience: the repository re-checks
/// scope and permission for each call.
class AccountsPage extends StatefulWidget {
  const AccountsPage({this.embedded = false, this.familyId, this.role, super.key});

  final bool embedded;

  /// Family workspace mode (admin): every list, filter, create and copy stays
  /// inside this family. `null` = the global directory. This is a convenience:
  /// the repository still decides what the signed-in user may reach.
  final String? familyId;

  /// Locks the list to one role (the workspace's Secretary / Assistants /
  /// Servants / Students sections).
  final UserRole? role;

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  final AccountsRepository _repo = sl<AccountsRepository>();
  AccountFacets _facets = const AccountFacets();
  List<AccountRow>? _rows;
  int? _total;
  String? _cursor;
  bool _hasMore = false;
  bool _loadingMore = false;
  bool _moreFailed = false;
  int _epoch = 0;
  Timer? _debounce;
  final ScrollController _scroll = ScrollController();
  List<AccountAuditEntry> _history = const [];
  Failure? _error;
  bool _loading = true;
  bool _showHistory = false;
  late AccountQuery _query = _initialQuery();
  final Set<String> _selected = {};
  bool _selecting = false;
  static const _pageSize = 40;

  AppUser get _me => context.me;

  String get _section => widget.role?.id ?? 'all';

  /// Last filters used in this family section (admin workspace only).
  AccountQuery _initialQuery() {
    final me = sl<AuthBloc>().state.user;
    final saved = widget.familyId != null && me != null && sl<FamilyContext>().selectedFor(me) == widget.familyId ? sl<FamilyContext>().queryFor(me, _section) : const AccountQuery();
    return widget.role == null ? saved : saved.copyWith(role: widget.role);
  }

  /// The query actually sent: the page's family and role always win.
  AccountQuery get _scoped => AccountQuery(search: _query.search, role: widget.role ?? _query.role, familyId: widget.familyId ?? _query.familyId, stageId: _query.stageId, groupId: _query.groupId, managerId: _query.managerId, active: _query.active);

  @override
  void initState() {
    super.initState();
    _repo.changes.addListener(_load);
    sl<AuthorizationService>().addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _epoch++;
    _repo.changes.removeListener(_load);
    sl<AuthorizationService>().removeListener(_load);
    super.dispose();
  }

  AuthorizationService get _authz => sl<AuthorizationService>();
  bool get _canCreate => AccountPolicy.creatableWith(_authz, _me).isNotEmpty;
  bool _can(String a) => AccountPolicy.holds(_authz, _me, a);

  /// First page (resets paging). A response that arrives after a newer load,
  /// a newer query, a dispose or a logout is dropped.
  Future<void> _load() async {
    if (!mounted) return;
    final epoch = ++_epoch;
    final scope = sl<SessionScope>();
    final token = scope.token;
    final results = await Future.wait([
      _repo.page(_me, _scoped, const PageRequest(size: _pageSize)),
      _repo.facets(_me, familyId: widget.familyId, role: widget.role),
      if (_showHistory) _repo.history(_me),
    ]);
    if (!mounted || epoch != _epoch || !scope.isCurrent(token)) return;
    final r = results[0] as Result<PageResult<AccountRow>>;
    final f = results[1] as Result<AccountFacets>;
    final h = _showHistory ? results[2] as Result<List<AccountAuditEntry>> : null;
    setState(() {
      _loading = false;
      _facets = f.valueOrNull ?? _facets;
      final p = r.valueOrNull;
      _rows = p?.items;
      _total = p?.total;
      _cursor = p?.nextCursor;
      _hasMore = p?.hasMore ?? false;
      _moreFailed = false;
      _error = r.failureOrNull;
      _history = h?.valueOrNull ?? _history;
      _selected.removeWhere((id) => !(_rows ?? const []).any((e) => e.id == id));
    });
  }

  Future<void> _loadMore() async {
    final rows = _rows;
    if (!mounted || rows == null || !_hasMore || _loadingMore || _loading) return;
    final epoch = _epoch;
    final scope = sl<SessionScope>();
    final token = scope.token;
    setState(() {
      _loadingMore = true;
      _moreFailed = false;
    });
    final r = await _repo.page(_me, _scoped, PageRequest(size: _pageSize, cursor: _cursor));
    if (!mounted || epoch != _epoch || !scope.isCurrent(token)) return;
    setState(() {
      _loadingMore = false;
      final p = r.valueOrNull;
      if (p == null) {
        _moreFailed = true;
        return;
      }
      final seen = {for (final e in rows) e.id};
      _rows = [...rows, for (final e in p.items) if (seen.add(e.id)) e];
      _cursor = p.nextCursor;
      _hasMore = p.hasMore;
      _total = p.total ?? _total;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  void _setQuery(AccountQuery q) {
    _query = q;
    if (widget.familyId != null) sl<FamilyContext>().saveQuery(_me, _section, q);
    _load();
  }

  /// Search is server-side and debounced; typing never fires a request per key.
  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _setQuery(_query.copyWith(search: v.trim()));
    });
  }

  // ------------------------------------------------------------ create

  Future<void> _create() async {
    final opts = await _repo.options(_me);
    if (!mounted) return;
    final o = opts.valueOrNull;
    if (o == null) {
      await AppDialogs.failure(context, opts.failureOrNull ?? const UnauthorizedFailure());
      return;
    }
    final created = await showModalBottomSheet<CreatedAccount>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CreateSheet(repo: _repo, options: widget.familyId == null ? o : o.inFamily(widget.familyId!, onlyRole: widget.role), actor: _me),
    );
    if (created == null || !mounted) return;
    await showAccountCreated(context, created);
    _load();
  }

  // ------------------------------------------------------------ copy

  Future<void> _copy(List<String> ids, ExportFormat format) async {
    if (ids.isEmpty) return;
    final sensitive = _can('export_sensitive');
    if (ids.length > AppConfig.bulkCopyConfirmThreshold || (ids.length > 1 && sensitive)) {
      final ok = await AppDialogs.confirm(context, message: context.t(sensitive ? 'copy.confirmSensitive' : 'copy.confirmMany', {'n': '${ids.length}'}));
      if (!ok || !mounted) return;
    }
    final r = await _repo.export(_me, ids, format, texts: exportTextsOf(context));
    if (!mounted) return;
    final res = r.valueOrNull;
    if (res == null) {
      await AppDialogs.failure(context, r.failureOrNull ?? const UnauthorizedFailure());
      return;
    }
    await copyText(context, res.text, successKey: res.count == 1 ? 'copy.doneOne' : 'copy.doneMany');
  }

  Widget _copyMenu(FutureOr<List<String>> Function() ids, {required Widget child, String? tooltip}) => PopupMenuButton<ExportFormat>(
    tooltip: tooltip,
    onSelected: (f) async => _copy(await ids(), f),
    itemBuilder: (_) => [
      PopupMenuItem(value: ExportFormat.profiles, child: Text(context.t('copy.asProfiles'))),
      PopupMenuItem(value: ExportFormat.table, child: Text(context.t('copy.asTable'))),
    ],
    child: child,
  );

  /// Every id matching the current filters, not just the loaded pages.
  /// Production: `POST /accounts/export` taking the query instead of ids.
  Future<List<String>> _allFilteredIds() async {
    if (!_hasMore) return [for (final r in _rows ?? const <AccountRow>[]) r.id];
    final all = await _repo.list(_me, query: _scoped);
    return [for (final r in all.valueOrNull ?? const <AccountRow>[]) r.id];
  }

  // ------------------------------------------------------------ bulk

  Future<void> _bulkStatus(bool active) async {
    final ok = await AppDialogs.confirm(context, message: context.t(active ? 'bulk.confirmActivate' : 'bulk.confirmDeactivate', {'n': '${_selected.length}'}), destructive: !active);
    if (!ok || !mounted) return;
    final r = await _repo.setActiveMany(_me, _selected.toList(), active: active);
    if (!mounted) return;
    if (r.failureOrNull != null) return AppDialogs.failure(context, r.failureOrNull!);
    setState(() => _selecting = false);
    _selected.clear();
    await _load();
  }

  Future<void> _bulkReassign() async {
    final opts = (await _repo.options(_me)).valueOrNull;
    if (!mounted) return;
    if (opts == null) return AppDialogs.failure(context, const UnauthorizedFailure());
    String? group;
    String? servant;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final servants = [for (final s in opts.servants) if (group != null && s.extra.contains(group)) s];
          return AlertDialog(
            title: Text(context.t('bulk.reassign')),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: group,
                decoration: InputDecoration(labelText: context.t('org.group')),
                items: [for (final g in opts.groups) DropdownMenuItem(value: g.id, child: Text(g.label))],
                onChanged: (v) => set(() {
                  group = v;
                  servant = null;
                }),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: servant,
                decoration: InputDecoration(labelText: context.t('acct.servant')),
                items: [for (final s in servants) DropdownMenuItem(value: s.id, child: Text(s.label))],
                onChanged: (v) => set(() => servant = v),
              ),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.t('common.cancel'))),
              TextButton(onPressed: group == null || servant == null ? null : () => Navigator.pop(ctx, true), child: Text(context.t('common.confirm'))),
            ],
          );
        },
      ),
    );
    if (go != true || !mounted) return;
    final r = await _repo.reassignStudents(_me, _selected.toList(), groupId: group!, servantId: servant!);
    if (!mounted) return;
    if (r.failureOrNull != null) return AppDialogs.failure(context, r.failureOrNull!);
    setState(() => _selecting = false);
    _selected.clear();
    await _load();
  }

  Future<void> _toggle(AccountRow r) async {
    final ok = await AppDialogs.confirm(context, message: context.t(r.active ? 'acct.confirmDeactivate' : 'acct.confirmActivate', {'name': r.fullName}), destructive: r.active);
    if (!ok || !mounted) return;
    final res = await _repo.setActive(_me, r.id, active: !r.active);
    if (!mounted) return;
    if (res.failureOrNull != null) await AppDialogs.failure(context, res.failureOrNull!);
  }

  void _open(AccountRow r) {
    final base = widget.embedded ? '/dash/accounts' : '/staff/accounts';
    context.push('$base/${r.id}');
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return ManagementFrame(
      title: widget.role == null ? context.t('acct.title') : context.t('fam.s.${widget.role!.id}'),
      embedded: widget.embedded,
      actions: [
        if (!_showHistory && rows != null && rows.isNotEmpty && _can('copy') && !_selecting) _copyMenu(_allFilteredIds, tooltip: context.t('copy.allFiltered'), child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.copy_all_outlined))),
        if (!_showHistory && rows != null && rows.isNotEmpty && (_can('bulk_copy') || _can('bulk_status') || _can('bulk_assign')))
          IconButton(
            tooltip: context.t(_selecting ? 'bulk.cancel' : 'bulk.select'),
            icon: Icon(_selecting ? Icons.close : Icons.checklist_rtl_rounded),
            onPressed: () => setState(() {
              _selecting = !_selecting;
              _selected.clear();
            }),
          ),
        if (_can('view_history'))
          IconButton(
            tooltip: context.t('acct.history'),
            icon: Icon(_showHistory ? Icons.people_outline : Icons.history),
            onPressed: () {
              setState(() => _showHistory = !_showHistory);
              _load();
            },
          ),
        if (_canCreate) IconButton(tooltip: context.t('acct.create'), icon: const Icon(Icons.person_add_alt_1_outlined), onPressed: _create),
      ],
      child: _loading
          ? const SkeletonScreen()
          : rows == null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(context.t(_error is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), style: AppText.h3),
                const SizedBox(height: 10),
                PrimaryButton(label: context.t('common.retry'), onPressed: _load),
              ]),
            )
          : _showHistory
          ? _historyView()
          : _list(rows),
    );
  }

  Widget _filters() {
    List<DropdownMenuItem<String?>> items(Map<String, String> m) => [DropdownMenuItem(value: null, child: Text(context.t('acct.all'))), for (final e in m.entries) DropdownMenuItem(value: e.key, child: Text(e.value))];
    final families = _facets.families;
    final stages = _facets.stages;
    final groups = _facets.groups;
    final managers = _facets.managers;
    final roles = _facets.roles;
    final roleLocked = widget.role != null;
    Widget dd(String label, String? value, Map<String, String> m, void Function(String?) on) => SizedBox(
      width: 170,
      child: DropdownButtonFormField<String?>(isExpanded: true, initialValue: m.containsKey(value) ? value : null, decoration: InputDecoration(labelText: label, isDense: true), items: items(m), onChanged: on),
    );
    return Wrap(spacing: 8, runSpacing: 8, children: [
      if (!roleLocked) SizedBox(
        width: 170,
        child: DropdownButtonFormField<UserRole?>(
          isExpanded: true,
          initialValue: _query.role,
          decoration: InputDecoration(labelText: context.t('acct.role'), isDense: true),
          items: [DropdownMenuItem(value: null, child: Text(context.t('acct.all'))), for (final r in roles) DropdownMenuItem(value: r, child: Text(context.t(r.labelKey)))],
          onChanged: (v) => _setQuery(_query.copyWith(role: v, clearRole: v == null)),
        ),
      ),
      if (families.length > 1 && widget.familyId == null) dd(context.t('org.family'), _query.familyId, families, (v) => _setQuery(_query.copyWith(familyId: v, clearFamily: v == null))),
      dd(context.t('org.stage'), _query.stageId, stages, (v) => _setQuery(_query.copyWith(stageId: v, clearStage: v == null))),
      dd(context.t('org.group'), _query.groupId, groups, (v) => _setQuery(_query.copyWith(groupId: v, clearGroup: v == null))),
      dd(context.t('acct.manager'), _query.managerId, managers, (v) => _setQuery(_query.copyWith(managerId: v, clearManager: v == null))),
      SizedBox(
        width: 150,
        child: DropdownButtonFormField<bool?>(
          isExpanded: true,
          initialValue: _query.active,
          decoration: InputDecoration(labelText: context.t('acct.status'), isDense: true),
          items: [
            DropdownMenuItem(value: null, child: Text(context.t('acct.all'))),
            DropdownMenuItem(value: true, child: Text(context.t('org.status.active'))),
            DropdownMenuItem(value: false, child: Text(context.t('org.status.inactive'))),
          ],
          onChanged: (v) => _setQuery(_query.copyWith(active: v, clearActive: v == null)),
        ),
      ),
    ]);
  }

  Widget _selectionBar(List<AccountRow> rows) {
    final allSelected = rows.isNotEmpty && rows.every((r) => _selected.contains(r.id));
    final onlyStudents = _selected.isNotEmpty && rows.where((r) => _selected.contains(r.id)).every((r) => r.role == UserRole.student);
    return Card(
      color: AppColors.goldSoft,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(context.t('bulk.selected', {'n': '${_selected.length}'}), style: AppText.h3),
          TextButton(onPressed: () => setState(() => allSelected ? _selected.clear() : _selected.addAll(rows.map((e) => e.id))), child: Text(context.t(allSelected ? 'bulk.deselectAll' : 'bulk.selectAll'))),
          if (_selected.isNotEmpty && _can('bulk_copy'))
            _copyMenu(() => _selected.toList(), child: Chip(avatar: const Icon(Icons.copy_rounded, size: 18), label: Text(context.t('copy.selected')))),
          if (_selected.isNotEmpty && _can('bulk_status')) ...[
            ActionChip(avatar: const Icon(Icons.check_circle_outline, size: 18), label: Text(context.t('acct.activate')), onPressed: () => _bulkStatus(true)),
            ActionChip(avatar: const Icon(Icons.block, size: 18), label: Text(context.t('acct.deactivate')), onPressed: () => _bulkStatus(false)),
          ],
          if (onlyStudents && _can('bulk_assign')) ActionChip(avatar: const Icon(Icons.swap_horiz, size: 18), label: Text(context.t('bulk.reassign')), onPressed: _bulkReassign),
        ]),
      ),
    );
  }

  Widget _list(List<AccountRow> rows) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.maxScrollExtent - n.metrics.pixels < 400) _loadMore();
        return false;
      },
      child: ListView(
      controller: _scroll,
      padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
      children: [
        if (widget.familyId == null && _me.role == UserRole.admin) ...[
          Text(context.t('fam.globalHint'), style: AppText.caption),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(context.t('fam.openFamily'), style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
            for (final e in _facets.families.entries)
              ActionChip(avatar: const Icon(Icons.family_restroom, size: 16), label: Text(e.value), onPressed: () => context.go('/dash/families/${e.key}/students')),
          ]),
          const SizedBox(height: 8),
        ],
        TextField(onChanged: _onSearch, decoration: InputDecoration(hintText: context.t('acct.search'), prefixIcon: const Icon(Icons.search))),
        const SizedBox(height: 8),
        _filters(),
        const SizedBox(height: 8),
        Text(context.t('acct.count', {'n': '${_total ?? rows.length}'}), style: AppText.caption),
        if (_selecting) _selectionBar(rows),
        const SizedBox(height: 6),
        if (rows.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('acct.none'), style: AppText.bodyMuted))),
        for (final r in rows) _card(r),
        if (_loadingMore) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: SkeletonBox(height: 72, radius: 18)),
        if (_moreFailed) Center(child: TextButton.icon(onPressed: _loadMore, icon: const Icon(Icons.refresh), label: Text(context.t('perf.pageFailed')))),
        if (_hasMore && !_loadingMore && !_moreFailed) Center(child: TextButton(onPressed: _loadMore, child: Text(context.t('acct.loadMore', {'n': '${(_total ?? rows.length) - rows.length}'})))),
      ],
    ));
  }

  Widget _card(AccountRow r) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: _selecting ? () => setState(() => _selected.contains(r.id) ? _selected.remove(r.id) : _selected.add(r.id)) : () => _open(r),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_selecting) Checkbox(value: _selected.contains(r.id), onChanged: (v) => setState(() => v == true ? _selected.add(r.id) : _selected.remove(r.id))),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(r.fullName, style: AppText.h3)),
                StatusChip(context.t(r.active ? 'org.status.active' : 'org.status.inactive'), r.active ? AppColors.success : AppColors.warning),
              ]),
              const SizedBox(height: 4),
              Text('${context.t(r.role.labelKey)} · ${r.accountId}', style: AppText.bodyMuted),
              if (r.email != null || r.phone != null) Text([if (r.email != null) r.email!, if (r.phone != null) r.phone!].join(' · '), style: AppText.caption),
              if (widget.familyId == null && r.displayFamilyName.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Row(children: [Icon(Icons.family_restroom, size: 14, color: AppColors.wine), const SizedBox(width: 4), Flexible(child: Text(r.displayFamilyName, style: AppText.caption.copyWith(fontWeight: FontWeight.w700)))])),
              if (r.displayPlacement.isNotEmpty) Text(r.displayPlacement, style: AppText.caption),
              if (r.mustChangePassword) Padding(padding: const EdgeInsets.only(top: 4), child: StatusChip(context.t('acct.mustChange'), AppColors.wine)),
              if (!_selecting)
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  if (_can('copy')) _copyMenu(() => [r.id], tooltip: context.t('copy.info'), child: Padding(padding: const EdgeInsets.all(10), child: Icon(Icons.copy_rounded, size: 20, color: AppColors.wine))),
                  if (r.canEdit && _can('set_status')) TextButton.icon(onPressed: () => _toggle(r), icon: Icon(r.active ? Icons.block : Icons.check_circle_outline, size: 18), label: Text(context.t(r.active ? 'acct.deactivate' : 'acct.activate'))),
                ]),
            ]),
          ),
        ]),
      ),
    ),
  );

  Widget _historyView() => WindowedListView<AccountAuditEntry>(
    pageSize: 30,
    padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
    items: _history,
    empty: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('acct.noHistory'), style: AppText.bodyMuted))),
    itemBuilder: (context, h, _) =>
        ListTile(
          leading: Icon(h.result == 'ok' ? Icons.history : Icons.gpp_bad_outlined, color: h.result == 'ok' ? null : AppColors.danger),
          title: Text('${context.t('acct.act.${h.action}')}${h.count > 1 ? ' ×${h.count}' : ''}: ${h.createdUserName} (${h.createdAccountId})'),
          subtitle: Text('${context.t(h.createdRole.labelKey)} · ${h.byName}${h.scope.isEmpty ? '' : ' · ${h.scope}'}${h.detail.isEmpty ? '' : '\n${h.detail}'}\n${h.at.toLocal().toString().substring(0, 16)}'),
          isThreeLine: true,
        ),
  );
}

class _CreateSheet extends StatefulWidget {
  const _CreateSheet({required this.repo, required this.options, required this.actor});

  final AccountsRepository repo;
  final AccountFormOptions options;
  final AppUser actor;

  @override
  State<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<_CreateSheet> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _nationalId = TextEditingController();
  final _whatsApp = TextEditingController();
  final _confessionFather = TextEditingController();
  final _confessionChurch = TextEditingController();
  final _registrationNotes = TextEditingController();
  final _serviceClass = TextEditingController();
  final _serviceClassYear = TextEditingController();
  final _building = TextEditingController();
  final _street = TextEditingController();
  final _branchesFrom = TextEditingController();
  final _landmark = TextEditingController();
  final _floor = TextEditingController();
  final _apartment = TextEditingController();
  DateTime? _birthDate;
  bool _isDeacon = false;
  bool _outsideArea = false;
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  late UserRole _role = widget.options.roles.first;
  String? _family;
  String? _group;
  final Set<String> _groups = {};
  String? _servant;
  bool _active = true;
  bool _busy = false;
  bool _hide = true;
  bool _generate = true;

  AccountFormOptions get _o => widget.options;
  bool get _student => _role == UserRole.student;

  @override
  void initState() {
    super.initState();
    _family = _o.fixedFamilyId ?? (_o.families.length == 1 ? _o.families.first.id : null);
    _servant = _o.fixedServantId;
  }

  @override
  void dispose() {
    for (final c in [_name, _id, _email, _phone, _nationalId, _whatsApp, _confessionFather, _confessionChurch, _registrationNotes, _serviceClass, _serviceClassYear, _building, _street, _branchesFrom, _landmark, _floor, _apartment, _pw, _pw2]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) => (value ?? '').trim().isEmpty ? context.t('acct.err.required') : null;

  String _groupLabel(OrgOption g) {
    final stage = _o.stages.where((s) => s.id == g.parentId).firstOrNull;
    return '${stage?.label ?? ''} › ${g.label}';
  }

  List<OrgOption> get _familyGroups => [for (final g in _o.groups) if (_family == null || g.extra.contains(_family)) g];

  Future<void> _submit() async {
    if (!(_key.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final r = await widget.repo.create(
      widget.actor,
      AccountDraft(
        role: _role,
        fullName: _name.text,
        password: _generate ? '' : _pw.text,
        accountId: _id.text,
        email: _student ? '' : _email.text,
        phone: _student ? '' : _phone.text,
        familyId: _family,
        groupId: _group,
        groupIds: _groups.toList(),
        servantId: _servant,
        active: _active,
        birthDate: _student ? null : _birthDate,
        nationalId: _student ? '' : _nationalId.text,
        whatsAppPhone: _student ? '' : _whatsApp.text,
        confessionFather: _student ? '' : _confessionFather.text,
        confessionChurch: _student ? '' : _confessionChurch.text,
        isDeacon: _isDeacon,
        outsideArea: _outsideArea,
        registrationNotes: _registrationNotes.text,
        address: UserAddress(
          building: _building.text.trim(), street: _street.text.trim(), branchesFrom: _branchesFrom.text.trim(),
          landmark: _landmark.text.trim(), floor: _floor.text.trim(), apartment: _apartment.text.trim(),
        ),
        serviceClass: _serviceClass.text,
        serviceClassYear: _serviceClassYear.text,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return;
    }
    _pw.clear();
    _pw2.clear();
    Navigator.pop(context, r.valueOrNull);
  }

  @override
  Widget build(BuildContext context) {
    final servants = [for (final s in _o.servants) if (_group == null || s.extra.contains(_group)) s];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _key,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(context.t('acct.create'), style: AppText.h2),
            const SizedBox(height: 12),
            DropdownButtonFormField<UserRole>(
              initialValue: _role,
              decoration: InputDecoration(labelText: context.t('acct.role')),
              items: [for (final r in _o.roles) DropdownMenuItem(value: r, child: Text(context.t(r.labelKey)))],
              onChanged: (v) => setState(() {
                _role = v ?? _role;
                _group = null;
                _groups.clear();
                _servant = _o.fixedServantId;
              }),
            ),
            const SizedBox(height: 10),
            TextFormField(controller: _name, decoration: InputDecoration(labelText: context.t('acct.fullName'), helperText: context.t('acct.fourPart')), validator: (v) => (v ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).length < 4 ? context.t('acct.err.name') : null),
            const SizedBox(height: 10),
            TextFormField(controller: _id, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: context.t(_student ? 'acct.studentId' : 'acct.accountId'), helperText: context.t('acct.idAuto'))),
            if (!_student) ...[
              const SizedBox(height: 10),
              TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: context.t('acct.email'))),
              const SizedBox(height: 10),
              TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: context.t('acct.phone'))),
            ],
            if (!_student) ...[
              const SizedBox(height: 10),
              TextFormField(controller: _nationalId, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('prof.f.nationalId')), validator: (v) => ProfileValidator.isNationalId(ProfileValidator.digits(v ?? '')) ? null : context.t('prof.err.nationalId')),
              const SizedBox(height: 10),
              FormField<DateTime>(
                initialValue: _birthDate,
                validator: (v) => v == null ? context.t('prof.err.birthDate') : null,
                builder: (state) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.t('prof.f.birthDate')),
                  subtitle: Text(state.value == null ? context.t('acct.err.required') : '${state.value!.year.toString().padLeft(4, '0')}-${state.value!.month.toString().padLeft(2, '0')}-${state.value!.day.toString().padLeft(2, '0')}'),
                  trailing: const Icon(Icons.calendar_month_outlined),
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: _birthDate ?? DateTime(2000), firstDate: DateTime(1900), lastDate: DateTime.now());
                    if (picked != null) { setState(() => _birthDate = picked); state.didChange(picked); }
                  },
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(controller: _whatsApp, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: context.t('acct.whatsApp'))),
              const SizedBox(height: 10),
              TextFormField(controller: _confessionFather, decoration: InputDecoration(labelText: context.t('prof.f.confessionFather')), validator: _required),
              const SizedBox(height: 10),
              TextFormField(controller: _confessionChurch, decoration: InputDecoration(labelText: context.t('prof.f.confessionChurch')), validator: _required),
              const SizedBox(height: 10),
              TextFormField(controller: _serviceClass, decoration: InputDecoration(labelText: context.t('acct.serviceClass')), validator: _required),
              const SizedBox(height: 10),
              TextFormField(controller: _serviceClassYear, decoration: InputDecoration(labelText: context.t('acct.serviceClassYear')), validator: _required),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('prof.f.deacon')), value: _isDeacon, onChanged: (v) => setState(() => _isDeacon = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acct.outsideArea')), value: _outsideArea, onChanged: (v) => setState(() => _outsideArea = v)),
              const SizedBox(height: 6),
              Text(context.t('prof.f.address'), style: AppText.h3),
              for (final entry in <(TextEditingController, String)>[( _building, 'prof.f.building'), (_street, 'prof.f.street'), (_branchesFrom, 'prof.f.branchesFrom'), (_landmark, 'prof.f.landmark'), (_floor, 'prof.f.floor'), (_apartment, 'prof.f.apartment')]) ...[
                const SizedBox(height: 10),
                TextFormField(controller: entry.$1, decoration: InputDecoration(labelText: context.t(entry.$2)), validator: _required),
              ],
              const SizedBox(height: 10),
              TextFormField(controller: _registrationNotes, maxLines: 3, decoration: InputDecoration(labelText: context.t('prof.f.notes'))),
            ],
            const SizedBox(height: 10),
            if (_role == UserRole.secretary || _role == UserRole.assistantSecretary) ...[
              DropdownButtonFormField<String>(
                initialValue: _family,
                decoration: InputDecoration(labelText: context.t('org.family')),
                items: [for (final f in _o.families) DropdownMenuItem(value: f.id, child: Text(f.label))],
                onChanged: _o.fixedFamilyId != null ? null : (v) => setState(() {
                  _family = v;
                  _groups.clear();
                }),
                validator: (v) => v == null ? context.t('acct.err.required') : null,
              ),
              const SizedBox(height: 10),
            ],
            if (_role == UserRole.assistantSecretary)
              Wrap(spacing: 8, children: [
                for (final g in _familyGroups) FilterChip(label: Text(_groupLabel(g)), selected: _groups.contains(g.id), onSelected: (s) => setState(() => s ? _groups.add(g.id) : _groups.remove(g.id))),
              ]),
            if (_role == UserRole.servant || _student) ...[
              DropdownButtonFormField<String>(
                initialValue: _group,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.t('org.group')),
                items: [for (final g in _o.groups) DropdownMenuItem(value: g.id, child: Text(_groupLabel(g)))],
                onChanged: (v) => setState(() {
                  _group = v;
                  if (_o.fixedServantId == null) _servant = null;
                }),
                validator: (v) => v == null ? context.t('acct.err.required') : null,
              ),
              const SizedBox(height: 10),
            ],
            if (_student && _o.fixedServantId == null)
              DropdownButtonFormField<String>(
                initialValue: servants.any((s) => s.id == _servant) ? _servant : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.t('acct.servant')),
                items: [for (final s in servants) DropdownMenuItem(value: s.id, child: Text(s.label))],
                onChanged: (v) => setState(() => _servant = v),
                validator: (v) => v == null ? context.t('acct.err.required') : null,
              ),
            const SizedBox(height: 6),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acct.generatePassword')), subtitle: Text(context.t('acct.generateHint')), value: _generate, onChanged: (v) => setState(() => _generate = v)),
            if (!_generate) ...[
              TextFormField(
                controller: _pw,
                obscureText: _hide,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: context.t('auth.password'), suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _hide = !_hide))),
                validator: (v) => Validators.isValidPassword(v ?? '') ? null : context.t('auth.err.weak'),
              ),
              if (_pw.text.isNotEmpty) PasswordStrengthIndicator(password: _pw.text),
              const SizedBox(height: 10),
              TextFormField(controller: _pw2, obscureText: _hide, decoration: InputDecoration(labelText: context.t('auth.confirmPassword')), validator: (v) => v != _pw.text ? context.t('auth.err.mismatch') : null),
            ],
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('org.status.active')), value: _active, onChanged: (v) => setState(() => _active = v)),
            const SizedBox(height: 6),
            PrimaryButton(label: context.t('acct.create'), loading: _busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
