import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/org/domain/org_repository.dart';
import 'package:saleeb_app/features/org/presentation/org_widgets.dart';

/// "My groups": what an assistant secretary, servant or student is part of.
///  * student → own path Family › Stage › Group › Servant
///  * assistant → the groups they assist (servants and students inside)
///  * servant → their groups, but only their own assigned students
/// Everything comes from the scoped repository, so nothing else can appear.
class MyGroupsPage extends StatefulWidget {
  const MyGroupsPage({super.key});

  @override
  State<MyGroupsPage> createState() => _MyGroupsPageState();
}

class _MyGroupsPageState extends State<MyGroupsPage> {
  final OrgRepository _repo = sl<OrgRepository>();
  OrgMine? _mine;
  OrgPlacement? _place;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repo.changes.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _repo.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final me = context.me;
    if (me.role.isStudent) {
      final r = await _repo.placement(me);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _place = r.valueOrNull;
      });
    } else {
      final r = await _repo.mine(me);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _mine = r.valueOrNull;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SaleebPage(
    title: context.t('org.myGroups'),
    onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.staffTools),
    child: _loading
        ? const SkeletonScreen()
        : context.me.role.isStudent
        ? _student(context)
        : _staff(context),
  );

  Widget _student(BuildContext context) {
    final p = _place;
    if (p == null) return Center(child: Text(context.t('org.notPlaced'), style: AppText.bodyMuted));
    Widget row(IconData i, String k, String v) => ListTile(leading: Icon(i, color: AppColors.wine), title: Text(v, style: AppText.h3), subtitle: Text(context.t(k), style: AppText.caption));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              row(Icons.family_restroom, 'org.family', p.displayFamily),
              row(Icons.layers_outlined, 'org.stage', p.displayStage),
              row(Icons.groups_2_outlined, 'org.group', p.displayGroup),
              if (p.servant != null) row(Icons.volunteer_activism_outlined, 'org.primaryServant', p.servant!),
              if (p.assistants.isNotEmpty) row(Icons.support_agent, 'org.assistants', p.assistants.join(context.t('common.listSeparator'))),
              if (p.secretary != null) row(Icons.badge_outlined, 'org.secretary', p.secretary!),
            ],
          ),
        ),
      ],
    );
  }

  Widget _staff(BuildContext context) {
    final m = _mine;
    if (m == null || m.groups.isEmpty) return Center(child: Text(context.t('org.noMyGroups'), style: AppText.bodyMuted));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OrgStat(Icons.school_outlined, '${m.students.length}', context.t('org.students')),
        const SizedBox(height: 12),
        for (final g in m.groups)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ExpansionTile(
              initiallyExpanded: m.groups.length <= 2,
              leading: const Icon(Icons.groups_2_outlined),
              title: Text(g.group.displayName, style: AppText.h3),
              subtitle: Text('${g.servants.length} ${context.t('org.servants')} · ${g.studentCount} ${context.t('org.students')}', style: AppText.caption),
              children: [
                for (final v in g.servants) ...[
                  ListTile(dense: true, leading: const Icon(Icons.volunteer_activism_outlined, size: 20), title: Text(v.person.name, style: AppText.body)),
                  for (final s in v.students) ListTile(dense: true, contentPadding: const EdgeInsetsDirectional.only(start: 40, end: 16), title: Text(s.name), trailing: Text('${s.points}', style: AppText.caption)),
                ],
                for (final s in g.unassigned) ListTile(dense: true, contentPadding: const EdgeInsetsDirectional.only(start: 40, end: 16), title: Text(s.name), subtitle: Text(context.t('org.studentsNoServant'), style: AppText.caption)),
              ],
            ),
          ),
      ],
    );
  }
}
