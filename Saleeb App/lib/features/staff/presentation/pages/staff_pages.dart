import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/management_navigation.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/staff/domain/staff_domain.dart';
import 'package:saleeb_app/features/staff/presentation/staff_cubits.dart';

StaffRepository get _repo => sl<StaffRepository>();

void _back(BuildContext context, String fallback) => context.canPop() ? context.pop() : context.go(fallback);

/// Hub of every management tool the signed-in user may open, on the phone.
///
/// The management entries come from [ManagementNavigationBuilder] (the user's
/// *effective* permissions), the same source as the web sidebar, and the page
/// rebuilds when the admin changes grants. Every route is also guarded in the
/// router and every operation again in the repositories.
class StaffToolsPage extends StatelessWidget {
  const StaffToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authz = sl<AuthorizationService>();
    return ListenableBuilder(
      listenable: authz,
      builder: (context, _) {
        final me = context.me;
        final fixed = <(IconData, String, String)>[
          if (Rbac.has(me, Permission.accessDashboard)) (Icons.space_dashboard_outlined, 'dash.m.overview', '/dash'),
          if (Rbac.has(me, Permission.viewStudents)) (Icons.groups_outlined, 'staff.students', AppRoutes.staffStudents),
          if (Rbac.has(me, Permission.manageClasses)) (Icons.class_outlined, 'staff.classes', AppRoutes.staffClasses),
          if (!me.role.isStudent && (me.classIds.isNotEmpty || me.role == UserRole.assistantSecretary || me.role == UserRole.servant)) (Icons.groups_2_outlined, 'org.myGroups', AppRoutes.staffMyGroups),
          if (Rbac.has(me, Permission.manageRoles)) (Icons.verified_user_outlined, 'dash.m.permissions', '/dash/permissions'),
        ];
        final tools = sl<ManagementNavigationBuilder>().build(me);
        final items = <(IconData, String, String)>[
          ...fixed,
          for (final t in tools) (t.icon, t.labelKey, t.module.mobileRoute),
        ];
        return SaleebPage(
          title: context.t('staff.tools'),
          onBack: context.backOrHome,
          child: items.isEmpty
              ? failureView(context, const UnauthorizedFailure(), () {})
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final (i, e) in items.indexed)
                      FadeSlideIn(
                        index: i,
                        child: SaleebCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          onTap: () => context.pushGuarded(e.$3),
                          child: Row(
                            children: [
                              Icon(e.$1, color: AppColors.wine),
                              const SizedBox(width: 12),
                              Expanded(child: Text(context.t(e.$2), style: AppText.h3)),
                              const DirectionalIcon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class StaffStudentsPage extends StatefulWidget {
  const StaffStudentsPage({super.key});

  @override
  State<StaffStudentsPage> createState() => _StaffStudentsPageState();
}

class _StaffStudentsPageState extends State<StaffStudentsPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => StudentsCubit(_repo, context.me.id)..load(),
    child: SaleebPage(
      title: context.t('staff.students'),
      onBack: () => _back(context, AppRoutes.staffTools),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(
                hintText: context.t('staff.searchStudents'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: AsyncView<StudentsCubit, List<StudentRow>>(
              isEmpty: (d) => d.isEmpty,
              emptyTitle: context.t('staff.noStudents'),
              builder: (context, list, _) {
                final shown = [for (final s in list) if (_q.isEmpty || s.name.contains(_q)) s];
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: shown.length,
                  itemBuilder: (_, i) => FadeSlideIn(index: i, child: _StudentTile(shown[i])),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _StudentTile extends StatelessWidget {
  const _StudentTile(this.s);

  final StudentRow s;

  @override
  Widget build(BuildContext context) => SaleebCard(
    margin: const EdgeInsets.only(bottom: 8),
    onTap: () => context.push(AppRoutes.staffStudent(s.id)),
    child: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.lavender,
          child: s.avatar == null ? const Icon(Icons.person) : ClipOval(child: AppImage(s.avatar!, width: 44, height: 44)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(s.name, style: AppText.h3), Text('${s.displayGradeName} · ${s.displayClassName}', style: AppText.caption)],
          ),
        ),
        Text(context.l10n.number(s.balance), style: AppText.h3.copyWith(color: AppColors.wine)),
      ],
    ),
  );
}

class StaffStudentPage extends StatelessWidget {
  const StaffStudentPage({required this.id, super.key});

  final String id;

  Future<void> _award(BuildContext context) async {
    final cubit = context.read<StudentDetailCubit>();
    final amount = TextEditingController(text: '10');
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('staff.award')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(labelText: ctx.t('staff.amount')),
            ),
            TextField(controller: reason, decoration: InputDecoration(labelText: ctx.t('staff.reason'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.confirm'))),
        ],
      ),
    );
    if (ok != true) return;
    final f = await cubit.award(int.tryParse(amount.text) ?? 0, reason.text);
    if (f != null && context.mounted) showFailure(context, f);
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => StudentDetailCubit(_repo, context.me.id, id)..load(),
    child: SaleebPage(
      title: context.t('staff.student'),
      onBack: () => _back(context, AppRoutes.staffStudents),
      child: AsyncView<StudentDetailCubit, StudentDetail>(
        builder: (context, d, busy) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SaleebCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.row.name, style: AppText.h2),
                  Text('${d.row.displayGradeName} · ${d.row.displayClassName}', style: AppText.bodyMuted),
                  const Divider(height: 20),
                  Text('${context.t('staff.family')}: ${d.displayFamilyName}', style: AppText.body),
                  Text('${context.t('staff.guardian')}: ${d.guardianName}', style: AppText.body),
                  if (d.birthDate.isNotEmpty)
                    Text('${context.t('staff.birth')}: ${context.l10n.date(DateTime.parse(d.birthDate))}', style: AppText.body),
                  if (d.talents.isNotEmpty) Text('${context.t('staff.talents')}: ${d.talents.join(context.t('common.listSeparator'))}', style: AppText.body),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SaleebCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Stat(context.t('staff.present'), d.present),
                  _Stat(context.t('staff.absent'), d.absent),
                  _Stat(context.t('common.stafro'), d.row.balance),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (d.canAwardPoints)
              PrimaryButton(
                gold: true,
                loading: busy,
                icon: Icons.add_circle_outline,
                label: context.t('staff.award'),
                onPressed: () => _award(context),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    children: [Text(context.l10n.number(value), style: AppText.h1.copyWith(color: AppColors.wine)), Text(label, style: AppText.caption)],
  );
}

class StaffGroupsPage extends StatelessWidget {
  const StaffGroupsPage.families({super.key}) : families = true;

  const StaffGroupsPage.classes({super.key}) : families = false;

  final bool families;

  @override
  Widget build(BuildContext context) {
    final me = context.me.id;
    return BlocProvider(
      create: (_) => GroupsCubit(() => families ? _repo.families(me) : _repo.classes(me))..load(),
      child: SaleebPage(
        title: context.t(families ? 'staff.families' : 'staff.classes'),
        onBack: () => _back(context, AppRoutes.staffTools),
        child: AsyncView<GroupsCubit, List<GroupRow>>(
          isEmpty: (d) => d.isEmpty,
          builder: (context, list, _) => ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final g = list[i];
              return FadeSlideIn(
                index: i,
                child: SaleebCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  onTap: () => context.push(families ? AppRoutes.staffFamily(g.id) : AppRoutes.staffClass(g.id)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [Text(g.displayTitle, style: AppText.h3), if (g.displaySubtitle.isNotEmpty) Text(g.displaySubtitle, style: AppText.caption)],
                        ),
                      ),
                      Text(context.t('staff.studentCount', {'n': context.l10n.number(g.count)}), style: AppText.caption),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class StaffGroupPage extends StatelessWidget {
  const StaffGroupPage.family({required this.id, super.key}) : family = true;

  const StaffGroupPage.classDetail({required this.id, super.key}) : family = false;

  final String id;
  final bool family;

  @override
  Widget build(BuildContext context) {
    final me = context.me.id;
    return BlocProvider(
      create: (_) => GroupDetailCubit(() => family ? _repo.family(me, id) : _repo.classDetail(me, id))..load(),
      child: SaleebPage(
        title: context.t(family ? 'staff.family' : 'staff.class'),
        onBack: () => _back(context, family ? AppRoutes.staffFamilies : AppRoutes.staffClasses),
        child: AsyncView<GroupDetailCubit, GroupDetail>(
          builder: (context, d, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(d.group.displayTitle, style: AppText.h1),
              if (d.group.displaySubtitle.isNotEmpty) Text(d.group.displaySubtitle, style: AppText.bodyMuted),
              if (d.servants.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(context.t('staff.servants'), style: AppText.h3),
                for (final s in d.servants) Text('• $s', style: AppText.body),
              ],
              const SizedBox(height: 12),
              Text(context.t('staff.students'), style: AppText.h3),
              const SizedBox(height: 6),
              if (d.students.isEmpty) Text(context.t('staff.noStudents'), style: AppText.bodyMuted),
              for (final s in d.students) _StudentTile(s),
            ],
          ),
        ),
      ),
    );
  }
}
