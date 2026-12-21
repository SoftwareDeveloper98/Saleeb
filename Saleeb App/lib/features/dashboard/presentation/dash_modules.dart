import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// One entry of the dashboard navigation.
class DashModule {
  const DashModule(this.id, this.icon, this.route, this.permission, {this.group = 'main'});

  final String id;
  final IconData icon;
  final String route;

  /// The permission that unlocks it (the same permission the router and the
  /// repositories enforce; the sidebar merely reflects it).
  final Permission permission;
  final String group;

  String get labelKey => 'dash.m.$id';
}

abstract final class DashRoutes {
  static const home = '/dash';
  static const users = '/dash/users';
  static const families = '/dash/families';
  static String family(String id) => '/dash/families/$id';
  static String familySection(String id, String section) => '/dash/families/$id/$section';
  static const classes = '/dash/classes';
  static const attendance = '/dash/attendance';
  static const analytics = '/dash/analytics';
  static const events = '/dash/events';
  static const moderation = '/dash/moderation';
  static const community = '/dash/community';
  static const profileLayout = '/dash/profile-layout';
  static const shop = '/dash/shop';
  static const competitions = '/dash/competitions';
  static const wheel = '/dash/wheel';
  static const hotCampaigns = '/dash/hot-campaigns';
  static const org = '/dash/org';
  static const accounts = '/dash/accounts';
  static const resets = '/dash/resets';
  static const seasons = '/dash/seasons';
  static const roles = '/dash/roles';
  static const app = '/dash/app';
  static const dialogs = '/dash/dialogs';
  static const homePage = '/dash/home';
  static const onboarding = '/dash/onboarding';
  static const permissions = '/dash/permissions';
  static const access = '/dash/access';
  static const media = '/dash/media';
  static const tours = '/dash/tours';
  static const content = '/dash/content';
}

const _modules = <DashModule>[
  DashModule('overview', Icons.space_dashboard_outlined, DashRoutes.home, Permission.accessDashboard),
  DashModule('users', Icons.groups_outlined, DashRoutes.users, Permission.viewStudents, group: 'people'),
  DashModule('families', Icons.family_restroom, DashRoutes.families, Permission.manageFamilyMembers, group: 'people'),
  DashModule('accounts', Icons.person_add_alt_1_outlined, DashRoutes.accounts, Permission.manageAccounts, group: 'people'),
  DashModule('password_resets', Icons.lock_reset_outlined, DashRoutes.resets, Permission.manageResets, group: 'people'),
  DashModule('org', Icons.account_tree_outlined, DashRoutes.org, Permission.manageOrg, group: 'people'),
  DashModule('classes', Icons.class_outlined, DashRoutes.classes, Permission.manageClasses, group: 'people'),
  DashModule('attendance', Icons.fact_check_outlined, DashRoutes.attendance, Permission.viewAttendanceReports, group: 'people'),
  DashModule('analytics', Icons.insights_outlined, DashRoutes.analytics, Permission.viewAnalytics, group: 'people'),
  DashModule('content', Icons.web_asset_outlined, DashRoutes.content, Permission.manageHomePage, group: 'content'),
  DashModule('events', Icons.event_outlined, DashRoutes.events, Permission.manageEvents, group: 'content'),
  DashModule('moderation', Icons.shield_outlined, DashRoutes.moderation, Permission.moderateContent, group: 'content'),
  DashModule('profile_layout', Icons.badge_outlined, DashRoutes.profileLayout, Permission.manageHomePage, group: 'content'),
  DashModule('community', Icons.forum_outlined, DashRoutes.community, Permission.moderateContent, group: 'content'),
  DashModule('shop', Icons.storefront_outlined, DashRoutes.shop, Permission.manageShop, group: 'content'),
  DashModule('competitions', Icons.emoji_events_outlined, DashRoutes.competitions, Permission.manageCompetitions, group: 'content'),
  DashModule('wheel', Icons.casino_outlined, DashRoutes.wheel, Permission.manageWheel, group: 'content'),
  DashModule('seasons', Icons.palette_outlined, DashRoutes.seasons, Permission.manageSeasons, group: 'config'),
  DashModule('permissions', Icons.verified_user_outlined, DashRoutes.permissions, Permission.manageRoles, group: 'config'),
  DashModule('access', Icons.admin_panel_settings_outlined, DashRoutes.access, Permission.managePermissions, group: 'people'),
  DashModule('media', Icons.perm_media_outlined, DashRoutes.media, Permission.manageMedia),
  DashModule('tours', Icons.tour_outlined, DashRoutes.tours, Permission.manageInternalOnboarding, group: 'config'),
  DashModule('roles', Icons.admin_panel_settings_outlined, DashRoutes.roles, Permission.manageRoles, group: 'config'),
  DashModule('home', Icons.home_outlined, DashRoutes.homePage, Permission.manageHomePage, group: 'config'),
  DashModule('onboarding', Icons.slideshow_outlined, DashRoutes.onboarding, Permission.manageOnboarding, group: 'config'),
  DashModule('dialogs', Icons.chat_bubble_outline_rounded, DashRoutes.dialogs, Permission.manageAppSettings, group: 'config'),
  DashModule('app', Icons.tune, DashRoutes.app, Permission.manageAppSettings, group: 'config'),
];

/// The navigation the signed-in user may see. Built from [Rbac], so changing
/// a role's permissions in the Roles page changes this list too.
List<DashModule> dashModulesFor(AppUser? user) => [for (final m in _modules) if (Rbac.has(user, m.permission)) m];

DashModule? dashModuleForPath(String path) {
  DashModule? best;
  for (final m in _modules) {
    final hit = m.route == DashRoutes.home ? path == m.route : (path == m.route || path.startsWith('${m.route}/'));
    if (hit && (best == null || m.route.length > best.route.length)) best = m;
  }
  return best;
}

/// In-memory preference for this app run: once a staff member chooses the
/// phone layout, do not send them back to the dashboard automatically.
abstract final class DashPrefs {
  static bool preferMobile = false;

  /// The wide-screen landing redirect already ran in this app run.
  static bool landed = false;
}

String dashLandingFor(AppUser user) => Rbac.has(user, Permission.accessDashboard) ? DashRoutes.home : AppRoutes.servantHome;
