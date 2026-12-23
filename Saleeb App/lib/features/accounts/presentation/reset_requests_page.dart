import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/account_policy.dart';
import 'package:saleeb_app/features/accounts/domain/reset_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';

/// Password-reset requests the signed-in manager is responsible for (directly
/// or as a higher level). Which buttons appear comes from the live reset chain
/// and the dynamic permissions; the repository re-validates every action.
class ResetRequestsPage extends StatefulWidget {
  const ResetRequestsPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<ResetRequestsPage> createState() => _ResetRequestsPageState();
}

class _ResetRequestsPageState extends State<ResetRequestsPage> {
  final ResetRepository _repo = sl<ResetRepository>();
  List<ResetRequest>? _all;
  Failure? _error;
  bool _loading = true;
  ResetStatus? _status;
  String _q = '';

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

  bool _can(String a) => ResetPolicy.holds(sl<AuthorizationService>(), _me, a);

  Future<void> _load() async {
    if (!mounted) return;
    final r = await _repo.list(_me);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _all = r.valueOrNull;
      _error = r.failureOrNull;
    });
  }

  Color _color(ResetStatus s) => switch (s) {
    ResetStatus.pending => Colors.orange.shade800,
    ResetStatus.inReview => Colors.blue.shade700,
    ResetStatus.approved => Colors.teal.shade700,
    ResetStatus.completed => Colors.green.shade700,
    ResetStatus.rejected => Colors.red.shade700,
    ResetStatus.cancelled || ResetStatus.expired => Colors.grey.shade700,
  };

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final pending = all?.where((r) => r.status == ResetStatus.pending).length ?? 0;
    return ManagementFrame(
      title: context.t('reset.title'),
      embedded: widget.embedded,
      actions: [if (pending > 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: StatusChip('${context.t('reset.pendingCount')}: $pending', Colors.orange.shade800))],
      child: _loading
          ? const SkeletonScreen()
          : all == null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(context.t(_error is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), style: AppText.h3),
                const SizedBox(height: 10),
                PrimaryButton(label: context.t('common.retry'), onPressed: _load),
              ]),
            )
          : _list(all),
    );
  }

  Widget _list(List<ResetRequest> all) {
    final q = _q.toLowerCase();
    final shown = [
      for (final r in all)
        if ((_status == null || r.status == _status) && (q.isEmpty || '${r.targetName} ${r.targetAccountId} ${r.id}'.toLowerCase().contains(q))) r,
    ];
    return ListView(
      padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
      children: [
        TextField(onChanged: (v) => setState(() => _q = v.trim()), decoration: InputDecoration(hintText: context.t('reset.search'), prefixIcon: const Icon(Icons.search))),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          ChoiceChip(label: Text('${context.t('acct.all')} (${all.length})'), selected: _status == null, onSelected: (_) => setState(() => _status = null)),
          for (final s in ResetStatus.values)
            ChoiceChip(label: Text('${context.t(s.labelKey)} (${all.where((r) => r.status == s).length})'), selected: _status == s, onSelected: (_) => setState(() => _status = s)),
        ]),
        const SizedBox(height: 10),
        if (shown.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('reset.none'), style: AppText.bodyMuted))),
        for (final r in shown)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _open(r),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(r.targetName, style: AppText.h3)),
                    StatusChip(context.t(r.status.labelKey), _color(r.status)),
                  ]),
                  const SizedBox(height: 4),
                  Text('${context.t(r.targetRole.labelKey)} · ${r.targetAccountId} · ${r.id}', style: AppText.bodyMuted),
                  Text([r.displayFamilyName, r.displayStageName, r.displayGroupName].where((e) => e.isNotEmpty).join(' › '), style: AppText.caption),
                  Text('${context.t('reset.manager')}: ${r.managerNames.isEmpty ? '—' : r.managerNames.join(context.t('common.listSeparator'))}', style: AppText.caption),
                  Text(r.requestedAt.toLocal().toString().substring(0, 16), style: AppText.caption),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _open(ResetRequest summary) async {
    final d = await _repo.detail(_me, summary.id);
    if (!mounted) return;
    final req = d.valueOrNull;
    if (req == null) {
      await AppDialogs.failure(context, d.failureOrNull ?? const UnauthorizedFailure());
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DetailSheet(repo: _repo, actor: _me, initial: req, can: _can),
    );
    _load();
  }
}

class _DetailSheet extends StatefulWidget {
  const _DetailSheet({required this.repo, required this.actor, required this.initial, required this.can});

  final ResetRepository repo;
  final AppUser actor;
  final ResetRequest initial;
  final bool Function(String) can;

  @override
  State<_DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<_DetailSheet> {
  late ResetRequest _req = widget.initial;
  List<ResetAuditEntry> _history = const [];

  @override
  void initState() {
    super.initState();
    _history0();
  }

  Future<void> _history0() async {
    if (!widget.can('view_history')) return;
    final h = await widget.repo.history(widget.actor, _req.id);
    if (mounted) setState(() => _history = h.valueOrNull ?? const []);
  }

  Future<void> _refresh() async {
    final d = await widget.repo.detail(widget.actor, _req.id);
    if (!mounted) return;
    if (d.valueOrNull != null) setState(() => _req = d.valueOrNull!);
    _history0();
  }

  Future<bool> _run(Future<dynamic> Function() call) async {
    final r = await call();
    if (!mounted) return false;
    final f = r.failureOrNull as Failure?;
    if (f != null) {
      await AppDialogs.failure(context, f);
      await _refresh(); // someone else may have processed it meanwhile
      return false;
    }
    await _refresh();
    return true;
  }

  Future<String?> _ask(String titleKey, {bool password = false}) async {
    final c = TextEditingController();
    final c2 = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t(titleKey)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: c, obscureText: password, maxLines: password ? 1 : 3, decoration: InputDecoration(labelText: context.t(password ? 'auth.newPassword' : 'reset.note'))),
          if (password) ...[
            const SizedBox(height: 8),
            TextField(controller: c2, obscureText: true, decoration: InputDecoration(labelText: context.t('auth.confirmPassword'))),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.t('common.cancel'))),
          TextButton(
            onPressed: () {
              if (password && c.text != c2.text) return;
              Navigator.pop(ctx, c.text);
            },
            child: Text(context.t('common.confirm')),
          ),
        ],
      ),
    );
    return v;
  }

  Widget _btn(String action, String key, IconData icon, Future<void> Function() onTap) {
    if (!widget.can(action) || !_req.canProcess) return const SizedBox.shrink();
    return OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 18), label: Text(context.t(key)));
  }

  @override
  Widget build(BuildContext context) {
    final r = _req;
    final a = widget.actor;
    final open = r.status.isOpen;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        shrinkWrap: true,
        children: [
          Row(children: [
            Expanded(child: Text(r.targetName, style: AppText.h2)),
            StatusChip(context.t(r.status.labelKey), AppColors.wine),
          ]),
          const SizedBox(height: 6),
          Text('${context.t(r.targetRole.labelKey)} · ${r.targetAccountId} · ${r.id}', style: AppText.bodyMuted),
          Text([r.displayFamilyName, r.displayStageName, r.displayGroupName].where((e) => e.isNotEmpty).join(' › '), style: AppText.caption),
          const SizedBox(height: 8),
          Text('${context.t('reset.manager')}: ${r.managerNames.join(context.t('common.listSeparator'))}', style: AppText.body),
          Text('${context.t('reset.handlers')}: ${r.handlerNames.join(context.t('common.listSeparator'))}', style: AppText.caption),
          if (r.processedByName != null) Text('${context.t('reset.processedBy')}: ${r.processedByName}', style: AppText.caption),
          if (!open) Padding(padding: const EdgeInsets.only(top: 6), child: Text(context.t('reset.closedNote'), style: AppText.bodyMuted)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (r.status == ResetStatus.pending) _btn('start_review', 'reset.startReview', Icons.visibility_outlined, () async => _run(() => widget.repo.startReview(a, r.id))),
            if (r.status != ResetStatus.approved) _btn('approve', 'reset.approve', Icons.check_circle_outline, () async => _run(() => widget.repo.approve(a, r.id))),
            _btn('set_password', 'reset.setPassword', Icons.password, () async {
              final pw = await _ask('reset.setPassword', password: true);
              if (pw == null || !context.mounted) return;
              final ok = await _run(() => widget.repo.setPassword(a, r.id, pw));
              if (!ok || !context.mounted) return;
              await AppDialogs.success(context, message: context.t('reset.passwordSet'));
            }),
            _btn('generate_temporary', 'reset.generate', Icons.autorenew, () async {
              final ok = await AppDialogs.confirm(context, message: context.t('reset.generateConfirm'));
              if (!ok || !context.mounted) return;
              final res = await widget.repo.generateTemporary(a, r.id);
              if (!context.mounted) return;
              final temp = res.valueOrNull;
              if (temp == null) {
                await AppDialogs.failure(context, res.failureOrNull ?? const UnauthorizedFailure());
                await _refresh();
                return;
              }
              // Shown once, to the manager only. It is not stored anywhere.
              await AppDialogs.success(context, title: context.t('reset.tempTitle'), message: '$temp\n\n${context.t('reset.tempNote')}');
              await _refresh();
            }),
            _btn('reject', 'reset.reject', Icons.cancel_outlined, () async {
              final note = await _ask('reset.reject');
              if (note == null) return;
              await _run(() => widget.repo.reject(a, r.id, note: note));
            }),
            _btn('add_note', 'reset.addNote', Icons.note_add_outlined, () async {
              final note = await _ask('reset.addNote');
              if (note == null || note.trim().isEmpty) return;
              await _run(() => widget.repo.addNote(a, r.id, note));
            }),
          ]),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(context.t('reset.notes'), style: AppText.h3),
            for (final n in r.notes) ListTile(dense: true, leading: const Icon(Icons.sticky_note_2_outlined), title: Text(n.text), subtitle: Text('${n.byName} · ${n.at.toLocal().toString().substring(0, 16)}')),
          ],
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(context.t('reset.history'), style: AppText.h3),
            for (final h in _history) ListTile(dense: true, leading: const Icon(Icons.history), title: Text(context.t('reset.act.${h.action}')), subtitle: Text('${h.actorName} · ${h.at.toLocal().toString().substring(0, 16)}')),
          ],
        ],
      ),
    );
  }
}
