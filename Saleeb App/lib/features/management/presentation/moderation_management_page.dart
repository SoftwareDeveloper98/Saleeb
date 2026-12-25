import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';

/// Reports and content review for the web dashboard and the phone. Approve /
/// dismiss, remove content, warn the owner, add notes and read the history,
/// each only for users who hold that `reports.*` action.
class ModerationManagementPage extends StatefulWidget {
  const ModerationManagementPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<ModerationManagementPage> createState() => _ModerationManagementPageState();
}

class _ModerationManagementPageState extends State<ModerationManagementPage> {
  final _repo = sl<ModerationRepository>();
  final _authz = sl<AuthorizationService>();
  List<ModerationReport> _reports = const [];
  bool _loading = true;
  bool _failed = false;
  ReportStatus? _status = ReportStatus.pending;
  String? _type;

  AppUser get _me => context.me;
  bool _can(String a) => _authz.can(_me, 'reports', a);

  @override
  void initState() {
    super.initState();
    _authz.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _authz.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final r = await _repo.moderationReports(_me, status: _status);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = r.isErr;
      _reports = r.valueOrNull ?? const [];
    });
  }

  Future<void> _after(Future<dynamic> Function() f, {String? ok}) async {
    final res = await f();
    if (!mounted) return;
    final fail = (res as dynamic).failureOrNull;
    if (fail != null) {
      await AppDialogs.failure(context, fail);
    } else if (ok != null) {
      showAppSnack(context, context.t(ok));
    }
    await _load();
  }

  Future<void> _decide(ModerationReport r, {required bool approve}) async {
    var remove = false;
    var warn = false;
    final note = TextEditingController();
    final canRemove = approve && _can('remove_content') && r.targetType != 'profile';
    final canWarn = approve && _can('warn_user') && r.ownerId != null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ctx.t(approve ? 'mod.approveTitle' : 'mod.dismissTitle')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(ctx.t(approve ? 'mod.approveHint' : 'mod.dismissHint'), style: AppText.caption),
                if (canRemove) CheckboxListTile(contentPadding: EdgeInsets.zero, value: remove, onChanged: (v) => set(() => remove = v ?? false), title: Text(ctx.t('mod.removeContent'))),
                if (canWarn) CheckboxListTile(contentPadding: EdgeInsets.zero, value: warn, onChanged: (v) => set(() => warn = v ?? false), title: Text(ctx.t('mod.warnOwner'))),
                if (_can('add_notes')) TextField(controller: note, maxLines: 3, decoration: InputDecoration(labelText: ctx.t('mod.note'))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.confirm'))),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _after(() => _repo.review(_me, r.id, approve: approve, removeContent: remove, warnOwner: warn, note: note.text), ok: 'mod.done');
  }

  Future<void> _addNote(ModerationReport r) async {
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('mod.addNote')),
        content: TextField(controller: c, maxLines: 3, autofocus: true, decoration: InputDecoration(labelText: ctx.t('mod.note'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(ctx.t('common.save'))),
        ],
      ),
    );
    if (text == null || !mounted) return;
    await _after(() => _repo.addNote(_me, r.id, text));
  }

  Future<void> _history() async {
    final res = await _repo.history(_me);
    if (!mounted) return;
    final log = res.valueOrNull ?? const [];
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('mod.history')),
        content: SizedBox(
          width: 480,
          child: log.isEmpty
              ? Text(ctx.t('mod.noHistory'))
              : ListView(
                  shrinkWrap: true,
                  children: [for (final e in log.take(80)) ListTile(dense: true, title: Text('${ctx.t('mod.log.${e.action}')}${e.detail.isEmpty ? '' : ' · ${e.detail}'}'), subtitle: Text('${e.actorName} · ${formatWhen(ctx, e.at)}'))],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.close')))],
      ),
    );
  }

  IconData _icon(String t) => switch (t) { 'post' => Icons.article_outlined, 'comment' => Icons.chat_bubble_outline, 'profile' => Icons.person_outline, _ => Icons.perm_media_outlined };

  String _reasonLabel(BuildContext context, String reason, String reasonEn) {
    final key = 'report.$reason';
    final translated = context.t(key);
    final ar = translated == key ? reason : translated;
    return localizedText(ar, reasonEn.trim());
  }

  Color _color(ReportStatus s) => switch (s) { ReportStatus.pending => AppColors.warning, ReportStatus.actioned => AppColors.success, ReportStatus.dismissed => AppColors.neutral };

  Widget _card(BuildContext context, ModerationReport r) => SaleebCard(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(_icon(r.targetType), color: AppColors.wine),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${context.t('mod.type.${r.targetType}')} · ${_reasonLabel(context, r.reason, r.reasonEn)}',
                style: AppText.h3,
              ),
            ),
            StatusChip(context.t('mod.status.${r.status.name}'), _color(r.status)),
          ],
        ),
        const SizedBox(height: 4),
        Text('${context.t('mod.reportedBy')}: ${r.reporterName}${r.ownerName == null ? '' : '  ·  ${context.t('mod.owner')}: ${r.ownerName}'}', style: AppText.caption),
        Text(formatWhen(context, r.createdAt), style: AppText.caption),
        if (r.excerpt.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(r.excerpt, style: AppText.body, maxLines: 4, overflow: TextOverflow.ellipsis)),
        if (r.mediaUrl != null) Padding(padding: const EdgeInsets.only(top: 6), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(r.mediaUrl!, height: 120, width: 180))),
        for (final n in r.notes) Padding(padding: const EdgeInsets.only(top: 4), child: Text('📝 ${n.authorName}: ${n.text}', style: AppText.caption)),
        if (r.status != ReportStatus.pending)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${context.t('mod.reviewedBy')}: ${r.reviewerName ?? '—'}${r.contentRemoved ? '  ·  ${context.t('mod.removed')}' : ''}${r.userWarned ? '  ·  ${context.t('mod.warned')}' : ''}',
              style: AppText.caption,
            ),
          ),
        Wrap(
          spacing: 6,
          children: [
            if (r.targetType == 'post' || r.targetType == 'media') TextButton.icon(onPressed: () => context.push(AppRoutes.post(r.targetId)), icon: const Icon(Icons.open_in_new, size: 18), label: Text(context.t('common.open'))),
            if (_can('add_notes')) TextButton.icon(onPressed: () => _addNote(r), icon: const Icon(Icons.note_add_outlined, size: 18), label: Text(context.t('mod.addNote'))),
            if (r.status == ReportStatus.pending && _can('review')) ...[
              TextButton.icon(onPressed: () => _decide(r, approve: true), icon: const Icon(Icons.check_circle_outline, size: 18), label: Text(context.t('mod.approve'))),
              TextButton.icon(onPressed: () => _decide(r, approve: false), icon: const Icon(Icons.highlight_off, size: 18), label: Text(context.t('mod.dismiss'))),
            ],
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shown = [for (final r in _reports) if (_type == null || r.targetType == _type) r];
    return ManagementFrame(
      title: context.t('mod.title'),
      embedded: widget.embedded,
      actions: [if (_can('view_history')) TextButton.icon(onPressed: _history, icon: const Icon(Icons.history), label: Text(context.t('mod.history')))],
      child: _loading
          ? const SkeletonScreen()
          : _failed
          ? ErrorState(onRetry: _load)
          : ListView(
              padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (!widget.embedded && _can('view_history')) Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(onPressed: _history, icon: const Icon(Icons.history), label: Text(context.t('mod.history')))),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final s in <ReportStatus?>[null, ...ReportStatus.values])
                      ChoiceChip(
                        label: Text(context.t('mod.status.${s?.name ?? 'all'}')),
                        selected: _status == s,
                        onSelected: (_) {
                          setState(() => _status = s);
                          _load();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in <String?>[null, 'post', 'comment', 'profile', 'media'])
                      FilterChip(label: Text(context.t('mod.type.${t ?? 'all'}')), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
                  ],
                ),
                const SizedBox(height: 10),
                if (shown.isEmpty) ConstrainedBox(constraints: const BoxConstraints(minHeight: 180), child: EmptyState(title: context.t('mod.empty'), icon: Icons.verified_user_outlined)) else for (final r in shown) _card(context, r),
              ],
            ),
    );
  }
}
