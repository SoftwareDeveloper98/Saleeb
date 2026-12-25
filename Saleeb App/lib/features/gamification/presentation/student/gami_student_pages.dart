import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/pill_tabs.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_segmented.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart' show AutoGrid, Pill;
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/gamification/domain/gami_routes.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_async.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_ui.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

GamiRepository get _repo => sl<GamiRepository>();

/// A scrollable column no wider than a readable web layout.
class _Body extends StatelessWidget {
  const _Body({required this.children, this.maxWidth = 1100});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: children)),
  );
}

// ═════════════════════════════════════════════════ hub (the Competition tab)

/// Student ${context.l10n.inlineArrow} Competition tab: home, challenges, competitions, boards and
/// achievements of the student's OWN family, in one place.
class GamiHubPage extends StatefulWidget {
  const GamiHubPage({super.key});

  @override
  State<GamiHubPage> createState() => _GamiHubPageState();
}

class _GamiHubPageState extends State<GamiHubPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final labels = [context.t('gami.tab.home'), context.t('gami.tab.challenges'), context.t('gami.tab.competitions'), context.t('gami.tab.leaderboard'), context.t('gami.tab.achievements')];
    return SaleebPage(
      title: context.t('gami.title'),
      subtitle: context.t('gami.subtitle'),
      child: Column(
        children: [
          PillTabs(labels: labels, selected: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: switch (_tab) {
                  0 => _HomeTab(onGo: (i) => setState(() => _tab = i)),
                  1 => const _ChallengesTab(),
                  2 => const _CompetitionsTab(),
                  3 => const _BoardTab(),
                  _ => const _AchievementsTab(),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.onGo});

  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return GamiAsync<StudentOverview>(
      load: () => _repo.overview(me),
      builder: (context, o) {
        final now = gamiNow();
        final summary = PointsSummary(week: o.weekPoints, month: o.monthPoints, total: o.totalPoints, familyRank: o.familyRank, groupRank: o.groupRank);
        final active = SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(context.t('gami.activeChallenges'), action: TextButton(onPressed: () => onGo(1), child: Text(context.t('gami.viewAll')))),
            if (o.activeChallenges.isEmpty) Text(context.t('gami.noChallenges'), style: AppText.bodyMuted) else AutoGrid(minWidth: 260, children: [for (final v in o.activeChallenges.take(4)) ChallengeCard(view: v, now: now, onTap: () => context.push(GamiRoutes.studentChallenge(v.challenge.id)))]),
          ]),
        );
        final deadlines = o.deadlines.isEmpty
            ? const SizedBox.shrink()
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle(context.t('gami.deadlines')),
                for (final v in o.deadlines)
                  SaleebCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    onTap: () => context.push(GamiRoutes.studentChallenge(v.challenge.id)),
                    child: Row(children: [Icon(Icons.alarm_rounded, color: AppColors.warning), const SizedBox(width: 10), Expanded(child: Text(v.challenge.title(context.isArabic), style: AppText.body.copyWith(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), Flexible(child: Text(endsIn(context, v.challenge.end, now), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: AppText.caption))]),
                  ),
              ]);
        final comps = o.myCompetitions.isEmpty
            ? const SizedBox.shrink()
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle(context.t('gami.myCompetitions'), action: TextButton(onPressed: () => onGo(2), child: Text(context.t('gami.viewAll')))),
                AutoGrid(minWidth: 260, children: [for (final c in o.myCompetitions.take(2)) CompetitionCard(competition: c, now: now, onTap: () => context.push(GamiRoutes.studentCompetition(c.id)))]),
              ]);
        Widget preview(String title, List<BoardRow> rows) => rows.isEmpty
            ? const SizedBox.shrink()
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SectionTitle(title, action: TextButton(onPressed: () => onGo(3), child: Text(context.t('gami.viewAll')))), BoardView(rows: rows, dense: true, showGroup: false, showTotal: false)]);
        final ach = o.recentAchievements.isEmpty
            ? const SizedBox.shrink()
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle(context.t('gami.recentAchievements'), action: TextButton(onPressed: () => onGo(4), child: Text(context.t('gami.viewAll')))),
                SizedBox(
                  height: 172 *
                      (MediaQuery.textScalerOf(context).scale(1) > 1
                          ? MediaQuery.textScalerOf(context).scale(1)
                          : 1),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final (e, a) in o.recentAchievements)
                        SizedBox(
                          width: 130,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: AchievementTile(achievement: a, earnedAt: e.at),
                          ),
                        ),
                    ],
                  ),
                ),
              ]);
        return SaleebRefresh(
          onRefresh: () async {},
          child: LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth < 900) {
                return _Body(children: [summary, active, deadlines, comps, preview(context.t('gami.familyTop'), o.familyTop), preview(context.t('gami.groupTop'), o.groupTop), ach]);
              }
              return _Body(maxWidth: 1200, children: [
                summary,
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 3, child: Column(children: [active, comps, deadlines])),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [preview(context.t('gami.familyTop'), o.familyTop), preview(context.t('gami.groupTop'), o.groupTop), ach])),
                ]),
              ]);
            },
          ),
        );
      },
    );
  }
}

// ═════════════════════════════════════════════════ challenges

class _ChallengesTab extends StatefulWidget {
  const _ChallengesTab();

  @override
  State<_ChallengesTab> createState() => _ChallengesTabState();
}

class _ChallengesTabState extends State<_ChallengesTab> {
  int _f = 0;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final filters = [context.t('gami.f.all'), context.t('gami.f.open'), context.t('gami.f.mine'), context.t('gami.f.done')];
    return GamiAsync<List<ChallengeView>>(
      load: () => _repo.myChallenges(me),
      builder: (context, all) {
        final now = gamiNow();
        final list = [
          for (final v in all)
            if (_f == 0 ||
                (_f == 1 && v.canJoin) ||
                (_f == 2 && v.state != MyState.notJoined && v.state != MyState.completed && v.state != MyState.expired && v.state != MyState.cancelled) ||
                (_f == 3 && v.state == MyState.completed))
              v,
        ];
        return Column(children: [
          PillTabs(labels: filters, selected: _f, onChanged: (i) => setState(() => _f = i)),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? EmptyState(icon: Icons.flag_outlined, title: context.t('gami.noChallenges'))
                : WindowedListView<ChallengeView>(pageSize: 12, padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), separatorHeight: 12, items: list, itemBuilder: (context, v, _) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: ChallengeCard(view: v, now: now, onTap: () => context.push(GamiRoutes.studentChallenge(v.challenge.id)))))),
          ),
        ]);
      },
    );
  }
}

/// More ${context.l10n.inlineArrow} Achievements: the family Achievements gallery of the Competitions &
/// Achievements feature, as a page of its own. Staff manage the same feature in
/// its workspace, so they are sent there.
class GamiAchievementsPage extends StatelessWidget {
  const GamiAchievementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    if (!me.isStudent) return const _ToStaffWorkspace();
    return SaleebPage(title: context.t('gami.tab.achievements'), onBack: context.backOrHome, child: _Body(children: [AchievementsGallery(studentId: me.id)]));
  }
}

/// More ${context.l10n.inlineArrow} Challenges: the same challenges list as the Competition tab.
class GamiChallengesPage extends StatelessWidget {
  const GamiChallengesPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.me.isStudent) return const _ToStaffWorkspace();
    return SaleebPage(title: context.t('gami.tab.challenges'), onBack: context.backOrHome, child: const _ChallengesTab());
  }
}

class _ToStaffWorkspace extends StatefulWidget {
  const _ToStaffWorkspace();

  @override
  State<_ToStaffWorkspace> createState() => _ToStaffWorkspaceState();
}

class _ToStaffWorkspaceState extends State<_ToStaffWorkspace> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.replace(AppRoutes.staffCompetitions);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Challenge details: what to do, the reward, and the Join / Submit flow.
class GamiChallengePage extends StatelessWidget {
  const GamiChallengePage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('gami.challenge'),
      onBack: () => context.canPop() ? context.pop() : context.go(GamiRoutes.student),
      child: GamiAsync<ChallengeView>(
        key: ValueKey(id),
        load: () => _repo.challengeFor(me, id),
        builder: (context, v) => _ChallengeBody(view: v),
      ),
    );
  }
}

class _ChallengeBody extends StatefulWidget {
  const _ChallengeBody({required this.view});

  final ChallengeView view;

  @override
  State<_ChallengeBody> createState() => _ChallengeBodyState();
}

class _ChallengeBodyState extends State<_ChallengeBody> {
  bool _busy = false;

  Future<void> _do(Future<dynamic> Function() f, String ok) async {
    setState(() => _busy = true);
    final r = await f();
    if (!mounted) return;
    setState(() => _busy = false);
    final fail = r.failureOrNull;
    if (fail == null) TouchFeedback.alert();
    showAppSnack(context, fail == null ? context.t(ok) : gamiFail(context, fail), error: fail != null);
  }

  Future<void> _submit() async {
    final v = widget.view;
    final res = await showModalBottomSheet<({String note, String noteEn, List<String> evidence})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _SubmitSheet(challenge: v.challenge),
    );
    if (res == null || !mounted) return;
    await _do(() => _repo.submit(context.me, v.challenge.id, note: res.note, noteEn: res.noteEn, evidence: res.evidence), v.challenge.approvalRequired ? 'gami.submitted' : 'gami.autoApproved');
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.view;
    final c = v.challenge;
    final ar = context.isArabic;
    final n = context.l10n.number;
    final now = gamiNow();
    final sub = v.submission;
    final rejected = v.state == MyState.rejected ? sub?.lastReview : null;
    final info = SaleebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 6, runSpacing: 6, children: [
          Pill(stateLabel(context, v.state), color: myStateColor(v.state)),
          if (v.categoryName.isNotEmpty) Pill(v.categoryName, color: AppColors.purple),
          Pill(context.t(v.status.labelKey), color: statusColor(v.status)),
        ]),
        const SizedBox(height: 10),
        Text(c.title(ar), style: AppText.h1),
        const SizedBox(height: 6),
        Text(c.desc(ar), style: AppText.body),
        if (c.requirements(ar).isNotEmpty) ...[const SizedBox(height: 14), Text(context.t('gami.requirements'), style: AppText.h3), Text(c.requirements(ar), style: AppText.body)],
        const SizedBox(height: 14),
        _fact(Icons.stars_rounded, context.t('gami.reward'), '+${n(c.points)} ${context.t('gami.pointsUnit')}'),
        if (c.achievementId != null) _fact(Icons.workspace_premium_rounded, context.t('gami.achievement'), context.t('gami.hasAchievement')),
        _fact(Icons.play_circle_outline_rounded, context.t('gami.startsAt'), stamp(context, c.start)),
        _fact(Icons.flag_circle_outlined, context.t('gami.endsAt'), '${stamp(context, c.end)} · ${endsIn(context, c.end, now)}'),
        _fact(Icons.fact_check_outlined, context.t('gami.evidence'), context.t(c.evidence.labelKey)),
        _fact(Icons.verified_user_outlined, context.t('gami.approval'), context.t(c.approvalRequired ? 'gami.approvalYes' : 'gami.approvalNo')),
        if (c.maxParticipants > 0) _fact(Icons.groups_rounded, context.t('gami.participants'), '${n(v.joined)} / ${n(c.maxParticipants)}'),
      ]),
    );
    final action = SaleebCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.t('gami.yourProgress'), style: AppText.h3),
        const SizedBox(height: 8),
        _Steps(state: v.state),
        if (rejected != null) ...[
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.dangerBg, borderRadius: BorderRadius.circular(12)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline, color: AppColors.danger, size: 18), const SizedBox(width: 8), Expanded(child: Text('${context.t('gami.rejectedBecause')}: ${rejected.reason}', style: AppText.body))])),
        ],
        if (v.state == MyState.completed) Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [Icon(Icons.check_circle, color: AppColors.success), const SizedBox(width: 8), Expanded(child: Text('${context.t('gami.earned')} +${n(c.points)}', style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: AppColors.success)))])),
        if (sub != null && sub.status.isPending) Padding(padding: const EdgeInsets.only(top: 10), child: Text(context.t('gami.waitingReview'), style: AppText.bodyMuted)),
        const SizedBox(height: 14),
        if (v.canJoin) PrimaryButton(label: context.t('gami.join'), icon: Icons.flag_rounded, loading: _busy, onPressed: () => _do(() => _repo.join(context.me, c.id), 'gami.joined')),
        if (v.full && v.state == MyState.notJoined) Text(context.t('gami.err.full'), style: AppText.bodyMuted),
        if (v.canSubmit) ...[PrimaryButton(label: v.state == MyState.rejected ? context.t('gami.resubmit') : context.t('gami.submit'), icon: Icons.send_rounded, gold: true, loading: _busy, onPressed: _submit), const SizedBox(height: 8)],
        if (v.participation != null && v.participation!.status.isActive && v.state != MyState.rejected) SecondaryButton(label: context.t('gami.leave'), onPressed: () => _do(() => _repo.cancelParticipation(context.me, c.id), 'gami.left')),
        if (v.status == GStatus.scheduled) Text(context.t('gami.notStarted'), style: AppText.bodyMuted),
      ]),
    );
    return LayoutBuilder(
      builder: (context, cts) => _Body(children: [
        if (c.cover != null && c.cover!.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 160, child: AppImage(c.cover!, fit: BoxFit.cover))),
        const SizedBox(height: 10),
        if (cts.maxWidth < 800) ...[info, const SizedBox(height: 12), action] else Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: info), const SizedBox(width: 16), Expanded(flex: 2, child: action)]),
      ]),
    );
  }

  Widget _fact(IconData i, String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Icon(i, size: 18, color: AppColors.gold), const SizedBox(width: 8), Text('$k: ', style: AppText.caption), Expanded(child: Text(v, style: AppText.body.copyWith(fontWeight: FontWeight.w700)))]),
  );
}

/// Joined ${context.l10n.inlineArrow} Submitted ${context.l10n.inlineArrow} Reviewed ${context.l10n.inlineArrow} Done.
class _Steps extends StatelessWidget {
  const _Steps({required this.state});

  final MyState state;

  @override
  Widget build(BuildContext context) {
    final idx = switch (state) {
      MyState.notJoined || MyState.cancelled || MyState.expired => -1,
      MyState.joined || MyState.inProgress => 0,
      MyState.submitted => 1,
      MyState.underReview => 2,
      MyState.rejected => 2,
      MyState.completed => 3,
    };
    final labels = [context.t('gami.step.joined'), context.t('gami.step.submitted'), context.t('gami.step.review'), context.t('gami.step.done')];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(children: [
              AnimatedContainer(duration: const Duration(milliseconds: 300), width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, color: i <= idx ? (state == MyState.rejected && i == 2 ? AppColors.danger : AppColors.success) : AppColors.blush), child: Icon(i <= idx ? (state == MyState.rejected && i == 2 ? Icons.close : Icons.check) : Icons.circle_outlined, size: 16, color: i <= idx ? AppColors.white : AppColors.textMuted)),
              const SizedBox(height: 4),
              Text(labels[i], style: AppText.caption, textAlign: TextAlign.center),
            ]),
          ),
        ],
      ],
    );
  }
}

class _SubmitSheet extends StatefulWidget {
  const _SubmitSheet({required this.challenge});

  final Challenge challenge;

  @override
  State<_SubmitSheet> createState() => _SubmitSheetState();
}

class _SubmitSheetState extends State<_SubmitSheet> {
  final _note = TextEditingController();
  final _noteTranslation = TextEditingController();
  final _evidence = <String>[];
  String? _err;

  @override
  void dispose() {
    _note.dispose();
    _noteTranslation.dispose();
    super.dispose();
  }

  void _send() {
    final ev = widget.challenge.evidence;
    if (ev.needsText && _note.text.trim().isEmpty) return setState(() => _err = 'gami.err.needText');
    if (ev.needsImage && _evidence.isEmpty) return setState(() => _err = 'gami.err.needImage');
    final primary = _note.text.trim();
    final translation = _noteTranslation.text.trim();
    final isArabic = context.isArabic;
    Navigator.pop(context, (note: isArabic ? primary : translation, noteEn: isArabic ? translation : primary, evidence: List<String>.from(_evidence)));
  }

  @override
  Widget build(BuildContext context) {
    final ev = widget.challenge.evidence;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('gami.submit'), style: AppText.h2),
          Text(widget.challenge.title(context.isArabic), style: AppText.bodyMuted),
          const SizedBox(height: 12),
          if (ev != EvidenceKind.image) ...[
            TextField(controller: _note, maxLines: 4, maxLength: 1000, decoration: InputDecoration(labelText: context.t(ev.needsText ? 'gami.noteRequired' : 'gami.noteOptional'), border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _noteTranslation, maxLines: 3, maxLength: 1000, decoration: InputDecoration(labelText: context.t(context.isArabic ? 'gami.noteEnglishOptional' : 'gami.noteArabicOptional'), border: const OutlineInputBorder())),
          ],
          if (ev != EvidenceKind.none && ev != EvidenceKind.text) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in _evidence) Stack(children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 72, height: 72, child: AppImage(e, fit: BoxFit.cover))), PositionedDirectional(top: 0, end: 0, child: InkWell(onTap: () => setState(() => _evidence.remove(e)), child: const CircleAvatar(radius: 10, backgroundColor: AppColors.black54, child: Icon(Icons.close, size: 12, color: AppColors.white))))]),
              if (_evidence.length < 4)
                InkWell(
                  onTap: () async {
                    final p = await pickMedia(context);
                    if (p != null && mounted) setState(() => _evidence.add(p));
                  },
                  child: Container(width: 72, height: 72, decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.gold)), child: Icon(Icons.add_a_photo_outlined, color: AppColors.wine)),
                ),
            ]),
          ],
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(context.t(_err!), style: AppText.caption.copyWith(color: AppColors.danger))),
          const SizedBox(height: 14),
          PrimaryButton(label: context.t('gami.sendForReview'), icon: Icons.send_rounded, onPressed: _send),
        ]),
      ),
    );
  }
}

// ═════════════════════════════════════════════════ competitions

class _CompetitionsTab extends StatelessWidget {
  const _CompetitionsTab();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return GamiAsync<List<Competition>>(
      load: () => _repo.myCompetitions(me),
      builder: (context, list) {
        final now = gamiNow();
        if (list.isEmpty) return EmptyState(icon: Icons.emoji_events_outlined, title: context.t('gami.noCompetitions'));
        return WindowedListView<Competition>(pageSize: 12, padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), separatorHeight: 12, items: list, itemBuilder: (context, c, _) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: CompetitionCard(competition: c, now: now, onTap: () => context.push(GamiRoutes.studentCompetition(c.id))))));
      },
    );
  }
}

/// One competition: rules, board and the journey map.
class GamiCompetitionPage extends StatefulWidget {
  const GamiCompetitionPage({required this.id, super.key});

  final String id;

  @override
  State<GamiCompetitionPage> createState() => _GamiCompetitionPageState();
}

class _GamiCompetitionPageState extends State<GamiCompetitionPage> {
  bool _map = true;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('gami.competition'),
      onBack: () => context.canPop() ? context.pop() : context.go(GamiRoutes.student),
      child: GamiAsync<(Competition, LeaderboardData?, bool)>(
        key: ValueKey(widget.id),
        load: () async {
          final comps = await _repo.myCompetitions(me);
          final list = comps.valueOrNull;
          if (list == null) return Result.err(comps.failureOrNull!);
          final c = list.where((x) => x.id == widget.id).firstOrNull;
          if (c == null) return const Result.err(NotFoundFailure('competition'));
          final joined = (await _repo.joinedCompetitionIds(me)).valueOrNull ?? const <String>{};
          final isIn = joined.contains(c.id);
          final board = c.showLeaderboard && isIn ? (await _repo.studentBoard(me, family: true, period: Period.all, competitionId: c.id)).valueOrNull : null;
          return Result.ok((c, board, isIn));
        },
        builder: (context, d) {
          final (c, board, joined) = d;
          final ar = context.isArabic;
          final now = gamiNow();
          final st = c.effectiveStatus(now);
          final head = SaleebCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [Pill(context.t(st.labelKey), color: statusColor(st)), Pill(context.t(c.scope.labelKey), color: AppColors.purple), Pill(context.t(c.scoring.labelKey), color: AppColors.info)]),
              const SizedBox(height: 8),
              Text(c.title(ar), style: AppText.h1),
              Text(c.desc(ar), style: AppText.body),
              const SizedBox(height: 10),
              Text('${stamp(context, c.start)} ${context.l10n.inlineArrow} ${stamp(context, c.end)}${st == GStatus.active ? ' · ${endsIn(context, c.end, now)}' : ''}', style: AppText.caption),
              if (c.prizePoints.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${context.t('gami.prizes')}: ${[for (var i = 0; i < c.prizePoints.length; i++) '#${context.l10n.number(i + 1)} +${context.l10n.number(c.prizePoints[i])}'].join('  ')}', style: AppText.caption.copyWith(color: AppColors.gold, fontWeight: FontWeight.w800))),
              if (c.resultsPublishedAt != null) Padding(padding: const EdgeInsets.only(top: 6), child: Pill(context.t('gami.resultsOut'), color: AppColors.success)),
              if (!joined && !c.autoEnroll && !st.isFinal) Padding(padding: const EdgeInsets.only(top: 10), child: PrimaryButton(label: context.t('gami.joinCompetition'), icon: Icons.add_rounded, onPressed: () async {
                final r = await _repo.joinCompetition(me, c.id);
                if (!context.mounted) return;
                showAppSnack(context, r.failureOrNull == null ? context.t('gami.joined') : gamiFail(context, r.failureOrNull!), error: r.failureOrNull != null);
              })),
            ]),
          );
          final rows = board?.rows ?? const <BoardRow>[];
          final body = <Widget>[
            head,
            if (board == null) Padding(padding: const EdgeInsets.all(20), child: Text(joined ? context.t('gami.err.hidden') : context.t('gami.joinToSee'), style: AppText.bodyMuted, textAlign: TextAlign.center)) else ...[
              const SizedBox(height: 12),
              Podium(rows: rows),
              SectionTitle(
                context.t(_map ? 'gami.journey' : 'gami.leaderboard'),
                action: SaleebSegmented<bool>(
                  segments: [
                    SaleebSegment(value: true, icon: Icons.route_rounded, label: context.t('gami.map')),
                    SaleebSegment(value: false, icon: Icons.format_list_numbered, label: context.t('gami.list')),
                  ],
                  selected: _map,
                  onChanged: (v) => setState(() => _map = v),
                ),
              ),
              if (_map) CompetitionMap(rows: rows, milestones: c.milestones, showGroup: true),
              SectionTitle(context.t('gami.leaderboard')),
              BoardView(rows: rows, showGroup: true, showTotal: false),
            ],
          ];
          return _Body(children: body);
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════ boards

class _BoardTab extends StatefulWidget {
  const _BoardTab();

  @override
  State<_BoardTab> createState() => _BoardTabState();
}

class _BoardTabState extends State<_BoardTab> {
  bool _family = true;
  Period _period = Period.week;
  bool _map = false;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return GamiAsync<LeaderboardData>(
      key: ValueKey('$_family-$_period'),
      load: () => _repo.studentBoard(me, family: _family, period: _period),
      builder: (context, b) => _Body(children: [
        Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SaleebSegmented<bool>(
            segments: [
              SaleebSegment(value: false, icon: Icons.group_outlined, label: context.t('gami.myGroup')),
              SaleebSegment(value: true, icon: Icons.family_restroom, label: context.t('gami.myFamily')),
            ],
            selected: _family,
            onChanged: (v) => setState(() => _family = v),
          ),
          PeriodChips(value: _period, onChanged: (p) => setState(() => _period = p)),
        ]),
        const SizedBox(height: 12),
        if (b.me != null)
          SaleebCard(
            gradient: LinearGradient(colors: [AppColors.wine, AppColors.wineDark]),
            child: Row(children: [
              RankMedal(b.me!.entry.rank, size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(context.t('gami.yourPlace'), style: AppText.body.copyWith(color: AppColors.white, fontWeight: FontWeight.w800))),
              ChangeArrow(b.me!.entry.change),
              const SizedBox(width: 8),
              Text(context.l10n.number(b.me!.entry.points), style: AppText.h2.copyWith(color: AppColors.goldLight)),
            ]),
          ),
        const SizedBox(height: 12),
        Podium(rows: b.rows),
        SectionTitle(context.t('gami.leaderboard'), action: IconButton(tooltip: context.t('gami.map'), onPressed: () => setState(() => _map = !_map), icon: Icon(_map ? Icons.format_list_numbered : Icons.route_rounded))),
        if (_map) CompetitionMap(rows: b.rows, milestones: const [50, 100, 200, 300]) else BoardView(rows: b.rows),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════ achievements

class _AchievementsTab extends StatelessWidget {
  const _AchievementsTab();

  @override
  Widget build(BuildContext context) => _Body(children: [AchievementsGallery(studentId: context.me.id)]);
}

/// The trophy gallery of one student (profile and the Competition tab).
class AchievementsGallery extends StatelessWidget {
  const AchievementsGallery({required this.studentId, this.title = true, super.key});

  final String studentId;
  final bool title;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return GamiAsync<List<(StudentAchievement, Achievement)>>(
      key: ValueKey('ach-$studentId'),
      load: () => _repo.achievementsOf(me, studentId),
      builder: (context, list) {
        final n = context.l10n.number;
        if (list.isEmpty) return Padding(padding: const EdgeInsets.all(20), child: Column(children: [Icon(Icons.workspace_premium_outlined, size: 48, color: AppColors.gold), const SizedBox(height: 8), Text(context.t('gami.noAchievements'), style: AppText.bodyMuted, textAlign: TextAlign.center)]));
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title) SectionTitle('${context.t('gami.achievements')} (${n(list.length)})'),
          AutoGrid(minWidth: 150, children: [
            for (final (e, a) in list)
              AchievementTile(achievement: a, earnedAt: e.at, source: _sourceLabel(context, e), onTap: () => showDialog<void>(context: context, builder: (_) => _AchievementDialog(a: a, e: e))),
          ]),
        ]);
      },
    );
  }

  String _sourceLabel(BuildContext c, StudentAchievement e) => switch (e.sourceType) {
    'challenge' => c.t('gami.fromChallenge'),
    'competition' => c.t('gami.fromCompetition'),
    _ => '',
  };
}

class _AchievementDialog extends StatelessWidget {
  const _AchievementDialog({required this.a, required this.e});

  final Achievement a;
  final StudentAchievement e;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return AlertDialog(
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        AchievementBadge(achievement: a, size: 96),
        const SizedBox(height: 12),
        Text(a.name(ar), style: AppText.h2, textAlign: TextAlign.center),
        Text(a.desc(ar), style: AppText.body, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('${context.t('gami.earnedOn')} ${stamp(context, e.at)}', style: AppText.caption),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.close')))],
    );
  }
}

/// Compact card for the student home: points, rank and the next challenge.
/// Invisible when the family has the module turned off.
class GamiHomeCard extends StatelessWidget {
  const GamiHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return GamiAsync<StudentOverview>(
      quiet: true,
      load: () => _repo.overview(me),
      builder: (context, o) {
        if (!o.config.enabled) return const SizedBox.shrink();
        final now = gamiNow();
        final next = o.activeChallenges.where((v) => v.canJoin || v.canSubmit).firstOrNull ?? o.activeChallenges.firstOrNull;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.go(AppRoutes.studentCompetition),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [context.palette.primary, AppColors.purple],
                      ),
                    ),
                    child: Row(children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white.withValues(alpha: 0.18),
                        ),
                        child: Icon(Icons.emoji_events_rounded, color: AppColors.onWineGradient, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(context.t('gami.title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3.copyWith(color: AppColors.onWineGradient))),
                      const SizedBox(width: 8),
                      Icon(Icons.auto_awesome_rounded, color: AppColors.goldLight, size: 18),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      PointsSummary(week: o.weekPoints, month: o.monthPoints, total: o.totalPoints, familyRank: o.familyRank, groupRank: o.groupRank, showRanks: false),
                      const SizedBox(height: 8),
                      Text(
                        context.t('gami.encouragement'),
                        style: AppText.caption.copyWith(color: AppColors.textMuted),
                      ),
                      if (next != null) ...[
                        const SizedBox(height: 8),
                        Row(children: [
                          const Icon(Icons.flag_outlined, size: 18),
                          const SizedBox(width: 6),
                          Expanded(child: Text(next.challenge.title(context.isArabic), maxLines: 1, overflow: TextOverflow.ellipsis)),
                          const SizedBox(width: 6),
                          Flexible(child: Text(endsIn(context, next.challenge.end, now), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: AppText.caption)),
                        ]),
                      ],
                    ]),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
