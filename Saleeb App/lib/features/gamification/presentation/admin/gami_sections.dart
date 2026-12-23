import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/gamification/domain/gami_access.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/gamification/presentation/admin/gami_editors.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_async.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_ui.dart';

GamiRepository get _repo => sl<GamiRepository>();
GamiAccess get _acc => sl<GamiAccess>();

bool _can(BuildContext c, String action, String fam) => _acc.can(c.me, action, fam);

Future<void> _act(BuildContext context, Future<Result<dynamic>> f, String okKey) async {
  final r = await f;
  if (!context.mounted) return;
  final fail = r.failureOrNull;
  showAppSnack(context, fail == null ? context.t(okKey) : gamiFail(context, fail), error: fail != null);
}

Future<bool> _confirm(BuildContext context, String message) async => await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(content: Text(message), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('common.ok')))]),
    ) ??
    false;

Future<({String primary, String translation})?> _askTextPair(BuildContext context, String title) async {
  final primary = TextEditingController();
  final translation = TextEditingController();
  final r = await showDialog<({String primary, String translation})>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: primary, autofocus: true, maxLength: 300, decoration: InputDecoration(labelText: context.t('gami.reason'), border: const OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: translation, maxLength: 300, decoration: InputDecoration(labelText: context.t(context.isArabic ? 'gami.noteEnglishOptional' : 'gami.noteArabicOptional'), border: const OutlineInputBorder())),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(context, (primary: primary.text.trim(), translation: translation.text.trim())), child: Text(context.t('common.ok')))],
    ),
  );
  primary.dispose();
  translation.dispose();
  if (r == null || r.primary.isEmpty) return null;
  return r;
}

Future<String?> _askText(BuildContext context, String title, {bool required = true}) async {
  final c = TextEditingController();
  final r = await showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, maxLines: 3, decoration: const InputDecoration(border: OutlineInputBorder())),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: Text(context.t('common.ok')))],
    ),
  );
  c.dispose();
  if (r == null || (required && r.isEmpty)) return null;
  return r;
}

// ═════════════════════════════════════════════════ overview

class GamiOverviewSection extends StatelessWidget {
  const GamiOverviewSection({required this.familyId, required this.onGo, super.key});

  final String familyId;
  final ValueChanged<String> onGo;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final n = context.l10n.number;
    return GamiAsync<GamiStats>(
      load: () => _repo.stats(me, familyId),
      builder: (context, s) => ListView(children: [
        AutoGrid(minWidth: 200, children: [
          StatCard(icon: Icons.emoji_events_outlined, label: context.t('gami.s.activeCompetitions'), value: n(s.activeCompetitions), hint: '${context.t('gami.s.total')} ${n(s.competitions)}', onTap: () => onGo('competitions')),
          StatCard(icon: Icons.flag_outlined, label: context.t('gami.s.activeChallenges'), value: n(s.activeChallenges), hint: '${context.t('gami.s.total')} ${n(s.challenges)}', onTap: () => onGo('challenges')),
          StatCard(icon: Icons.pending_actions_outlined, label: context.t('gami.s.pending'), value: n(s.pendingReviews), onTap: () => onGo('submissions')),
          StatCard(icon: Icons.groups_outlined, label: context.t('gami.s.participation'), value: '${n((s.participationRate * 100).round())}%', hint: '${n(s.participants)} / ${n(s.students)}'),
          StatCard(icon: Icons.stars_outlined, label: context.t('gami.s.pointsAwarded'), value: n(s.pointsAwarded), onTap: () => onGo('points')),
          StatCard(icon: Icons.workspace_premium_outlined, label: context.t('gami.s.achievements'), value: n(s.achievementsGranted), onTap: () => onGo('achievements')),
        ]),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, c) {
          final top = Panel(title: context.t('gami.s.topMonth'), child: BoardView(rows: s.topStudents, dense: true, showTotal: false));
          final comps = Panel(title: context.t('gami.s.liveCompetitions'), child: _LiveCompetitions(familyId: familyId));
          return c.maxWidth < 800 ? Column(children: [comps, const SizedBox(height: 12), top]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: comps), const SizedBox(width: 12), Expanded(child: top)]);
        }),
      ]),
    );
  }
}

class _LiveCompetitions extends StatelessWidget {
  const _LiveCompetitions({required this.familyId});

  final String familyId;

  @override
  Widget build(BuildContext context) => GamiAsync<List<Competition>>(
    load: () => _repo.competitions(context.me, familyId),
    builder: (context, list) {
      final now = gamiNow();
      final live = [for (final c in list) if (c.effectiveStatus(now) == GStatus.active || c.effectiveStatus(now) == GStatus.scheduled) c];
      if (live.isEmpty) return Text(context.t('gami.noCompetitions'), style: AppText.bodyMuted);
      return Column(children: [for (final c in live) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.emoji_events_outlined, color: AppColors.gold), title: Text(c.title(context.isArabic)), subtitle: Text('${context.t(c.scope.labelKey)} · ${endsIn(context, c.end, now)}'), trailing: Pill(context.t(c.effectiveStatus(now).labelKey), color: statusColor(c.effectiveStatus(now))))]);
    },
  );
}

// ═════════════════════════════════════════════════ competitions

class GamiCompetitionsSection extends StatefulWidget {
  const GamiCompetitionsSection({required this.familyId, super.key});

  final String familyId;

  @override
  State<GamiCompetitionsSection> createState() => _GamiCompetitionsSectionState();
}

class _GamiCompetitionsSectionState extends State<GamiCompetitionsSection> {
  Future<void> _edit(Competition? c, ManagerScope scope, List<Achievement> ach) => editCompetition(context, actor: context.me, familyId: widget.familyId, initial: c, scope: scope, achievements: ach);

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    return GamiAsync<(List<Competition>, ManagerScope, List<Achievement>)>(
      load: () async {
        final c = await _repo.competitions(me, fam);
        final s = await _repo.scope(me, fam);
        final a = await _repo.achievementDefs(me, fam);
        if (c.valueOrNull == null) return Result.err(c.failureOrNull!);
        if (s.valueOrNull == null) return Result.err(s.failureOrNull!);
        return Result.ok((c.valueOrNull!, s.valueOrNull!, a.valueOrNull ?? const <Achievement>[]));
      },
      builder: (context, d) {
        final (list, scope, ach) = d;
        final now = gamiNow();
        final ar = context.isArabic;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(context.t('gami.s.competitions'), style: AppText.h2)),
            if (_can(context, GamiPerm.compCreate, fam)) FilledButton.icon(onPressed: () => _edit(null, scope, ach), icon: const Icon(Icons.add), label: Text(context.t('gami.newCompetition'))),
          ]),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: PagedTable<Competition>(
                rows: list,
                searchText: (c) => '${c.titleAr} ${c.titleEn}',
                empty: context.t('gami.noCompetitions'),
                onTap: (c) => _edit(c, scope, ach),
                cols: [
                  TableCol(context.t('gami.title0'), (c) => c.title(ar), sort: (c) => c.title(ar)),
                  TableCol(context.t('gami.scope'), (c) => context.t(c.scope.labelKey)),
                  TableCol(context.t('gami.status'), (c) => context.t(c.effectiveStatus(now).labelKey), cell: (c) => Pill(context.t(c.effectiveStatus(now).labelKey), color: statusColor(c.effectiveStatus(now)))),
                  TableCol(context.t('gami.period'), (c) => '${stamp(context, c.start)} ${context.l10n.inlineArrow} ${stamp(context, c.end)}', sort: (c) => c.start),
                ],
                actions: (c) => _CompetitionMenu(c: c, familyId: fam, onEdit: () => _edit(c, scope, ach)),
              ),
            ),
          ),
        ]);
      },
    );
  }
}

class _CompetitionMenu extends StatelessWidget {
  const _CompetitionMenu({required this.c, required this.familyId, required this.onEdit});

  final Competition c;
  final String familyId;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final st = c.effectiveStatus(gamiNow());
    final fam = familyId;
    bool can(String a) => _can(context, a, fam);
    final items = <(String, String)>[
      ('board', 'gami.viewBoard'),
      if (can(GamiPerm.compEdit)) ('edit', 'common.edit'),
      if (can(GamiPerm.compPublish) && (st == GStatus.draft || st == GStatus.paused)) (st == GStatus.draft ? 'publish' : 'resume', st == GStatus.draft ? 'gami.publish' : 'gami.resume'),
      if (can(GamiPerm.compPublish) && (st == GStatus.active || st == GStatus.scheduled)) ('pause', 'gami.pause'),
      if (can(GamiPerm.compPublish) && (st == GStatus.active || st == GStatus.paused)) ('complete', 'gami.endNow'),
      if (can(GamiPerm.compPublish) && st == GStatus.completed && c.resultsPublishedAt == null) ('results', 'gami.publishResults'),
      if (can(GamiPerm.compEdit) && !st.isFinal) ('cancel', 'gami.cancelIt'),
      if (can(GamiPerm.compEdit) && (st == GStatus.completed || st == GStatus.expired || st == GStatus.cancelled)) ('archive', 'gami.archive'),
      if (can(GamiPerm.compDelete) && (st == GStatus.draft || st == GStatus.cancelled)) ('delete', 'common.delete'),
    ];
    return PopupMenuButton<String>(
      onSelected: (v) async {
        switch (v) {
          case 'board':
            await showDialog<void>(context: context, builder: (_) => _BoardDialog(c: c, familyId: familyId));
          case 'edit':
            onEdit();
          case 'publish':
            await _act(context, _repo.setCompetitionStatus(me, c.id, GStatus.active), 'gami.done');
          case 'resume':
            await _act(context, _repo.setCompetitionStatus(me, c.id, GStatus.active), 'gami.done');
          case 'pause':
            await _act(context, _repo.setCompetitionStatus(me, c.id, GStatus.paused), 'gami.done');
          case 'complete':
            if (await _confirm(context, context.t('gami.confirmEnd'))) {
              if (!context.mounted) return;
              await _act(context, _repo.setCompetitionStatus(me, c.id, GStatus.completed), 'gami.done');
            }
          case 'results':
            if (await _confirm(context, context.t('gami.confirmResults'))) {
              if (!context.mounted) return;
              await _act(context, _repo.publishResults(me, c.id), 'gami.done');
            }
          case 'cancel':
            if (await _confirm(context, context.t('gami.confirmCancel'))) {
              if (!context.mounted) return;
              await _act(context, _repo.setCompetitionStatus(me, c.id, GStatus.cancelled), 'gami.done');
            }
          case 'archive':
            await _act(context, _repo.setCompetitionStatus(me, c.id, GStatus.archived), 'gami.done');
          case 'delete':
            if (await _confirm(context, context.t('gami.confirmDelete'))) {
              if (!context.mounted) return;
              await _act(context, _repo.deleteCompetition(me, c.id), 'gami.done');
            }
        }
      },
      itemBuilder: (_) => [for (final i in items) PopupMenuItem(value: i.$1, child: Text(context.t(i.$2)))],
    );
  }
}

class _BoardDialog extends StatelessWidget {
  const _BoardDialog({required this.c, required this.familyId});

  final Competition c;
  final String familyId;

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900, maxHeight: 720),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(c.title(context.isArabic), style: AppText.h2)), IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))]),
          Expanded(
            child: GamiAsync<LeaderboardData>(
              load: () => _repo.board(context.me, familyId, period: Period.all, competitionId: c.id),
              builder: (context, b) => ListView(children: [Podium(rows: b.rows), const SizedBox(height: 8), CompetitionMap(rows: b.rows, milestones: c.milestones, showGroup: true), const SizedBox(height: 12), BoardView(rows: b.rows, showGroup: true, showTotal: false)]),
            ),
          ),
        ]),
      ),
    ),
  );
}


// ═════════════════════════════════════════════════ challenges

class GamiChallengesSection extends StatefulWidget {
  const GamiChallengesSection({required this.familyId, super.key});

  final String familyId;

  @override
  State<GamiChallengesSection> createState() => _GamiChallengesSectionState();
}

class _GamiChallengesSectionState extends State<GamiChallengesSection> {
  Future<void> _edit(Challenge? c, ManagerScope scope, FamilyGamiConfig cfg, List<Achievement> ach, List<Competition> comps) => editChallenge(context, actor: context.me, familyId: widget.familyId, initial: c, scope: scope, config: cfg, achievements: ach, competitions: comps, canShopPoints: _can(context, GamiPerm.ptsDistribute, widget.familyId));

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    return GamiAsync<(List<Challenge>, ManagerScope, FamilyGamiConfig, List<Achievement>, List<Competition>)>(
      load: () async {
        final c = await _repo.challenges(me, fam);
        if (c.valueOrNull == null) return Result.err(c.failureOrNull!);
        final s = await _repo.scope(me, fam);
        final cfg = await _repo.config(me, fam);
        if (s.valueOrNull == null || cfg.valueOrNull == null) return Result.err((s.failureOrNull ?? cfg.failureOrNull)!);
        final a = await _repo.achievementDefs(me, fam);
        final k = await _repo.competitions(me, fam);
        return Result.ok((c.valueOrNull!, s.valueOrNull!, cfg.valueOrNull!, a.valueOrNull ?? const <Achievement>[], k.valueOrNull ?? const <Competition>[]));
      },
      builder: (context, d) {
        final (list, scope, cfg, ach, comps) = d;
        final now = gamiNow();
        final ar = context.isArabic;
        final groups = {for (final g in scope.allGroups) g.id: g.name};
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(context.t('gami.s.challenges'), style: AppText.h2)),
            if (_can(context, GamiPerm.chCreate, fam)) FilledButton.icon(onPressed: () => _edit(null, scope, cfg, ach, comps), icon: const Icon(Icons.add), label: Text(context.t('gami.newChallenge'))),
          ]),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: PagedTable<Challenge>(
                rows: list,
                searchText: (c) => '${c.titleAr} ${c.titleEn}',
                empty: context.t('gami.noChallenges'),
                onTap: (c) => _edit(c, scope, cfg, ach, comps),
                cols: [
                  TableCol(context.t('gami.title0'), (c) => c.title(ar), sort: (c) => c.title(ar)),
                  TableCol(context.t('gami.audience'), (c) => c.wholeFamily ? context.t('gami.wholeFamily') : c.groupIds.map((g) => groups[g] ?? g).join(context.t('common.listSeparator'))),
                  TableCol(context.t('gami.points'), (c) => context.l10n.number(c.points), numeric: true, sort: (c) => c.points),
                  TableCol(context.t('gami.status'), (c) => context.t(c.effectiveStatus(now).labelKey), cell: (c) => Pill(context.t(c.effectiveStatus(now).labelKey), color: statusColor(c.effectiveStatus(now)))),
                  TableCol(context.t('gami.endsAt'), (c) => stamp(context, c.end), sort: (c) => c.end),
                ],
                actions: (c) => _ChallengeMenu(c: c, onEdit: () => _edit(c, scope, cfg, ach, comps)),
              ),
            ),
          ),
        ]);
      },
    );
  }
}

class _ChallengeMenu extends StatelessWidget {
  const _ChallengeMenu({required this.c, required this.onEdit});

  final Challenge c;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = c.familyId;
    final st = c.effectiveStatus(gamiNow());
    final items = <(String, String)>[
      if (_can(context, GamiPerm.chEdit, fam)) ('edit', 'common.edit'),
      if (_can(context, GamiPerm.compPublish, fam) && (st == GStatus.draft || st == GStatus.paused)) (st == GStatus.draft ? 'publish' : 'resume', st == GStatus.draft ? 'gami.publish' : 'gami.resume'),
      if (_can(context, GamiPerm.compPublish, fam) && (st == GStatus.active || st == GStatus.scheduled)) ('pause', 'gami.pause'),
      if (_can(context, GamiPerm.chEdit, fam) && !st.isFinal) ('cancel', 'gami.cancelIt'),
      if (_can(context, GamiPerm.chEdit, fam) && st.isFinal && st != GStatus.archived) ('archive', 'gami.archive'),
      if (_can(context, GamiPerm.chDelete, fam)) ('delete', 'common.delete'),
    ];
    return PopupMenuButton<String>(
      onSelected: (v) async {
        switch (v) {
          case 'edit':
            onEdit();
          case 'publish' || 'resume':
            await _act(context, _repo.setChallengeStatus(me, c.id, GStatus.active), 'gami.done');
          case 'pause':
            await _act(context, _repo.setChallengeStatus(me, c.id, GStatus.paused), 'gami.done');
          case 'cancel':
            if (await _confirm(context, context.t('gami.confirmCancel'))) {
              if (!context.mounted) return;
              await _act(context, _repo.setChallengeStatus(me, c.id, GStatus.cancelled), 'gami.done');
            }
          case 'archive':
            await _act(context, _repo.setChallengeStatus(me, c.id, GStatus.archived), 'gami.done');
          case 'delete':
            if (await _confirm(context, context.t('gami.confirmDelete'))) {
              if (!context.mounted) return;
              await _act(context, _repo.deleteChallenge(me, c.id), 'gami.done');
            }
        }
      },
      itemBuilder: (_) => [for (final i in items) PopupMenuItem(value: i.$1, child: Text(context.t(i.$2)))],
    );
  }
}

// ═════════════════════════════════════════════════ submissions (review workspace)

class GamiSubmissionsSection extends StatefulWidget {
  const GamiSubmissionsSection({required this.familyId, super.key});

  final String familyId;

  @override
  State<GamiSubmissionsSection> createState() => _GamiSubmissionsSectionState();
}

class _GamiSubmissionsSectionState extends State<GamiSubmissionsSection> {
  int _f = 0;
  String? _sel;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final labels = [context.t('gami.f.pending'), context.t('gami.ss.approved'), context.t('gami.ss.rejected'), context.t('gami.f.all')];
    return GamiAsync<List<SubmissionView>>(
      key: ValueKey(widget.familyId),
      load: () => _repo.submissions(me, widget.familyId),
      builder: (context, all) {
        final list = [
          for (final v in all)
            if (_f == 3 || (_f == 0 && v.submission.status.isPending) || (_f == 1 && v.submission.status == SubStatus.approved) || (_f == 2 && v.submission.status == SubStatus.rejected)) v,
        ];
        final sel = list.where((v) => v.submission.id == _sel).firstOrNull ?? (list.isEmpty ? null : list.first);
        final listView = ListView(children: [
          for (final v in list)
            Card(
              color: v.submission.id == sel?.submission.id ? AppColors.blush : null,
              child: ListTile(
                selected: v.submission.id == sel?.submission.id,
                onTap: () {
                  setState(() => _sel = v.submission.id);
                  if (MediaQuery.sizeOf(context).width < 900) showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: 0.8, builder: (_, sc) => SingleChildScrollView(controller: sc, padding: const EdgeInsets.all(16), child: _SubmissionDetail(view: v, familyId: widget.familyId))));
                },
                leading: CircleAvatar(backgroundColor: AppColors.blush, child: Text(v.student.name.isEmpty ? '?' : String.fromCharCode(v.student.name.runes.first))),
                title: Text(v.student.name, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                subtitle: Text('${v.challenge.title(context.isArabic)}\n${stamp(context, v.submission.submittedAt)}'),
                isThreeLine: true,
                trailing: Pill(context.t(v.submission.status.labelKey), color: subColor(v.submission.status)),
              ),
            ),
        ]);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, children: [for (var i = 0; i < labels.length; i++) ChoiceChip(label: Text(labels[i]), selected: _f == i, onSelected: (_) => setState(() => _f = i))]),
          const SizedBox(height: 10),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(context.t('gami.noSubmissions'), style: AppText.bodyMuted))
                : LayoutBuilder(builder: (context, c) => c.maxWidth < 900 ? listView : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 380, child: listView), const SizedBox(width: 14), Expanded(child: SingleChildScrollView(child: sel == null ? const SizedBox.shrink() : _SubmissionDetail(view: sel, familyId: widget.familyId)))])),
          ),
        ]);
      },
    );
  }
}

class _SubmissionDetail extends StatelessWidget {
  const _SubmissionDetail({required this.view, required this.familyId});

  final SubmissionView view;
  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final s = view.submission;
    final ar = context.isArabic;
    final displayNote = ar ? (s.note.isNotEmpty ? s.note : s.noteEn) : (s.noteEn.isNotEmpty ? s.noteEn : s.note);
    final canApprove = s.status.isPending && _can(context, GamiPerm.chApprove, familyId);
    final canReject = s.status.isPending && _can(context, GamiPerm.chReject, familyId);
    return Panel(
      title: view.challenge.title(ar),
      action: Pill(context.t(s.status.labelKey), color: subColor(s.status)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [CircleAvatar(backgroundColor: AppColors.blush, child: Text(view.student.name.isEmpty ? '?' : String.fromCharCode(view.student.name.runes.first))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(view.student.name, style: AppText.h3), Text(view.student.groupName, style: AppText.caption)])), Text('+${context.l10n.number(view.challenge.points)}', style: AppText.h2.copyWith(color: AppColors.gold))]),
        const SizedBox(height: 10),
        Text('${context.t('gami.submittedAt')}: ${stamp(context, s.submittedAt)}', style: AppText.caption),
        if (view.reviewerName.isNotEmpty) Text('${context.t('gami.assignedTo')}: ${view.reviewerName}', style: AppText.caption),
        if (view.challenge.requirements(ar).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${context.t('gami.requirements')}: ${view.challenge.requirements(ar)}', style: AppText.caption)),
        const SizedBox(height: 10),
        Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(12)), child: Text(displayNote.isEmpty ? context.t('gami.noNote') : displayNote, style: AppText.body)),
        if (s.evidence.isNotEmpty) ...[const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: [for (final e in s.evidence) ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 120, height: 120, child: AppImage(e, fit: BoxFit.cover)))])],
        if (s.reviews.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(context.t('gami.reviewHistory'), style: AppText.h3),
          for (final r in s.reviews) ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(r.approved ? Icons.check_circle : Icons.cancel, color: r.approved ? AppColors.success : AppColors.danger), title: Text('${r.approved ? context.t('gami.ss.approved') : context.t('gami.ss.rejected')}${r.override ? ' · ${context.t('gami.override')}' : ''}'), subtitle: Text('${r.reviewerId == 'system' ? context.t('gami.system') : (view.reviewerName.isNotEmpty && r.reviewerId == s.assignedReviewerId ? view.reviewerName : r.reviewerId)} · ${stamp(context, r.at)}${r.reason.isEmpty ? '' : '\n${r.reason}'}')),
        ],
        if (canApprove || canReject) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (canApprove) FilledButton.icon(onPressed: () => _act(context, _repo.review(me, s.id, approve: true), 'gami.approvedOk'), icon: const Icon(Icons.check), label: Text(context.t('gami.approve'))),
            if (canReject)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  final why = await _askText(context, context.t('gami.rejectReason'));
                  if (why != null && context.mounted) await _act(context, _repo.review(me, s.id, approve: false, reason: why), 'gami.rejectedOk');
                },
                icon: const Icon(Icons.close),
                label: Text(context.t('gami.reject')),
              ),
          ]),
        ],
      ]),
    );
  }
}

// ═════════════════════════════════════════════════ leaderboards

class GamiBoardsSection extends StatefulWidget {
  const GamiBoardsSection({required this.familyId, super.key});

  final String familyId;

  @override
  State<GamiBoardsSection> createState() => _GamiBoardsSectionState();
}

class _GamiBoardsSectionState extends State<GamiBoardsSection> {
  String? _group;
  String? _comp;
  Period _period = Period.week;
  bool _map = false;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    final family = _can(context, GamiPerm.lbFamily, fam);
    return GamiAsync<(ManagerScope, List<Competition>)>(
      load: () async {
        final s = await _repo.scope(me, fam);
        final c = await _repo.competitions(me, fam);
        if (s.valueOrNull == null) return Result.err(s.failureOrNull!);
        return Result.ok((s.valueOrNull!, c.valueOrNull ?? const <Competition>[]));
      },
      builder: (context, d) {
        final (scope, comps) = d;
        final gid = _group ?? (family ? null : scope.groups.firstOrNull?.id);
        return ListView(children: [
          Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(
              width: 260,
              child: DropdownButtonFormField<String?>(
                initialValue: gid,
                decoration: InputDecoration(labelText: context.t('gami.boardOf'), border: const OutlineInputBorder(), isDense: true),
                items: [if (family) DropdownMenuItem<String?>(value: null, child: Text(context.t('gami.wholeFamily'))), for (final g in scope.groups) DropdownMenuItem<String?>(value: g.id, child: Text('${g.stageName} · ${g.name}'))],
                onChanged: (v) => setState(() {
                  _group = v;
                  _comp = null;
                }),
              ),
            ),
            SizedBox(
              width: 260,
              child: DropdownButtonFormField<String?>(
                initialValue: _comp,
                decoration: InputDecoration(labelText: context.t('gami.competition'), border: const OutlineInputBorder(), isDense: true),
                items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('gami.allPoints'))), for (final c in comps) DropdownMenuItem<String?>(value: c.id, child: Text(c.title(context.isArabic)))],
                onChanged: (v) => setState(() => _comp = v),
              ),
            ),
            if (_comp == null) PeriodChips(value: _period, onChanged: (p) => setState(() => _period = p)),
            IconButton(tooltip: context.t('gami.map'), onPressed: () => setState(() => _map = !_map), icon: Icon(_map ? Icons.format_list_numbered : Icons.route_rounded)),
          ]),
          const SizedBox(height: 12),
          GamiAsync<LeaderboardData>(
            key: ValueKey('$gid-$_comp-$_period'),
            load: () => _repo.board(me, fam, groupId: gid, period: _period, competitionId: _comp),
            builder: (context, b) {
              final ms = comps.where((c) => c.id == _comp).firstOrNull?.milestones ?? const [50, 100, 200, 300];
              return Column(children: [Podium(rows: b.rows), const SizedBox(height: 8), if (_map) CompetitionMap(rows: b.rows, milestones: ms) else BoardView(rows: b.rows)]);
            },
          ),
        ]);
      },
    );
  }
}

// ═════════════════════════════════════════════════ achievements

class GamiAchievementsSection extends StatelessWidget {
  const GamiAchievementsSection({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final manage = _can(context, GamiPerm.achManage, familyId);
    return GamiAsync<(List<Achievement>, Map<String, int>)>(
      load: () async {
        final a = await _repo.achievementDefs(me, familyId);
        if (a.valueOrNull == null) return Result.err(a.failureOrNull!);
        final c = await _repo.achievementCounts(me, familyId);
        return Result.ok((a.valueOrNull!, c.valueOrNull ?? const <String, int>{}));
      },
      builder: (context, d) {
        final (list, counts) = d;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(context.t('gami.s.achievements'), style: AppText.h2)),
            if (manage) ...[
              OutlinedButton.icon(onPressed: list.isEmpty ? null : () => _grant(context, list), icon: const Icon(Icons.card_giftcard), label: Text(context.t('gami.grant'))),
              const SizedBox(width: 8),
              FilledButton.icon(onPressed: () => editAchievement(context, actor: me, familyId: familyId), icon: const Icon(Icons.add), label: Text(context.t('gami.newAchievement'))),
            ],
          ]),
          const SizedBox(height: 10),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(context.t('gami.noAchievementDefs'), style: AppText.bodyMuted))
                : SingleChildScrollView(child: AutoGrid(minWidth: 170, children: [for (final a in list) Stack(children: [AchievementTile(achievement: a, onTap: manage ? () => editAchievement(context, actor: me, familyId: familyId, initial: a) : null, source: '${context.t('gami.earnedBy')} ${context.l10n.number(counts[a.id] ?? 0)}'), if (!a.enabled) PositionedDirectional(top: 6, end: 6, child: Pill(context.t('gami.disabled'), color: AppColors.textMuted))])])),
          ),
        ]);
      },
    );
  }

  Future<void> _grant(BuildContext context, List<Achievement> defs) async {
    final me = context.me;
    final students = (await _repo.students(me, familyId)).valueOrNull ?? const <PersonLite>[];
    if (!context.mounted) return;
    String? stu;
    String? ach;
    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(context.t('gami.grant')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(decoration: InputDecoration(labelText: context.t('gami.student'), border: const OutlineInputBorder()), items: [for (final s in students) DropdownMenuItem(value: s.id, child: Text(s.name))], onChanged: (v) => set(() => stu = v)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(decoration: InputDecoration(labelText: context.t('gami.achievement'), border: const OutlineInputBorder()), items: [for (final a in defs) DropdownMenuItem(value: a.id, child: Text(a.name(context.isArabic)))], onChanged: (v) => set(() => ach = v)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.t('common.cancel'))),
            FilledButton(
              onPressed: stu == null || ach == null
                  ? null
                  : () async {
                      Navigator.pop(ctx);
                      await _act(context, _repo.grantAchievement(me, familyId, stu!, ach!), 'gami.done');
                    },
              child: Text(context.t('gami.grant')),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════ points

class GamiPointsSection extends StatefulWidget {
  const GamiPointsSection({required this.familyId, super.key});

  final String familyId;

  @override
  State<GamiPointsSection> createState() => _GamiPointsSectionState();
}

class _GamiPointsSectionState extends State<GamiPointsSection> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  final _reasonEn = TextEditingController();
  String? _student;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    _reasonEn.dispose();
    super.dispose();
  }

  Future<void> _send(bool adjust) async {
    final amt = int.tryParse(_amount.text.trim()) ?? 0;
    final me = context.me;
    if (_student == null) return showAppSnack(context, context.t('gami.pickStudent'), error: true);
    final r = await (adjust ? _repo.adjust(me, widget.familyId, _student!, amt, _reason.text, reasonEn: _reasonEn.text) : _repo.distribute(me, widget.familyId, _student!, amt, _reason.text, reasonEn: _reasonEn.text));
    if (!mounted) return;
    final f = r.failureOrNull;
    showAppSnack(context, f == null ? context.t('gami.done') : gamiFail(context, f), error: f != null);
    if (f == null) {
      _amount.clear();
      _reason.clear();
      _reasonEn.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    final dist = _can(context, GamiPerm.ptsDistribute, fam);
    final adj = _can(context, GamiPerm.ptsAdjust, fam);
    return GamiAsync<(List<PersonLite>, List<PointsTx>)>(
      load: () async {
        final l = await _repo.ledger(me, fam);
        if (l.valueOrNull == null) return Result.err(l.failureOrNull!);
        final s = await _repo.students(me, fam);
        return Result.ok((s.valueOrNull ?? const <PersonLite>[], l.valueOrNull!));
      },
      builder: (context, d) {
        final (students, ledger) = d;
        final names = {for (final s in students) s.id: s.name};
        final reversed = {for (final t in ledger) if (t.reversalOf.isNotEmpty) t.reversalOf};
        final n = context.l10n.number;
        return ListView(children: [
          if (dist || adj)
            Panel(
              title: context.t('gami.manualPoints'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.t('gami.separateNote'), style: AppText.caption),
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  SizedBox(width: 240, child: DropdownButtonFormField<String>(initialValue: _student, decoration: InputDecoration(labelText: context.t('gami.student'), border: const OutlineInputBorder(), isDense: true), items: [for (final s in students) DropdownMenuItem(value: s.id, child: Text(s.name))], onChanged: (v) => setState(() => _student = v))),
                  SizedBox(width: 120, child: TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(signed: true), decoration: InputDecoration(labelText: context.t('gami.amount'), border: const OutlineInputBorder(), isDense: true))),
                  SizedBox(width: 280, child: TextField(controller: _reason, maxLength: 120, decoration: InputDecoration(labelText: context.t('gami.reason'), border: const OutlineInputBorder(), isDense: true, counterText: ''))),
                  SizedBox(width: 280, child: TextField(controller: _reasonEn, maxLength: 120, decoration: InputDecoration(labelText: context.t(context.isArabic ? 'gami.noteEnglishOptional' : 'gami.noteArabicOptional'), border: const OutlineInputBorder(), isDense: true, counterText: ''))),
                  if (dist) FilledButton.icon(onPressed: () => _send(false), icon: const Icon(Icons.add_circle_outline), label: Text(context.t('gami.distribute'))),
                  if (adj) OutlinedButton.icon(onPressed: () => _send(true), icon: const Icon(Icons.tune), label: Text(context.t('gami.adjust'))),
                ]),
              ]),
            ),
          const SizedBox(height: 14),
          Panel(
            title: context.t('gami.ledger'),
            child: PagedTable<PointsTx>(
              rows: ledger,
              searchText: (t) => '${names[t.studentId] ?? t.studentId} ${t.reason} ${t.reasonEn}',
              cols: [
                TableCol(context.t('gami.date'), (t) => stamp(context, t.at), sort: (t) => t.at),
                TableCol(context.t('gami.student'), (t) => names[t.studentId] ?? t.studentId, sort: (t) => names[t.studentId] ?? t.studentId),
                TableCol(context.t('gami.amount'), (t) => (t.amount > 0 ? '+' : '') + n(t.amount), numeric: true, sort: (t) => t.amount, cell: (t) => Text((t.amount > 0 ? '+' : '') + n(t.amount), style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: t.amount >= 0 ? AppColors.success : AppColors.danger))),
                TableCol(context.t('gami.reason'), (t) => t.displayReason(context.isArabic)),
                TableCol(context.t('gami.type'), (t) => context.t(t.kind.labelKey)),
                TableCol(context.t('gami.balance'), (t) => '${n(t.before)} ${context.l10n.inlineArrow} ${n(t.after)}'),
                TableCol(context.t('gami.by'), (t) => t.issuerId == 'system' ? context.t('gami.system') : t.issuerId),
              ],
              actions: (t) => adj && t.reversalOf.isEmpty && t.kind != PointsKind.reversal && !reversed.contains(t.id)
                  ? IconButton(
                      tooltip: context.t('gami.reverse'),
                      icon: const Icon(Icons.undo),
                      onPressed: () async {
                        final why = await _askTextPair(context, context.t('gami.reverseReason'));
                        if (why != null && context.mounted) await _act(context, _repo.reverse(me, t.id, why.primary, reasonEn: why.translation), 'gami.done');
                      },
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ]);
      },
    );
  }
}

// ═════════════════════════════════════════════════ history

class GamiHistorySection extends StatelessWidget {
  const GamiHistorySection({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return ListView(children: [
      Panel(
        title: context.t('gami.pastCompetitions'),
        child: GamiAsync<List<Competition>>(
          load: () => _repo.competitions(me, familyId),
          builder: (context, list) {
            final now = gamiNow();
            final past = [for (final c in list) if (c.effectiveStatus(now).isFinal) c];
            if (past.isEmpty) return Text(context.t('gami.noHistory'), style: AppText.bodyMuted);
            return Column(children: [
              for (final c in past)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.history, color: AppColors.gold),
                  title: Text(c.title(context.isArabic)),
                  subtitle: Text('${stamp(context, c.start)} ${context.l10n.inlineArrow} ${stamp(context, c.end)}'),
                  trailing: Wrap(spacing: 6, children: [if (c.resultsPublishedAt != null) Pill(context.t('gami.resultsOut'), color: AppColors.success), Pill(context.t(c.effectiveStatus(now).labelKey), color: statusColor(c.effectiveStatus(now)))]),
                  onTap: () => showDialog<void>(context: context, builder: (_) => _BoardDialog(c: c, familyId: familyId)),
                ),
            ]);
          },
        ),
      ),
      const SizedBox(height: 14),
      Panel(
        title: context.t('gami.auditLog'),
        child: GamiAsync<List<GamiAudit>>(
          load: () => _repo.audit(me, familyId),
          builder: (context, list) => PagedTable<GamiAudit>(
            rows: list,
            searchText: (a) => '${a.action} ${a.target} ${a.actorId}',
            cols: [
              TableCol(context.t('gami.date'), (a) => stamp(context, a.at), sort: (a) => a.at),
              TableCol(context.t('gami.action'), (a) => a.action),
              TableCol(context.t('gami.by'), (a) => a.actorId),
              TableCol(context.t('gami.target'), (a) => '${a.target} ${a.detail}'.trim()),
            ],
          ),
        ),
      ),
    ]);
  }
}

// ═════════════════════════════════════════════════ analytics

class GamiAnalyticsSection extends StatelessWidget {
  const GamiAnalyticsSection({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final n = context.l10n.number;
    return GamiAsync<(GamiStats, FamilyGamiConfig?)>(
      load: () async {
        final s = await _repo.stats(me, familyId);
        if (s.valueOrNull == null) return Result.err(s.failureOrNull!);
        return Result.ok((s.valueOrNull!, (await _repo.config(me, familyId)).valueOrNull));
      },
      builder: (context, d) {
        final (s, cfg) = d;
        final ar = context.isArabic;
        final cats = [for (final e in s.byCategory.entries) MapEntry<String, num>(cfg?.category(e.key)?.name(ar) ?? context.t('gami.uncategorized'), e.value)]..sort((a, b) => b.value.compareTo(a.value));
        final decided = s.approved + s.rejected;
        return ListView(children: [
          AutoGrid(minWidth: 200, children: [
            StatCard(icon: Icons.groups_outlined, label: context.t('gami.s.participation'), value: '${n((s.participationRate * 100).round())}%', hint: '${n(s.participants)} / ${n(s.students)}'),
            StatCard(icon: Icons.fact_check_outlined, label: context.t('gami.s.approvalRate'), value: decided == 0 ? '—' : '${n((s.approved * 100 / decided).round())}%', hint: '${n(s.approved)} / ${n(decided)}'),
            StatCard(icon: Icons.pending_actions_outlined, label: context.t('gami.s.pending'), value: n(s.pendingReviews)),
            StatCard(icon: Icons.stars_outlined, label: context.t('gami.s.pointsAwarded'), value: n(s.pointsAwarded)),
          ]),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final byCat = Panel(title: context.t('gami.s.byCategory'), child: BarList(entries: cats));
            final top = Panel(title: context.t('gami.s.topMonth'), child: BoardView(rows: s.topStudents, dense: true, showTotal: false));
            return c.maxWidth < 800 ? Column(children: [byCat, const SizedBox(height: 12), top]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: byCat), const SizedBox(width: 12), Expanded(child: top)]);
          }),
        ]);
      },
    );
  }
}

// ═════════════════════════════════════════════════ settings

class GamiSettingsSection extends StatefulWidget {
  const GamiSettingsSection({required this.familyId, super.key});

  final String familyId;

  @override
  State<GamiSettingsSection> createState() => _GamiSettingsSectionState();
}

class _GamiSettingsSectionState extends State<GamiSettingsSection> {
  FamilyGamiConfig? _c;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final fam = widget.familyId;
    final edit = _can(context, GamiPerm.settings, fam);
    return GamiAsync<FamilyGamiConfig>(
      listen: false,
      load: () => _repo.config(me, fam),
      builder: (context, loaded) {
        final c = _c ?? loaded;
        final days = [DateTime.saturday, DateTime.sunday, DateTime.monday, DateTime.tuesday, DateTime.wednesday, DateTime.thursday, DateTime.friday];
        return ListView(children: [
          Panel(
            title: context.t('gami.s.settings'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('gami.enabledFamily')), value: c.enabled, onChanged: edit ? (v) => setState(() => _c = c.copyWith(enabled: v)) : null),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('gami.allowResubmit')), value: c.allowResubmit, onChanged: edit ? (v) => setState(() => _c = c.copyWith(allowResubmit: v)) : null),
              Row(children: [Expanded(child: Text(context.t('gami.weekStart'))), DropdownButton<int>(value: c.weekStartDay, items: [for (final d in days) DropdownMenuItem(value: d, child: Text(context.t('gami.day.$d')))], onChanged: edit ? (v) => setState(() => _c = c.copyWith(weekStartDay: v)) : null)]),
              Text(context.t('gami.cairoNote'), style: AppText.caption),
              const Divider(height: 24),
              Row(children: [Expanded(child: Text('${context.t('gami.servantMax')}: ${context.l10n.number(c.servantMaxPoints)}')), SizedBox(width: 220, child: Slider(min: 0, max: 1000, divisions: 20, value: c.servantMaxPoints.toDouble().clamp(0, 1000), onChanged: edit ? (v) => setState(() => _c = c.copyWith(servantMaxPoints: v.round())) : null))]),
              Row(children: [Expanded(child: Text('${context.t('gami.reminderHours')}: ${context.l10n.number(c.reminderHours)}')), SizedBox(width: 220, child: Slider(min: 1, max: 72, divisions: 71, value: c.reminderHours.toDouble().clamp(1, 72), onChanged: edit ? (v) => setState(() => _c = c.copyWith(reminderHours: v.round())) : null))]),
              const Divider(height: 24),
              Text(context.t('gami.shopMapping'), style: AppText.h3),
              Text(context.t('gami.shopMappingHint'), style: AppText.caption),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('gami.shopMappingOn')), value: c.shopMapping, onChanged: edit ? (v) => setState(() => _c = c.copyWith(shopMapping: v)) : null),
              if (c.shopMapping) Row(children: [Expanded(child: Text('${context.t('gami.shopRatio')}: 1 ${context.l10n.inlineArrow} ${context.l10n.number(c.shopRatio)}')), SizedBox(width: 220, child: Slider(min: 1, max: 10, divisions: 9, value: c.shopRatio.toDouble().clamp(1, 10), onChanged: edit ? (v) => setState(() => _c = c.copyWith(shopRatio: v.round())) : null))]),
            ]),
          ),
          const SizedBox(height: 12),
          Panel(
            title: context.t('gami.categories'),
            action: edit ? TextButton.icon(onPressed: () => setState(() => _c = c.copyWith(categories: [...c.categories, GamiCategory(id: 'c${DateTime.now().microsecondsSinceEpoch}', nameAr: '', nameEn: '')])), icon: const Icon(Icons.add), label: Text(context.t('gami.addCategory'))) : null,
            child: Column(children: [
              for (final k in c.categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Icon(gamiIcon(k.icon), color: AppColors.gold),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(key: ValueKey('${k.id}-ar'), initialValue: k.nameAr, enabled: edit, decoration: InputDecoration(labelText: context.t('gami.nameAr'), isDense: true, border: const OutlineInputBorder()), onChanged: (v) => _c = c.copyWith(categories: [for (final x in c.categories) x.id == k.id ? GamiCategory(id: k.id, nameAr: v, nameEn: x.nameEn, icon: x.icon) : x]))),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(key: ValueKey('${k.id}-en'), initialValue: k.nameEn, enabled: edit, decoration: InputDecoration(labelText: context.t('gami.nameEn'), isDense: true, border: const OutlineInputBorder()), onChanged: (v) => _c = c.copyWith(categories: [for (final x in c.categories) x.id == k.id ? GamiCategory(id: k.id, nameAr: x.nameAr, nameEn: v, icon: x.icon) : x]))),
                    if (edit) IconButton(onPressed: () => setState(() => _c = c.copyWith(categories: [for (final x in c.categories) if (x.id != k.id) x])), icon: const Icon(Icons.delete_outline)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (edit) FilledButton.icon(onPressed: () => _act(context, _repo.saveConfig(me, _c ?? loaded), 'gami.saved'), icon: const Icon(Icons.save_outlined), label: Text(context.t('common.save'))),
            if (me.role == UserRole.admin) OutlinedButton.icon(onPressed: () => context.go(DashRoutes.permissions), icon: const Icon(Icons.admin_panel_settings_outlined), label: Text(context.t('gami.openPermissions'))),
          ]),
        ]);
      },
    );
  }
}
