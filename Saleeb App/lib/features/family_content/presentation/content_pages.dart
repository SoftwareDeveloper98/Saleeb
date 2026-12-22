import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/family_content/presentation/publishing_page.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/home_config/presentation/home_sections_view.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_dialog.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

const _audienceRoles = ['student', 'servant', 'assistant_secretary', 'secretary'];

// ───────────────────────────── home preview

/// Preview of the family's Home page for any role, **without publishing**:
/// the draft (or the live layout), the family's own verse of the moment, and
/// what each section's schedule and audience allow.
class HomePreviewPage extends StatefulWidget {
  const HomePreviewPage({required this.familyId, super.key});

  final String familyId;

  @override
  State<HomePreviewPage> createState() => _HomePreviewPageState();
}

class _HomePreviewPageState extends State<HomePreviewPage> {
  String _role = 'student';
  bool _draft = true;

  Future<(HomeConfig, DailyVerse?)> _load() async {
    final me = context.me;
    final cfg = _draft ? (await sl<HomeConfigRepository>().draft(me, widget.familyId)).valueOrNull?.config : (await sl<HomeConfigRepository>().published(me, familyId: widget.familyId)).valueOrNull;
    final res = (await sl<DailyVerseRepository>().current(me, familyId: widget.familyId)).valueOrNull;
    return (cfg ?? HomeConfig.empty, res?.verse);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Text(context.t('content.s.home.preview'), style: AppText.h1),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<bool>(
              segments: [ButtonSegment(value: true, label: Text(context.t('content.previewDraft'))), ButtonSegment(value: false, label: Text(context.t('content.previewLive')))],
              selected: {_draft},
              onSelectionChanged: (s) => setState(() => _draft = s.first),
            ),
            DropdownButton<String>(
              value: _role,
              items: [for (final r in _audienceRoles) DropdownMenuItem(value: r, child: Text(context.t('role.$r')))],
              onChanged: (v) => setState(() => _role = v ?? _role),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: FutureBuilder<(HomeConfig, DailyVerse?)>(
              key: ValueKey('hp${widget.familyId}$_draft'),
              future: _load(),
              builder: (context, snap) {
                final d = snap.data;
                if (d == null) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                return Container(
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.lavender)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: HomeSectionsView(config: d.$1, data: homePreviewData(verse: d.$2), roleId: _role, onNavigate: (_) {}),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── introduction: audience

/// Who sees each introduction campaign of the family: roles, groups of the
/// family, or specific people. Empty = every member of the family. Changes
/// are saved to the draft (and checked: `target_audience`, own groups only).
class IntroAudiencePage extends StatefulWidget {
  const IntroAudiencePage({required this.familyId, super.key});

  final String familyId;

  @override
  State<IntroAudiencePage> createState() => _IntroAudiencePageState();
}

class _IntroAudiencePageState extends State<IntroAudiencePage> {
  final _repo = sl<InternalOnboardingRepository>();
  int _rev = 0;

  Future<void> _save(TourConfig cfg, TourCampaign c) async {
    final r = await _repo.saveDraft(context.me, widget.familyId, cfg.withCampaign(c));
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) await AppDialogs.failure(context, f);
    setState(() => _rev++);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final canTarget = sl<FamilyContentAccess>().can(me, introModule, 'target_audience', widget.familyId);
    return ContentAsync<(TourConfig, List<TourGroupOption>)>(
      key: ValueKey('aud${widget.familyId}$_rev'),
      load: () async {
        final d = await _repo.draft(me, widget.familyId);
        final g = await _repo.targetableGroups(me, widget.familyId);
        final cfg = d.valueOrNull?.config;
        return cfg == null ? Result<(TourConfig, List<TourGroupOption>)>.err(d.failureOrNull!) : Result.ok((cfg, g.valueOrNull ?? const <TourGroupOption>[]));
      },
      builder: (context, data, _) {
        final (cfg, groups) = data;
        return ListView(
          children: [
            Text(context.t('content.s.intro.audience'), style: AppText.h1),
            Text(context.t('content.audienceHint'), style: AppText.bodyMuted),
            const SizedBox(height: 10),
            if (cfg.campaigns.isEmpty) Panel(title: context.t('tour.campaigns'), child: Text(context.t('tour.empty'))),
            for (final c in cfg.campaigns)
              Panel(
                title: c.name(context.isArabic),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.targetsEveryone ? context.t('content.everyoneInFamily') : context.t('tour.audience'), style: AppText.caption),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final r in _audienceRoles)
                          if (canTarget)
                            FilterChip(label: Text(context.t('content.only.$r')), selected: c.roles.contains(r), onSelected: (on) => _save(cfg, c.copyWith(roles: on ? [...c.roles, r] : [...c.roles]..remove(r))))
                          else if (c.roles.contains(r))
                            Pill(context.t('content.only.$r')),
                      ],
                    ),
                    if (groups.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final g in groups)
                            if (canTarget)
                              FilterChip(label: Text(g.name), selected: c.groupIds.contains(g.id), onSelected: (on) => _save(cfg, c.copyWith(groupIds: on ? [...c.groupIds, g.id] : [...c.groupIds]..remove(g.id))))
                            else if (c.groupIds.contains(g.id))
                              Pill(g.name),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── introduction: preview

class IntroPreviewPage extends StatelessWidget {
  const IntroPreviewPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final repo = sl<InternalOnboardingRepository>();
    return ContentAsync<TourConfig>(
      key: ValueKey('ip$familyId'),
      load: () async {
        final d = await repo.draft(me, familyId);
        final c = d.valueOrNull?.config;
        return c == null ? Result<TourConfig>.err(d.failureOrNull!) : Result.ok(c);
      },
      builder: (context, cfg, _) => ListView(
        children: [
          Text(context.t('content.s.intro.preview'), style: AppText.h1),
          Text(context.t('content.previewDraftHint'), style: AppText.bodyMuted),
          const SizedBox(height: 10),
          if (cfg.campaigns.isEmpty) Panel(title: context.t('tour.campaigns'), child: Text(context.t('tour.empty'))),
          for (final c in cfg.campaigns)
            Card(
              child: ListTile(
                title: Text(c.name(context.isArabic)),
                subtitle: Text('${context.t('tour.slides')}: ${c.slides.length}${c.enabled ? '' : ' · ${context.t('content.disabled')}'}'),
                trailing: const Icon(Icons.play_circle_outline),
                onTap: () async {
                  final plan = (await repo.planFor(me, c.id, familyId: familyId, seasonId: sl<SeasonCubit>().state.season?.id)).valueOrNull;
                  if (plan == null || plan.slides.isEmpty || !context.mounted) return;
                  await showTourDialog(context, plan: plan);
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────────── permissions

/// What each role may do with *this family's* content by default, and how to
/// change it. Per-person grants and denies live in the permissions page.
class ContentPermissionsPage extends StatelessWidget {
  const ContentPermissionsPage({required this.familyId, super.key});

  final String familyId;

  static const _roles = [UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student];

  Widget _matrix(BuildContext context, String module, Iterable<String> actions) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: DataTable(
      columnSpacing: 18,
      columns: [DataColumn(label: Text(context.t('content.action'))), for (final r in _roles) DataColumn(label: Text(context.t(r.labelKey)))],
      rows: [
        for (final a in actions)
          DataRow(cells: [
            DataCell(Text(context.t('perm.a.$module.$a'))),
            for (final r in _roles) DataCell(Icon(ContentPolicy.defaultAllows(r, module, a) ? Icons.check_circle : Icons.remove_circle_outline, size: 18, color: ContentPolicy.defaultAllows(r, module, a) ? AppColors.success : Colors.grey)),
          ]),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final access = sl<FamilyContentAccess>();
    return ListView(
      children: [
        Text(context.t('content.area.permissions'), style: AppText.h1),
        Text(context.t('content.permsHint'), style: AppText.bodyMuted),
        const SizedBox(height: 10),
        Panel(title: context.t('content.yourAccess'), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final a in [...ContentPolicy.homeActions]) if (access.can(me, homeModule, a, familyId)) Pill(context.t('perm.a.$homeModule.$a'))])),
        Panel(title: context.t('dash.m.home'), child: _matrix(context, homeModule, ContentPolicy.homeActions)),
        Panel(title: context.t('dash.m.tours'), child: _matrix(context, introModule, ContentPolicy.introActions)),
        if (me.role == UserRole.admin) ...[
          const SizedBox(height: 6),
          Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () => context.go(DashRoutes.permissions), icon: const Icon(Icons.verified_user_outlined), label: Text(context.t('content.openPermissions')))),
        ],
        AuditPanel(familyId: familyId),
      ],
    );
  }
}

// ───────────────────────────── statistics

class ContentStatsPage extends StatelessWidget {
  const ContentStatsPage({required this.familyId, super.key});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final intro = sl<InternalOnboardingRepository>();
    return ContentAsync<(TourFamilyStats?, TourConfig?, Map<String, TourStats>, HomeStats?, List<DailyVerse>)>(
      key: ValueKey('st$familyId'),
      load: () async => Result.ok((
        (await intro.familyStats(me, familyId)).valueOrNull,
        (await intro.draft(me, familyId)).valueOrNull?.config,
        (await intro.stats(me, familyId)).valueOrNull ?? const <String, TourStats>{},
        (await sl<HomeConfigRepository>().stats(me, familyId)).valueOrNull,
        (await sl<DailyVerseRepository>().list(me, familyId)).valueOrNull ?? const <DailyVerse>[],
      )),
      builder: (context, d, _) {
        final (fi, cfg, st, hs, verses) = d;
        final now = DateTime.now().toUtc();
        int n(VerseState s) => verses.where((v) => v.stateAt(now) == s).length;
        return ListView(
          children: [
            Text(context.t('content.area.stats'), style: AppText.h1),
            const SizedBox(height: 10),
            AutoGrid(
              minWidth: 180,
              children: [
                if (hs != null) StatCard(icon: Icons.home_outlined, label: context.t('content.homeItems'), value: '${hs.activeSections}/${hs.totalSections}'),
                StatCard(icon: Icons.menu_book_outlined, label: context.t('verse.group.active'), value: '${n(VerseState.active)}'),
                StatCard(icon: Icons.schedule, label: context.t('verse.group.scheduled'), value: '${n(VerseState.scheduled)}'),
                StatCard(icon: Icons.edit_note, label: context.t('verse.group.draft'), value: '${n(VerseState.draft) + n(VerseState.rejected)}'),
                StatCard(icon: Icons.history, label: context.t('verse.group.expired'), value: '${n(VerseState.expired)}'),
                if (fi != null) StatCard(icon: Icons.tour_outlined, label: context.t('content.introPages'), value: '${fi.activePages}'),
              ],
            ),
            if (cfg != null && cfg.campaigns.isNotEmpty)
              Panel(
                title: context.t('tour.stats'),
                child: Column(
                  children: [
                    for (final c in cfg.campaigns)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(c.name(context.isArabic)),
                        subtitle: Text('${context.t('tour.shown')} ${st[c.id]?.shown ?? 0} · ${context.t('tour.completed')} ${st[c.id]?.completed ?? 0} · ${context.t('tour.skipped')} ${st[c.id]?.skipped ?? 0}'),
                      ),
                  ],
                ),
              ),
            AuditPanel(familyId: familyId),
          ],
        );
      },
    );
  }
}
