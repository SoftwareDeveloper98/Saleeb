import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/gamification/domain/gami_access.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/gamification/domain/gami_routes.dart';
import 'package:saleeb_app/features/gamification/presentation/admin/gami_sections.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_async.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_ui.dart';

GamiRepository get _repo => sl<GamiRepository>();
GamiAccess get _acc => sl<GamiAccess>();

/// What one family card shows. Every figure goes through a repository that
/// re-checks the signed-in user for THAT family; a missing right leaves the
/// field `null` instead of failing the card.
class FamilyGamiSummary {
  const FamilyGamiSummary({required this.family, this.config, this.stats});

  final Family family;
  final FamilyGamiConfig? config;
  final GamiStats? stats;
}

/// Families the person may open in this module. The families repository only
/// lists families for people who manage family members (admin/secretary), so
/// an assistant or servant falls back to the families their access reaches.
Future<Result<List<Family>>> gamiFamilies(AppUser me) async {
  return sl<FamilyRepository>().families(me);
}

Future<Result<List<FamilyGamiSummary>>> loadGamiSummaries(AppUser me) async {
  final fams = await gamiFamilies(me);
  final list = fams.valueOrNull;
  if (list == null) return Result.err(fams.failureOrNull!);
  final out = <FamilyGamiSummary>[];
  for (final f in list) {
    if (!_acc.can(me, GamiPerm.view, f.id)) continue;
    out.add(FamilyGamiSummary(family: f, config: (await _repo.config(me, f.id)).valueOrNull, stats: (await _repo.stats(me, f.id)).valueOrNull));
  }
  return Result.ok(out);
}

/// The dashboard shell already provides a Scaffold; the mobile staff route
/// does not, and InkWell/cards need a Material ancestor. Add one only then.
Widget _framed(BuildContext context, Widget child) {
  if (context.findAncestorWidgetOfExactType<Scaffold>() != null) return child;
  return Scaffold(
    appBar: AppBar(title: Text(context.t('gami.m.title'))),
    body: SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: child)),
  );
}

// ═════════════════════════════════════════════════ hub: all families

/// Dashboard → Competitions & Achievements → pick a family.
class GamiAdminHubPage extends StatefulWidget {
  const GamiAdminHubPage({super.key});

  @override
  State<GamiAdminHubPage> createState() => _GamiAdminHubPageState();
}

class _GamiAdminHubPageState extends State<GamiAdminHubPage> {
  Period _period = Period.month;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sl<FamilyContext>().select(context.me, null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final admin = me.role == UserRole.admin;
    return _framed(context, ContentAsync<List<FamilyGamiSummary>>(
      load: () => loadGamiSummaries(me),
      builder: (context, list, _) {
        // A family manager has exactly one family: go straight to it.
        if (!admin && list.length == 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(GamiRoutes.family(list.first.family.id));
          });
        }
        int sum(int Function(GamiStats) f) => list.fold(0, (a, s) => a + (s.stats == null ? 0 : f(s.stats!)));
        return ListView(children: [
          Text(context.t('gami.m.title'), style: AppText.h1),
          Text(context.t('gami.m.selectFamily'), style: AppText.bodyMuted),
          const SizedBox(height: 12),
          if (admin) ...[
            AutoGrid(minWidth: 170, children: [
              StatCard(icon: Icons.emoji_events_outlined, label: context.t('gami.s.activeCompetitions'), value: context.l10n.number(sum((s) => s.activeCompetitions))),
              StatCard(icon: Icons.flag_outlined, label: context.t('gami.s.activeChallenges'), value: context.l10n.number(sum((s) => s.activeChallenges))),
              StatCard(icon: Icons.pending_actions_outlined, label: context.t('gami.s.pending'), value: context.l10n.number(sum((s) => s.pendingReviews))),
              StatCard(icon: Icons.stars_outlined, label: context.t('gami.s.pointsAwarded'), value: context.l10n.number(sum((s) => s.pointsAwarded))),
            ]),
            const SizedBox(height: 12),
          ],
          if (list.isEmpty) Panel(title: context.t('gami.m.title'), child: Text(context.t('content.noFamilies'), style: AppText.bodyMuted)) else AutoGrid(minWidth: 320, children: [for (final s in list) _FamilyCard(s: s)]),
          if (admin || _acc.can(me, GamiPerm.lbGlobal, me.familyId ?? '')) ...[
            const SizedBox(height: 16),
            Panel(
              title: context.t('gami.m.global'),
              action: PeriodChips(value: _period, onChanged: (p) => setState(() => _period = p)),
              child: GamiAsync<LeaderboardData>(key: ValueKey(_period), load: () => _repo.globalBoard(me, period: _period), builder: (context, b) => BoardView(rows: b.rows.take(10).toList(), showGroup: false)),
            ),
          ],
        ]);
      },
    ));
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.s});

  final FamilyGamiSummary s;

  @override
  Widget build(BuildContext context) {
    final f = s.family;
    final cfg = s.config;
    final st = s.stats;
    final n = context.l10n.number;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(GamiRoutes.family(f.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [FamilyLogo(f.logo), const SizedBox(width: 10), Expanded(child: Text(f.name, style: AppText.h2, overflow: TextOverflow.ellipsis)), if (cfg != null) Pill(context.t(cfg.enabled ? 'gami.m.on' : 'gami.m.off'), color: cfg.enabled ? AppColors.success : AppColors.textMuted)]),
            const SizedBox(height: 10),
            if (st != null)
              Wrap(spacing: 8, runSpacing: 6, children: [
                Pill('${context.t('gami.s.activeCompetitions')}: ${n(st.activeCompetitions)}'),
                Pill('${context.t('gami.s.activeChallenges')}: ${n(st.activeChallenges)}'),
                if (st.pendingReviews > 0) Pill('${context.t('gami.s.pending')}: ${n(st.pendingReviews)}', color: AppColors.warning),
                Pill('${context.t('gami.s.participation')}: ${n((st.participationRate * 100).round())}%', color: AppColors.info),
              ]),
          ]),
        ),
      ),
    );
  }
}


// ═════════════════════════════════════════════════ workspace: one family

/// Dashboard → Competitions → `<family>` → `<section>`. The family comes from the
/// route and is re-validated against what the signed-in user may manage; a
/// manipulated URL shows "unauthorized". Switching family keeps the section
/// and rebuilds every body from scratch.
class GamiWorkspacePage extends StatelessWidget {
  const GamiWorkspacePage({required this.familyId, this.section, super.key});

  final String familyId;
  final String? section;

  static const _need = <String, List<String>>{
    'overview': [GamiPerm.view],
    'competitions': [GamiPerm.compView],
    'challenges': [GamiPerm.chView],
    'submissions': [GamiPerm.chReview],
    'leaderboards': [GamiPerm.lbGroup, GamiPerm.lbFamily],
    'achievements': [GamiPerm.achView],
    'points': [GamiPerm.ptsView],
    'history': [GamiPerm.compView],
    'analytics': [GamiPerm.analytics],
    'settings': [GamiPerm.settings, GamiPerm.view],
  };

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    if (!_acc.can(me, GamiPerm.view, familyId)) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final sections = [for (final s in GamiRoutes.sections) if (_acc.canAny(me, _need[s]!, familyId)) s];
    if (sections.isEmpty) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final s = sections.contains(section) ? section! : sections.first;
    return _framed(
      context,
      ContentAsync<FamilyDetail>(
        key: ValueKey('gami$familyId'),
        load: () async {
          final d = await sl<FamilyRepository>().detail(me, familyId);
          if (d.valueOrNull != null) return d;
          // Assistants and servants may not list family members; they still open the module for their own family.
          final f = (await gamiFamilies(me)).valueOrNull?.where((x) => x.id == familyId).firstOrNull;
          return f == null ? d : Result.ok(FamilyDetail(family: f, members: const []));
        },
        builder: (context, d, _) => _Frame(family: d.family, sections: sections, section: s),
      ),
    );
  }
}

class _Frame extends StatefulWidget {
  const _Frame({required this.family, required this.sections, required this.section});

  final Family family;
  final List<String> sections;
  final String section;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> {
  late String _section = widget.section;
  late final Future<Result<List<Family>>> _families = gamiFamilies(context.me);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sl<FamilyContext>().select(context.me, widget.family.id);
    });
  }

  @override
  void didUpdateWidget(_Frame old) {
    super.didUpdateWidget(old);
    if (old.section != widget.section) _section = widget.section;
  }

  // Same family: only the body changes (no route rebuild, no reload of the frame).
  void _go(String fam, String section) {
    if (fam == widget.family.id) {
      if (section != _section) setState(() => _section = section);
    } else {
      context.go(GamiRoutes.section(fam, section));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final f = widget.family;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _crumbs(context),
      const SizedBox(height: 8),
      // The selected family is ALWAYS visible here, next to the switcher.
      Row(children: [
        FamilyLogo(f.logo, size: 40),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.name, style: AppText.h1, overflow: TextOverflow.ellipsis), Text('${context.t('gami.m.managing')}: ${f.name}', style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w700))])),
        if (me.role == UserRole.admin) _switcher(context),
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final s in widget.sections) Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: ChoiceChip(label: Text(context.t('gami.s.$s')), selected: s == _section, onSelected: (_) => _go(f.id, s))),
        ]),
      ),
      const SizedBox(height: 8),
      // Keyed by family + section: no state of one family survives a switch.
      Expanded(child: _body(f.id)),
    ]);
  }

  Widget _body(String fam) {
    final k = ValueKey('$fam/$_section');
    switch (_section) {
      case 'competitions':
        return GamiCompetitionsSection(key: k, familyId: fam);
      case 'challenges':
        return GamiChallengesSection(key: k, familyId: fam);
      case 'submissions':
        return GamiSubmissionsSection(key: k, familyId: fam);
      case 'leaderboards':
        return GamiBoardsSection(key: k, familyId: fam);
      case 'achievements':
        return GamiAchievementsSection(key: k, familyId: fam);
      case 'points':
        return GamiPointsSection(key: k, familyId: fam);
      case 'history':
        return GamiHistorySection(key: k, familyId: fam);
      case 'analytics':
        return GamiAnalyticsSection(key: k, familyId: fam);
      case 'settings':
        return GamiSettingsSection(key: k, familyId: fam);
      default:
        return GamiOverviewSection(key: k, familyId: fam, onGo: (s) => _go(fam, s));
    }
  }

  Widget _crumbs(BuildContext context) {
    final me = context.me;
    final f = widget.family;
    Widget link(String label, VoidCallback? on) => InkWell(onTap: on, child: Text(label, style: AppText.caption.copyWith(color: on == null ? null : AppColors.wine, fontWeight: FontWeight.w700)));
    const sep = DirectionalIcon(Icons.chevron_right, size: 14);
    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
      link(context.t(me.role == UserRole.admin ? 'fam.crumbRoot' : 'dash.m.overview'), () => context.go(DashRoutes.home)),
      sep,
      link(context.t('gami.m.title'), () {
        sl<FamilyContext>().select(me, null);
        context.go(GamiRoutes.hub);
      }),
      sep,
      link(f.name, () => _go(f.id, widget.sections.first)),
      sep,
      link(context.t('gami.s.$_section'), null),
    ]);
  }

  Widget _switcher(BuildContext context) => FutureBuilder(
    future: _families,
    builder: (context, snap) {
      final list = snap.data?.valueOrNull ?? const <Family>[];
      if (list.length < 2) return const SizedBox.shrink();
      return PopupMenuButton<String>(
        tooltip: context.t('fam.switch'),
        onSelected: (id) {
          if (id == '*') {
            sl<FamilyContext>().select(context.me, null);
            context.go(GamiRoutes.hub);
          } else {
            // Same section, other family; that family's own environment loads.
            _go(id, _section);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: '*', child: Row(children: [const Icon(Icons.apps_rounded, size: 18), const SizedBox(width: 8), Flexible(child: Text(context.t('fam.all')))])),
          const PopupMenuDivider(),
          for (final x in list) PopupMenuItem(value: x.id, child: Row(children: [if (x.id == widget.family.id) const Icon(Icons.check, size: 18) else const SizedBox(width: 18), const SizedBox(width: 8), Flexible(child: Text(x.name, maxLines: 1, overflow: TextOverflow.ellipsis))])),
        ],
        child: Chip(avatar: const Icon(Icons.swap_horiz, size: 18), label: Text(context.t('fam.switch'))),
      );
    },
  );
}
