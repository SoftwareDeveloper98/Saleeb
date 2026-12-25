import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';

/// The single reusable dashboard layout used by all four staff roles.
///
/// Layout adapts to the width:
/// * >= 1100: full sidebar (collapsible to icons)
/// * 700-1100: icon rail (expandable)
/// * < 700: drawer
/// What differs per role is only the navigation (from [dashModulesFor]) and
/// the pages' own scoped data.
class DashboardShell extends StatefulWidget {
  const DashboardShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  bool? _expandedByUser;

  bool _expanded(double w) => _expandedByUser ?? w >= Bp.medium;

  @override
  void initState() {
    super.initState();
    sl<AuthorizationService>().addListener(_permissionsChanged);
  }

  @override
  void dispose() {
    sl<AuthorizationService>().removeListener(_permissionsChanged);
    super.dispose();
  }

  /// The admin changed grants: rebuild so the sidebar shows the new tools.
  void _permissionsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = context.me;
    final modules = dashModulesFor(user);
    final current = dashModuleForPath(widget.location);
    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < Bp.compact;
        final expanded = !compact && _expanded(c.maxWidth);
        final nav = _Sidebar(modules: modules, location: widget.location, expanded: expanded || compact, onNavigate: () {
          if (compact) Navigator.of(context).maybePop();
        });
        return Scaffold(
          backgroundColor: AppColors.cream,
          drawer: compact ? Drawer(width: 300, backgroundColor: AppColors.ivory, child: SafeArea(child: nav)) : null,
          body: Row(
            children: [
              if (!compact) AnimatedContainer(duration: const Duration(milliseconds: 180), width: expanded ? 264 : 76, child: nav),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      compact: compact,
                      modules: modules,
                      current: current,
                      location: widget.location,
                      onToggle: compact ? null : () => setState(() => _expandedByUser = !expanded),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1500),
                          child: Padding(padding: EdgeInsets.all(compact ? 12 : 24), child: widget.child),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.modules, required this.location, required this.expanded, required this.onNavigate});

  final List<DashModule> modules;
  final String location;
  final bool expanded;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final user = context.me;
    final active = dashModuleForPath(location);
    String? lastGroup;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ivory,
        border: BorderDirectional(end: BorderSide(color: AppColors.gold.withValues(alpha: 0.28))),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(expanded ? 14 : 8, 16, expanded ? 14 : 8, 8),
            child: Row(
              mainAxisAlignment: expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(12), child: const AppImage(AppAssets.icon, width: 40, height: 40, fit: BoxFit.contain)),
                if (expanded) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.appName, style: AppText.h3.copyWith(color: AppColors.purple), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(context.t('dash.title.${user.role.id}'), style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Material(
                color: AppColors.blush.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    onNavigate();
                    context.push(AppRoutes.profile(user.id));
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        UserAvatar(name: user.displayName, imagePath: user.avatar, radius: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.displayName, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(_roleLabel(context), style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: UserAvatar(name: user.displayName, imagePath: user.avatar, radius: 16, ring: false),
            ),
          Divider(height: 1, color: AppColors.gold.withValues(alpha: 0.25)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              children: [
                for (final m in modules) ...[
                  if (m.group != lastGroup && expanded && m.group != 'main') _groupLabel(context, lastGroup = m.group) else ...[_noop(lastGroup = m.group)],
                  _NavTile(module: m, selected: active?.id == m.id, expanded: expanded, onTap: () {
                    onNavigate();
                    context.go(m.route);
                  }),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.gold.withValues(alpha: 0.25)),
          Padding(
            padding: const EdgeInsets.all(8),
            child: _NavTile(
              module: null,
              icon: Icons.phone_iphone_rounded,
              label: context.t('dash.mobileView'),
              selected: false,
              expanded: expanded,
              onTap: () {
                DashPrefs.preferMobile = true;
                context.go(AppRoutes.servantHome);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupLabel(BuildContext context, String g) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(12, 16, 12, 6),
    child: Text(context.t('dash.g.$g'), style: AppText.caption.copyWith(color: AppColors.purple, fontWeight: FontWeight.w800)),
  );

  Widget _noop(Object _) => const SizedBox.shrink();
}

String _roleLabel(BuildContext context) {
  final user = context.me;
  final custom = Rbac.customRoleOf(user.id);
  if (custom == null) return context.t(user.role.labelKey);
  return context.isArabic ? custom.nameAr : custom.nameEn;
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.module, required this.selected, required this.expanded, required this.onTap, this.icon, this.label});

  final DashModule? module;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;
  final IconData? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label ?? context.t(module!.labelKey);
    final ic = icon ?? module!.icon;
    final iconColor = selected ? AppColors.onWine : AppColors.wine;
    final tile = Material(
      color: selected ? AppColors.wine.withValues(alpha: expanded ? 0.1 : 1) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: expanded ? 8 : 0, vertical: 6),
          child: Row(
            mainAxisAlignment: expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? AppColors.wine : AppColors.lavender.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(ic, color: iconColor, size: 20),
              ),
              if (expanded) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: AppText.body.copyWith(color: selected ? AppColors.wine : AppColors.textDark, fontWeight: selected ? FontWeight.w800 : FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: expanded ? tile : Tooltip(message: text, child: tile),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.compact, required this.modules, required this.current, required this.location, required this.onToggle});

  final bool compact;
  final List<DashModule> modules;
  final DashModule? current;
  final String location;
  final VoidCallback? onToggle;

  List<String> _crumbs(BuildContext context) {
    final out = [context.t('dash.home')];
    if (current != null && current!.id != 'overview') {
      out.add(context.t(current!.labelKey));
      if (location != current!.route) out.add(context.t(location.contains('/edit/') ? 'dash.crumb.edit' : 'dash.crumb.details'));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.me;
    final crumbs = _crumbs(context);
    final unread = context.select((NotificationsBloc b) => b.state.unreadCount);
    final pageTitle = crumbs.isEmpty ? '' : crumbs.last;
    final actions = <Widget>[
      if (!compact) SizedBox(width: 280, child: _Search(modules: modules)),
      if (compact) IconButton(icon: const Icon(Icons.search_rounded), onPressed: () => showSearch(context: context, delegate: _ModuleSearch(modules, context))),
      _QuickActions(user: user, light: compact),
      IconButton(
        tooltip: context.t('dash.notifications'),
        onPressed: () => context.push(AppRoutes.servantNotifications),
        icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none_rounded)),
      ),
      _AccountMenu(compact: compact),
    ];
    if (compact) {
      // Keep the banner clear of the status bar, like the branded page header.
      final top = MediaQuery.paddingOf(context).top;
      // Phone header: same gradient banner style as the branded page header.
      return Container(
        padding: EdgeInsets.fromLTRB(6, top + 6, 6, 10),
        decoration: BoxDecoration(
          gradient: AppColors.wineGradient,
          borderRadius: const BorderRadiusDirectional.only(
            bottomStart: Radius.circular(AppRadii.hero),
            bottomEnd: Radius.circular(AppRadii.hero),
          ),
          boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.16), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: IconTheme(
          data: IconThemeData(color: AppColors.onWineGradient),
          child: Row(
            children: [
              Builder(builder: (ctx) => IconButton(tooltip: context.t('dash.menu'), icon: const Icon(Icons.menu_rounded, size: 26), onPressed: () => Scaffold.of(ctx).openDrawer())),
              Expanded(
                child: Text(
                  pageTitle,
                  style: AppText.h2.copyWith(color: AppColors.onWineGradient, fontWeight: FontWeight.w900),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ...actions,
            ],
          ),
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.gold.withValues(alpha: 0.28))),
        boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          IconButton(tooltip: context.t('dash.toggleMenu'), icon: const Icon(Icons.menu_open), onPressed: onToggle),
          Flexible(
            flex: 3,
            child: Row(
              children: [
                for (final (i, c) in crumbs.indexed) ...[
                  if (i > 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: DirectionalIcon(Icons.chevron_right, size: 16, color: AppColors.textMuted)),
                  Flexible(child: Text(c, style: i == crumbs.length - 1 ? AppText.h3 : AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ],
            ),
          ),
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

class _Search extends StatelessWidget {
  const _Search({required this.modules});

  final List<DashModule> modules;

  @override
  Widget build(BuildContext context) => Autocomplete<DashModule>(
    displayStringForOption: (m) => context.t(m.labelKey),
    optionsBuilder: (v) {
      final q = v.text.trim().toLowerCase();
      if (q.isEmpty) return const Iterable<DashModule>.empty();
      return modules.where((m) => context.t(m.labelKey).toLowerCase().contains(q));
    },
    onSelected: (m) => context.go(m.route),
    fieldViewBuilder: (context, ctrl, focus, _) => TextField(
      controller: ctrl,
      focusNode: focus,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search_rounded),
        hintText: context.t('dash.searchModules'),
        isDense: true,
        filled: true,
        fillColor: AppColors.cream,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
      ),
    ),
  );
}

class _ModuleSearch extends SearchDelegate<void> {
  _ModuleSearch(this.modules, this.host);

  final List<DashModule> modules;
  final BuildContext host;

  @override
  List<Widget>? buildActions(BuildContext context) => [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(icon: const DirectionalIcon(Icons.arrow_back), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    final q = query.trim().toLowerCase();
    final hits = [for (final m in modules) if (q.isEmpty || context.t(m.labelKey).toLowerCase().contains(q)) m];
    return ListView(
      children: [
        for (final m in hits)
          ListTile(
            leading: Icon(m.icon),
            title: Text(context.t(m.labelKey)),
            onTap: () {
              close(context, null);
              host.go(m.route);
            },
          ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.user, this.light = false});

  final dynamic user;

  /// True on the gradient phone header, where the icon must be white.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      if (Rbac.has(user, Permission.takeAttendance)) (Icons.qr_code_scanner_rounded, 'dash.qa.scan', AppRoutes.servantAttendance),
      if (Rbac.has(user, Permission.manageWheel)) (Icons.casino_outlined, 'dash.qa.wheel', DashRoutes.wheel),
      if (Rbac.has(user, Permission.manageEvents)) (Icons.event_outlined, 'dash.qa.event', AppRoutes.staffEvents),
      if (Rbac.has(user, Permission.manageShop)) (Icons.storefront_outlined, 'dash.qa.shop', AppRoutes.staffShop),
      if (Rbac.has(user, Permission.manageCompetitions)) (Icons.emoji_events_outlined, 'dash.qa.competitions', DashRoutes.competitions),
      if (Rbac.has(user, Permission.manageSeasons)) (Icons.palette_outlined, 'dash.qa.season', DashRoutes.seasons),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: context.t('dash.quick'),
      icon: Icon(Icons.add_circle_outline, color: light ? AppColors.onWineGradient : AppColors.wine),
      onSelected: (r) => r.startsWith('/dash') ? context.go(r) : context.pushGuarded(r),
      itemBuilder: (_) => [for (final i in items) PopupMenuItem(value: i.$3, child: Row(children: [Icon(i.$1, size: 20), const SizedBox(width: 10), Flexible(child: Text(context.t(i.$2)))])),],
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final user = context.me;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: context.t('profile.title'),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => context.push(AppRoutes.profile(user.id)),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: UserAvatar(name: user.displayName, imagePath: user.avatar, radius: 18),
            ),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: context.t('dash.account'),
          offset: const Offset(0, 48),
          onSelected: (v) {
            switch (v) {
              case 'lang':
                context.read<LocaleCubit>().toggle();
              case 'settings':
                context.push(AppRoutes.settings);
              case 'avatarReviews':
                context.push(AppRoutes.staffAvatarReviews);
              case 'mobile':
                DashPrefs.preferMobile = true;
                context.go(AppRoutes.servantHome);
              case 'logout':
                DashPrefs.preferMobile = false;
                DashPrefs.landed = false;
                context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(enabled: false, child: Text('${user.displayName} · ${Rbac.customRoleOf(user.id) == null ? context.t(user.role.labelKey) : (context.isArabic ? Rbac.customRoleOf(user.id)!.nameAr : Rbac.customRoleOf(user.id)!.nameEn)}')),
            const PopupMenuDivider(),
            PopupMenuItem(value: 'lang', child: Text(context.t('dash.language'))),
            PopupMenuItem(value: 'settings', child: Text(context.t('dash.settings'))),
            PopupMenuItem(value: 'avatarReviews', child: Text(context.t('social.avatarApprovalTitle'))),
            PopupMenuItem(value: 'mobile', child: Text(context.t('dash.mobileView'))),
            PopupMenuItem(value: 'logout', child: Text(context.t('dash.logout'))),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: compact
                ? const Icon(Icons.more_vert_rounded)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: Text(
                          user.displayName,
                          style: AppText.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
