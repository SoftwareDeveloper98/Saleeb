import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';

abstract final class ContentRoutes {
  static const hub = '/dash/content';
  static String family(String id) => '/dash/content/$id';
  static String area(String id, String area) => '/dash/content/$id/$area';
  static String section(String id, String area, String section) => '/dash/content/$id/$area/$section';
}

/// What one family card shows, gathered through the repositories (which
/// re-check that the signed-in user may see this family).
class FamilyContentSummary {
  const FamilyContentSummary({required this.family, this.home, this.intro, this.verseNow, this.verseLive = 0, this.canHome = false, this.canIntro = false});

  final Family family;
  final HomeStats? home;
  final TourFamilyStats? intro;
  final DailyVerse? verseNow;
  final int verseLive;
  final bool canHome;
  final bool canIntro;
}

Future<Result<List<FamilyContentSummary>>> loadSummaries(AppUser me) async {
  final fams = await sl<FamilyRepository>().families(me);
  final list = fams.valueOrNull;
  if (list == null) return Result.err(fams.failureOrNull!);
  final access = sl<FamilyContentAccess>();
  final out = <FamilyContentSummary>[];
  for (final f in list) {
    final canHome = access.can(me, homeModule, 'view', f.id);
    final canIntro = access.can(me, introModule, 'view', f.id);
    if (!canHome && !canIntro) continue;
    final home = canHome ? (await sl<HomeConfigRepository>().stats(me, f.id)).valueOrNull : null;
    final intro = canIntro ? (await sl<InternalOnboardingRepository>().familyStats(me, f.id)).valueOrNull : null;
    final verses = canHome ? (await sl<DailyVerseRepository>().list(me, f.id)).valueOrNull : null;
    final now = DateTime.now().toUtc();
    final res = canHome ? (await sl<DailyVerseRepository>().current(me, familyId: f.id)).valueOrNull : null;
    out.add(
      FamilyContentSummary(
        family: f,
        home: home,
        intro: intro,
        verseNow: res?.source == VerseSource.active ? res?.verse : null,
        verseLive: verses == null ? 0 : [for (final v in verses) if (v.stateAt(now) == VerseState.active || v.stateAt(now) == VerseState.scheduled) v].length,
        canHome: canHome,
        canIntro: canIntro,
      ),
    );
  }
  return Result.ok(out);
}

/// Admin Dashboard → Content Management → Select Family.
class ContentHubPage extends StatefulWidget {
  const ContentHubPage({super.key});

  @override
  State<ContentHubPage> createState() => _ContentHubPageState();
}

class _ContentHubPageState extends State<ContentHubPage> {
  bool _overview = false;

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
    return ContentAsync<List<FamilyContentSummary>>(
      load: () => loadSummaries(me),
      builder: (context, list, _) {
        // A family manager has exactly one family: go straight to it.
        if (me.role != UserRole.admin && list.length == 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(ContentRoutes.family(list.first.family.id));
          });
        }
        return ListView(
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                InkWell(onTap: () => context.go(DashRoutes.home), child: Text(context.t('fam.crumbRoot'), style: AppText.caption.copyWith(fontWeight: FontWeight.w700))),
                const DirectionalIcon(Icons.chevron_right, size: 14),
                Text(context.t('content.title'), style: AppText.caption),
              ],
            ),
            const SizedBox(height: 6),
            Text(context.t('content.title'), style: AppText.h1),
            Text(context.t('content.selectFamily'), style: AppText.bodyMuted),
            const SizedBox(height: 12),
            if (me.role == UserRole.admin)
              SegmentedButton<bool>(
                segments: [ButtonSegment(value: false, label: Text(context.t('content.cards')), icon: const Icon(Icons.grid_view_rounded)), ButtonSegment(value: true, label: Text(context.t('fam.all')), icon: const Icon(Icons.table_rows_outlined))],
                selected: {_overview},
                onSelectionChanged: (s) => setState(() => _overview = s.first),
              ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Panel(title: context.t('content.title'), child: Text(context.t('content.noFamilies'), style: AppText.bodyMuted))
            else if (_overview)
              _Overview(list: list)
            else
              AutoGrid(minWidth: 320, children: [for (final s in list) _FamilyCard(s: s)]),
          ],
        );
      },
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.s});

  final FamilyContentSummary s;

  @override
  Widget build(BuildContext context) {
    final f = s.family;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(ContentRoutes.family(f.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [FamilyLogo(f.logo), const SizedBox(width: 10), Expanded(child: Text(f.name, style: AppText.h2, overflow: TextOverflow.ellipsis))]),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (s.home != null) Pill('${context.t('content.homeItems')}: ${s.home!.activeSections}'),
                  if (s.intro != null) Pill('${context.t('content.introPages')}: ${s.intro!.activePages}'),
                  if (s.canHome) Pill('${context.t('content.verses')}: ${s.verseLive}'),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (s.home != null) ...[StatusPill(s.home!.status)],
                  if (s.intro != null) StatusPill(s.intro!.status),
                ],
              ),
              if (s.verseNow != null) ...[const SizedBox(height: 8), Text(s.verseNow!.reference(context.isArabic), style: AppText.caption)],
            ],
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.list});

  final List<FamilyContentSummary> list;

  @override
  Widget build(BuildContext context) => Panel(
    title: context.t('fam.all'),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          DataColumn(label: Text(context.t('fam.s.overview'))),
          DataColumn(label: Text(context.t('content.homeItems'))),
          DataColumn(label: Text(context.t('content.homeStatus'))),
          DataColumn(label: Text(context.t('content.verses'))),
          DataColumn(label: Text(context.t('content.introPages'))),
          DataColumn(label: Text(context.t('content.introStatus'))),
        ],
        rows: [
          for (final s in list)
            DataRow(
              onSelectChanged: (_) => context.go(ContentRoutes.family(s.family.id)),
              cells: [
                DataCell(Text(s.family.name)),
                DataCell(Text('${s.home?.activeSections ?? '—'}')),
                DataCell(s.home == null ? const Text('—') : StatusPill(s.home!.status)),
                DataCell(Text('${s.verseLive}')),
                DataCell(Text('${s.intro?.activePages ?? '—'}')),
                DataCell(s.intro == null ? const Text('—') : StatusPill(s.intro!.status)),
              ],
            ),
        ],
      ),
    ),
  );
}
