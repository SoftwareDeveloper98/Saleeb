import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_home_page.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_tours_page.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/presentation/content_hub_page.dart';
import 'package:saleeb_app/features/family_content/presentation/content_pages.dart';
import 'package:saleeb_app/features/family_content/presentation/content_widgets.dart';
import 'package:saleeb_app/features/family_content/presentation/publishing_page.dart';
import 'package:saleeb_app/features/family_content/presentation/verse_management_page.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';

/// area → sections. The order is the order of the tabs.
const contentAreas = <String, List<String>>{
  'home': ['layout', 'verse', 'announcements', 'featured', 'preview', 'publishing'],
  'intro': ['pages', 'audience', 'preview', 'publishing'],
  'permissions': ['roles'],
  'stats': ['overview'],
};

/// Admin Dashboard → Content Management → `<family>` → `<area>` → `<section>`.
///
/// The family comes from the route but is **re-validated against the
/// families the signed-in user may manage**; a manipulated URL shows
/// "unauthorized". Switching family keeps the area and the section.
class ContentWorkspacePage extends StatelessWidget {
  const ContentWorkspacePage({required this.familyId, this.area, this.section, super.key});

  final String familyId;
  final String? area;
  final String? section;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final access = sl<FamilyContentAccess>();
    final canHome = access.can(me, homeModule, 'view', familyId);
    final canIntro = access.can(me, introModule, 'view', familyId);
    if (!canHome && !canIntro) return Center(child: Text(context.t('state.unauthorizedMsg'), style: AppText.h3));
    final areas = [
      if (canHome) 'home',
      if (canIntro) 'intro',
      'permissions',
      if (access.can(me, homeModule, 'view_analytics', familyId) || access.can(me, introModule, 'view_analytics', familyId)) 'stats',
    ];
    final a = areas.contains(area) ? area! : areas.first;
    final sections = contentAreas[a]!;
    final s = sections.contains(section) ? section! : sections.first;
    return ContentAsync<FamilyDetail>(
      key: ValueKey('cw$familyId'),
      load: () => sl<FamilyRepository>().detail(me, familyId),
      builder: (context, d, _) => _Frame(family: d.family, areas: areas, area: a, section: s),
    );
  }
}

class _Frame extends StatefulWidget {
  const _Frame({required this.family, required this.areas, required this.area, required this.section});

  final Family family;
  final List<String> areas;
  final String area;
  final String section;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sl<FamilyContext>().select(context.me, widget.family.id);
    });
  }

  void _go(String fam, String area, String section) => context.go(ContentRoutes.section(fam, area, section));

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final f = widget.family;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _crumbs(context),
        const SizedBox(height: 8),
        Row(
          children: [
            FamilyLogo(f.logo, size: 40),
            const SizedBox(width: 10),
            Expanded(child: Text(f.name, style: AppText.h1, overflow: TextOverflow.ellipsis)),
            if (me.role == UserRole.admin) _switcher(context),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final a in widget.areas)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(label: Text(context.t('content.area.$a')), selected: a == widget.area, onSelected: (_) => _go(f.id, a, contentAreas[a]!.first)),
                ),
            ],
          ),
        ),
        if (contentAreas[widget.area]!.length > 1)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final s in contentAreas[widget.area]!)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: FilterChip(label: Text(context.t('content.s.${widget.area}.$s')), selected: s == widget.section, onSelected: (_) => _go(f.id, widget.area, s)),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        // Keyed by family + section so no state of one family survives a switch.
        Expanded(child: _body(context, f.id)),
      ],
    );
  }

  Widget _body(BuildContext context, String fam) {
    final k = ValueKey('$fam/${widget.area}/${widget.section}');
    switch ('${widget.area}/${widget.section}') {
      case 'home/layout':
        return DashHomePage(key: k, familyId: fam);
      case 'home/verse':
        return VerseManagementPage(key: k, familyId: fam);
      case 'home/announcements':
        return DashHomePage(key: k, familyId: fam, types: const {HomeSectionType.announcements, HomeSectionType.banner, HomeSectionType.custom});
      case 'home/featured':
        return DashHomePage(key: k, familyId: fam, types: const {HomeSectionType.featured, HomeSectionType.promoCards, HomeSectionType.shortcuts});
      case 'home/preview':
        return HomePreviewPage(key: k, familyId: fam);
      case 'home/publishing':
        return PublishingPage(key: k, familyId: fam, kind: PublishingKind.home);
      case 'intro/pages':
        return DashToursPage(key: k, familyId: fam);
      case 'intro/audience':
        return IntroAudiencePage(key: k, familyId: fam);
      case 'intro/preview':
        return IntroPreviewPage(key: k, familyId: fam);
      case 'intro/publishing':
        return PublishingPage(key: k, familyId: fam, kind: PublishingKind.intro);
      case 'permissions/roles':
        return ContentPermissionsPage(key: k, familyId: fam);
      default:
        return ContentStatsPage(key: k, familyId: fam);
    }
  }

  Widget _crumbs(BuildContext context) {
    final me = context.me;
    final f = widget.family;
    Widget link(String label, VoidCallback? on) => InkWell(onTap: on, child: Text(label, style: AppText.caption.copyWith(color: on == null ? null : AppColors.wine, fontWeight: FontWeight.w700)));
    const sep = DirectionalIcon(Icons.chevron_right, size: 14);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        link(context.t(me.role == UserRole.admin ? 'fam.crumbRoot' : 'dash.m.overview'), () => context.go(DashRoutes.home)),
        sep,
        link(context.t('content.title'), () {
          sl<FamilyContext>().select(me, null);
          context.go(ContentRoutes.hub);
        }),
        sep,
        link(f.name, () => _go(f.id, widget.areas.first, contentAreas[widget.areas.first]!.first)),
        sep,
        link(context.t('content.area.${widget.area}'), contentAreas[widget.area]!.length > 1 ? () => _go(f.id, widget.area, contentAreas[widget.area]!.first) : null),
        if (contentAreas[widget.area]!.length > 1) ...[sep, link(context.t('content.s.${widget.area}.${widget.section}'), null)],
      ],
    );
  }

  Widget _switcher(BuildContext context) => FutureBuilder(
    future: sl<FamilyRepository>().families(context.me),
    builder: (context, snap) {
      final list = snap.data?.valueOrNull ?? const <Family>[];
      if (list.length < 2) return const SizedBox.shrink();
      return PopupMenuButton<String>(
        tooltip: context.t('fam.switch'),
        onSelected: (id) {
          if (id == '*') {
            sl<FamilyContext>().select(context.me, null);
            context.go(ContentRoutes.hub);
          } else {
            // Same area, same section, other family.
            _go(id, widget.area, widget.section);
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
