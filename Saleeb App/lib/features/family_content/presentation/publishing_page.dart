import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/family_content/domain/content_policy_repository.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/home_config/presentation/home_config_cubit.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';

enum PublishingKind { home, intro }

/// Publishing & Scheduling of one family's Home layout or In-App Introduction:
/// approval workflow, publish now, schedule (Africa/Cairo), unpublish, the
/// family's approval policy and the audit trail.
class PublishingPage extends StatefulWidget {
  const PublishingPage({required this.familyId, required this.kind, super.key});

  final String familyId;
  final PublishingKind kind;

  @override
  State<PublishingPage> createState() => _PublishingPageState();
}

class _PublishingPageState extends State<PublishingPage> {
  final _access = sl<FamilyContentAccess>();
  final _reshow = <String>{};
  int _rev = 0;

  bool get _home => widget.kind == PublishingKind.home;

  String get _module => _home ? homeModule : introModule;

  ContentKind get _ck => _home ? ContentKind.homeLayout : ContentKind.introduction;

  bool _can(String a) => _access.can(context.me, _module, a, widget.familyId);

  Future<(WorkflowState?, DateTime?, TourConfig?)> _load() async {
    final me = context.me;
    final fam = widget.familyId;
    if (_home) {
      final r = sl<HomeConfigRepository>();
      return ((await r.workflow(me, fam)).valueOrNull, (await r.scheduledAt(me, fam)).valueOrNull, null);
    }
    final r = sl<InternalOnboardingRepository>();
    return ((await r.workflow(me, fam)).valueOrNull, (await r.scheduledAt(me, fam)).valueOrNull, (await r.draft(me, fam)).valueOrNull?.config);
  }

  Future<void> _run(Future<Result<void>> f, {String? ok}) async {
    final r = await f;
    if (!mounted) return;
    final fail = r.failureOrNull;
    if (fail != null) {
      await AppDialogs.failure(context, fail);
      return;
    }
    // The live home page of the signed-in user may have changed.
    if (_home) await sl<HomeConfigCubit>().load(context.me);
    if (!mounted) return;
    _reshow.clear();
    setState(() => _rev++);
    if (ok != null) await AppDialogs.success(context, message: context.t(ok));
  }

  Future<void> _publish({DateTime? at}) async {
    final me = context.me;
    final fam = widget.familyId;
    final msg = context.t(at == null ? (_home ? 'home.publishConfirm' : 'tour.publishConfirm') : 'content.scheduleConfirm', {'t': cairo(at)});
    if (!await AppDialogs.confirm(context, message: msg, confirmLabel: context.t(at == null ? 'home.publish' : 'content.schedule')) || !mounted) return;
    await _run(_home ? sl<HomeConfigRepository>().publish(me, fam, at: at) : sl<InternalOnboardingRepository>().publish(me, fam, at: at, reshow: {..._reshow}), ok: at == null ? (_home ? 'home.published' : 'tour.published') : 'content.scheduled');
  }

  Future<void> _schedule() async {
    final now = CairoTime.wall(DateTime.now().toUtc()).add(const Duration(hours: 1));
    final d = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: DateTime(2100));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: now.hour, minute: 0));
    if (t == null || !mounted) return;
    final at = CairoTime.fromWall(d.year, d.month, d.day, t.hour, t.minute);
    if (!at.isAfter(DateTime.now().toUtc())) {
      await AppDialogs.error(context, message: context.t('content.err.past'));
      return;
    }
    await _publish(at: at);
  }

  Future<void> _review(ReviewDecision d) async {
    final c = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('content.review.${d.name}')),
        content: TextField(controller: c, maxLines: 3, decoration: InputDecoration(labelText: ctx.t('content.comment'))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))), TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.confirm')))],
      ),
    );
    final text = c.text;
    c.dispose();
    if (go != true || !mounted) return;
    final me = context.me;
    await _run(_home ? sl<HomeConfigRepository>().review(me, widget.familyId, d, comment: text) : sl<InternalOnboardingRepository>().review(me, widget.familyId, d, comment: text));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    return ContentAsync<(WorkflowState?, DateTime?, TourConfig?)>(
      key: ValueKey('pub$fam${widget.kind.name}$_rev'),
      load: () async => Result.ok(await _load()),
      builder: (context, data, _) {
        final (w, at, intro) = data;
        final st = w?.status ?? ContentStatus.draft;
        final pending = st == ContentStatus.submitted || st == ContentStatus.underReview;
        return ListView(
          children: [
            Text(context.t('content.s.${_home ? 'home' : 'intro'}.publishing'), style: AppText.h1),
            const SizedBox(height: 10),
            Panel(
              title: context.t('content.status'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [StatusPill(st), if (at != null) Pill('${context.t('content.goesLive')}: ${cairo(at)}')]),
                  const SizedBox(height: 4),
                  Text(context.t('content.cairoNote'), style: AppText.caption),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if ((st == ContentStatus.draft || st == ContentStatus.rejected) && _can('submit')) PrimaryButton(label: context.t('content.submit'), icon: Icons.send_outlined, dense: true, onPressed: () => _run(_home ? sl<HomeConfigRepository>().submit(me, fam) : sl<InternalOnboardingRepository>().submit(me, fam), ok: 'content.submitted')),
                      if (pending && _can('review')) ...[
                        SecondaryButton(label: context.t('content.approve'), icon: Icons.check_circle_outline, onPressed: () => _review(ReviewDecision.approve)),
                        SecondaryButton(label: context.t('content.reject'), icon: Icons.cancel_outlined, onPressed: () => _review(ReviewDecision.reject)),
                        SecondaryButton(label: context.t('content.requestChanges'), icon: Icons.edit_note, onPressed: () => _review(ReviewDecision.requestChanges)),
                      ],
                      if (_can('publish')) ...[
                        PrimaryButton(label: context.t('home.publish'), icon: Icons.cloud_upload_outlined, dense: true, onPressed: _publish),
                        SecondaryButton(label: context.t('content.schedule'), icon: Icons.schedule, onPressed: _schedule),
                        if (at != null) SecondaryButton(label: context.t('content.cancelSchedule'), icon: Icons.event_busy_outlined, onPressed: () => _run(_home ? sl<HomeConfigRepository>().cancelSchedule(me, fam) : sl<InternalOnboardingRepository>().cancelSchedule(me, fam))),
                        SecondaryButton(label: context.t('verse.unpublish'), icon: Icons.unpublished_outlined, onPressed: () async {
                          if (await AppDialogs.confirm(context, destructive: true, message: context.t('content.unpublishConfirm')) && mounted) {
                            await _run(_home ? sl<HomeConfigRepository>().unpublish(me, fam) : sl<InternalOnboardingRepository>().unpublish(me, fam));
                          }
                        }),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (!_home && intro != null && intro.campaigns.isNotEmpty && _can('publish'))
              Panel(
                title: context.t('content.reshow'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('content.reshowHint'), style: AppText.caption),
                    for (final c in intro.campaigns)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(c.name(context.isArabic)),
                        subtitle: Text('${context.t('tour.revision')}: ${c.revision}'),
                        value: _reshow.contains(c.id),
                        onChanged: (v) => setState(() => v == true ? _reshow.add(c.id) : _reshow.remove(c.id)),
                      ),
                  ],
                ),
              ),
            if (w != null && w.notes.isNotEmpty)
              Panel(
                title: context.t('content.reviewNotes'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final n in w.notes.reversed) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.rate_review_outlined), title: Text(context.t('content.review.${n.decision}')), subtitle: Text('${n.text}\n${cairo(n.at)}'))],
                ),
              ),
            _PolicyPanel(familyId: fam, canEdit: _can('manage_approval'), onChanged: () => setState(() => _rev++)),
            AuditPanel(familyId: fam, kind: _ck),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

class _PolicyPanel extends StatelessWidget {
  const _PolicyPanel({required this.familyId, required this.canEdit, required this.onChanged});

  final String familyId;
  final bool canEdit;
  final VoidCallback onChanged;

  static const _roles = [UserRole.assistantSecretary, UserRole.secretary];

  @override
  Widget build(BuildContext context) {
    final repo = sl<ContentPolicyRepository>();
    return Panel(
      title: context.t('content.policy'),
      child: ContentAsync<ApprovalPolicy>(
        key: ValueKey('policy-$familyId'),
        load: () => repo.policy(familyId),
        builder: (context, p, reload) {
          Future<void> set(ApprovalPolicy next) async {
            if (!canEdit) return;
            final r = await repo.setPolicy(familyId, next);
            if (!context.mounted) return;
            final f = r.failureOrNull;
            if (f != null) {
              await AppDialogs.failure(context, f);
              return;
            }
            await reload();
            onChanged();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (canEdit)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.t('content.policyRequired')),
                  subtitle: Text(context.t('content.policyHint')),
                  value: p.required,
                  onChanged: (v) => set(p.copyWith(required: v)),
                )
              else
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.t('content.policyRequired')),
                  subtitle: Text(context.t('content.policyHint')),
                  trailing: Text(context.t(p.required ? 'season.enabled' : 'content.disabled')),
                ),
              if (p.required && canEdit)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in _roles)
                      FilterChip(
                        label: Text(context.t(r.labelKey)),
                        selected: p.chain.contains(r.id),
                        onSelected: (on) => set(p.copyWith(chain: [for (final x in _roles) if (x.id == r.id ? on : p.chain.contains(x.id)) x.id])),
                      ),
                  ],
                )
              else if (p.required)
                Wrap(
                  spacing: 8,
                  children: [for (final r in _roles) if (p.chain.contains(r.id)) Pill(context.t(r.labelKey))],
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The family's recent content changes: who, what, when, from ${context.l10n.inlineArrow} to. Ids only.
class AuditPanel extends StatelessWidget {
  const AuditPanel({required this.familyId, this.kind, super.key});

  final String familyId;
  final ContentKind? kind;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final access = sl<FamilyContentAccess>();
    final ok = access.can(me, homeModule, 'view_audit', familyId) || access.can(me, introModule, 'view_audit', familyId);
    if (!ok) return const SizedBox.shrink();
    return Panel(
      title: context.t('content.audit'),
      child: ContentAsync<List<ContentAuditEntry>>(
        key: ValueKey('audit-$familyId-${kind?.name}'),
        load: () => sl<ContentPolicyRepository>().audit(familyId, kind: kind),
        builder: (context, rows, _) => rows.isEmpty
            ? Text(context.t('content.auditEmpty'), style: AppText.bodyMuted)
            : Column(
                children: [
                  for (final a in rows)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history, size: 18),
                      title: Text('${a.action}${a.from != null || a.to != null ? '  ${a.from ?? ''} ${context.l10n.inlineArrow} ${a.to ?? ''}' : ''}'),
                      subtitle: Text('${a.actorId} · ${a.contentId} · ${cairo(a.at)}${a.detail.isEmpty ? '' : ' · ${a.detail}'}'),
                    ),
                ],
              ),
      ),
    );
  }
}
