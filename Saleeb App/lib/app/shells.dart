import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/widgets/saleeb_bottom_nav.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/reels/presentation/pages/reels_page.dart';

/// Below this width the shells use a bottom bar, above it a navigation rail
/// (tablet, desktop and wide web windows).
const double kWideBreakpoint = 720;

class _AdaptiveShell extends StatelessWidget {
  const _AdaptiveShell({
    required this.shell,
    required this.items,
    this.hideMoreOnTabs = const {},
  });

  final StatefulNavigationShell shell;
  final List<NavItemData> items;

  /// Branch indexes where the floating "more" button would cover content.
  final Set<int> hideMoreOnTabs;

  void _go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kWideBreakpoint;
    final more = context.t('common.more');
    if (wide) {
      return Scaffold(
        backgroundColor: AppColors.cream,
        body: Row(
          children: [
            SafeArea(
              child: NavigationRail(
                backgroundColor: AppColors.ivory,
                selectedIndex: shell.currentIndex,
                onDestinationSelected: _go,
                labelType: NavigationRailLabelType.all,
                selectedIconTheme: IconThemeData(color: AppColors.wine),
                trailing: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: IconButton(
                    tooltip: more,
                    onPressed: () => context.push(AppRoutes.more),
                    icon: Icon(Icons.apps_rounded, color: AppColors.wine),
                  ),
                ),
                destinations: [
                  for (final i in items)
                    NavigationRailDestination(icon: Icon(i.icon), label: Text(i.label)),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: shell,
      floatingActionButton: hideMoreOnTabs.contains(shell.currentIndex)
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: more,
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.wine,
                onPressed: () => context.push(AppRoutes.more),
                child: const Icon(Icons.apps_rounded),
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
      bottomNavigationBar: SaleebBottomNav(items: items, currentIndex: shell.currentIndex, onTap: _go),
    );
  }
}

/// Student navigation: Home, Competition, Reels, Shop, My Account (+ More).
class StudentShell extends StatelessWidget {
  const StudentShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static List<NavItemData> get _items => [
    NavItemData(icon: Icons.home_outlined, label: AppStrings.tabHome),
    NavItemData(
      icon: Icons.emoji_events_outlined,
      label: AppStrings.tabCompetition,
    ),
    NavItemData(
      icon: Icons.movie_creation_outlined,
      label: AppStrings.tabReels,
    ),
    NavItemData(icon: Icons.shopping_bag_outlined, label: AppStrings.tabShop),
    NavItemData(
      icon: Icons.account_circle_outlined,
      label: AppStrings.tabAccount,
    ),
  ];

  @override
  Widget build(BuildContext context) => ReelsTabVisibility(
        active: navigationShell.currentIndex == 2,
        child: _AdaptiveShell(shell: navigationShell, items: _items, hideMoreOnTabs: const {2}),
      );
}

/// Staff navigation: Dashboard, Students, Attendance, Notifications, Profile.
class ServantShell extends StatefulWidget {
  const ServantShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<ServantShell> createState() => _ServantShellState();
}

class _ServantShellState extends State<ServantShell> {
  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Role-aware landing: staff on a wide screen (web / desktop / tablet
    // landscape) arrive on their dashboard once per run. Choosing the phone
    // layout ("Open mobile view") stops this.
    if (DashPrefs.landed || DashPrefs.preferMobile) return;
    DashPrefs.landed = true;
    final me = context.me;
    if (MediaQuery.sizeOf(context).width >= 1000 && Rbac.has(me, Permission.accessDashboard)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(DashRoutes.home);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.select((NotificationsBloc b) => b.state.unreadCount);
    final items = [
      NavItemData(
        icon: Icons.dashboard_outlined,
        label: AppStrings.tabServantHome,
      ),
      NavItemData(
        icon: Icons.groups_outlined,
        label: AppStrings.tabStudents,
      ),
      NavItemData(
        icon: Icons.qr_code_scanner_rounded,
        label: AppStrings.tabAttendance,
      ),
      NavItemData(
        icon: Icons.notifications_outlined,
        label: AppStrings.tabNotifications,
        badge: unread,
      ),
      NavItemData(
        icon: Icons.account_circle_outlined,
        label: AppStrings.tabProfile,
      ),
    ];
    return _AdaptiveShell(shell: navigationShell, items: items);
  }
}
