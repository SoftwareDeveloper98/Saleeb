import 'package:flutter/material.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart' show WheelPerm;
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart' show GamiPerm;
import 'package:saleeb_app/features/community/domain/interaction_core.dart' show CommunityPerm;
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show ProfileLayoutPerm;
import 'package:saleeb_app/features/shop/domain/shop_core.dart' show ShopPerm;

/// One manageable area of the app and the granular actions inside it.
///
/// The catalog is the single list the permission editor, the navigation
/// builder and the repositories read, so a new module only needs an entry
/// here. `view` is the gate: without it no other action of the module works.
class ManagementModule {
  const ManagementModule({
    required this.id,
    required this.icon,
    required this.actions,
    required this.gate,
    required this.dashRoute,
    required this.mobileRoute,
    this.group = 'content',
    this.bindings = const {},
  });

  /// Stable id used in JSON and in the API (`events`, `lucky_wheel`, ...).
  final String id;
  final IconData icon;

  /// Granular action ids. The first one is always `view`.
  final List<String> actions;

  /// The coarse [Permission] that mirrors `view` for the route guard.
  final Permission gate;

  /// Extra coarse permissions that mirror one specific action.
  final Map<Permission, String> bindings;
  final String dashRoute;
  final String mobileRoute;
  final String group;

  String get labelKey => 'perm.m.$id';

  static String actionLabelKey(String moduleId, String action) => 'perm.a.$moduleId.$action';
}

abstract final class ManagementCatalog {
  static const view = 'view';

  static const modules = <ManagementModule>[
    ManagementModule(
      id: 'events',
      icon: Icons.event_outlined,
      gate: Permission.manageEvents,
      actions: ['view', 'create', 'edit', 'delete', 'publish', 'manage_registrations', 'track_attendance', 'announce'],
      dashRoute: '/dash/events',
      mobileRoute: '/staff/events',
    ),
    ManagementModule(
      id: 'gamification',
      icon: Icons.emoji_events_outlined,
      gate: Permission.manageCompetitions,
      actions: GamiPerm.all,
      dashRoute: '/dash/competitions',
      mobileRoute: '/staff/competitions',
    ),
    ManagementModule(
      id: 'shop',
      icon: Icons.storefront_outlined,
      gate: Permission.manageShop,
      actions: ShopPerm.all,
      dashRoute: '/dash/shop',
      mobileRoute: '/staff/shop',
    ),
    ManagementModule(
      id: 'community',
      icon: Icons.forum_outlined,
      gate: Permission.moderateContent,
      actions: CommunityPerm.all,
      dashRoute: '/dash/community',
      mobileRoute: '/staff/community',
    ),
    ManagementModule(
      id: 'profile_layout',
      icon: Icons.badge_outlined,
      gate: Permission.manageHomePage,
      actions: ProfileLayoutPerm.all,
      dashRoute: '/dash/profile-layout',
      mobileRoute: '/staff/profile-layout',
    ),
    ManagementModule(
      id: 'reports',
      icon: Icons.shield_outlined,
      gate: Permission.moderateContent,
      actions: ['view', 'review', 'remove_content', 'warn_user', 'add_notes', 'view_history'],
      dashRoute: '/dash/moderation',
      mobileRoute: '/staff/moderation',
    ),
    ManagementModule(
      id: 'lucky_wheel',
      icon: Icons.casino_outlined,
      gate: Permission.manageWheel,
      actions: WheelPerm.all,
      dashRoute: '/dash/wheel',
      mobileRoute: '/dash/wheel',
    ),
    ManagementModule(
      id: 'org',
      icon: Icons.account_tree_outlined,
      gate: Permission.manageOrg,
      actions: ['view', 'manage_stages', 'manage_groups', 'assign_assistants', 'assign_servants', 'assign_students', 'change_secretary', 'view_audit'],
      dashRoute: '/dash/org',
      mobileRoute: '/staff/org',
      group: 'people',
    ),
    ManagementModule(
      id: 'accounts',
      icon: Icons.person_add_alt_1_outlined,
      gate: Permission.manageAccounts,
      actions: ['view', 'create_secretary', 'create_assistant', 'create_servant', 'create_student', 'import', 'download_template', 'export_real_data', 'edit', 'edit_profile', 'edit_sensitive', 'view_national_id', 'copy', 'bulk_copy', 'export_sensitive', 'set_status', 'bulk_status', 'bulk_assign', 'view_history'],
      dashRoute: '/dash/accounts',
      mobileRoute: '/staff/accounts',
      group: 'people',
    ),
    ManagementModule(
      id: 'password_resets',
      icon: Icons.lock_reset_outlined,
      gate: Permission.manageResets,
      actions: ['view', 'start_review', 'approve', 'reject', 'set_password', 'generate_temporary', 'add_note', 'view_history'],
      dashRoute: '/dash/resets',
      mobileRoute: '/staff/resets',
      group: 'people',
    ),
    ManagementModule(
      id: 'seasonal_theme',
      icon: Icons.palette_outlined,
      gate: Permission.manageSeasons,
      actions: ['view', 'edit_themes', 'edit_content', 'activate', 'manage_calendar'],
      dashRoute: '/dash/seasons',
      mobileRoute: '/staff/seasons',
      group: 'config',
    ),
    ManagementModule(
      id: 'onboarding_first',
      icon: Icons.slideshow_outlined,
      gate: Permission.manageOnboarding,
      actions: ['view', 'create', 'edit', 'delete', 'upload_assets', 'manage_seasonal_content', 'publish'],
      dashRoute: '/dash/onboarding',
      mobileRoute: '/dash/onboarding',
      group: 'config',
    ),
    ManagementModule(
      id: 'onboarding_internal',
      icon: Icons.tour_outlined,
      gate: Permission.manageInternalOnboarding,
      actions: ['view', 'create', 'edit', 'delete', 'upload_assets', 'schedule', 'target_audience', 'manage_appearance', 'manage_seasonal_content', 'submit', 'review', 'publish', 'view_analytics', 'view_audit'],
      dashRoute: '/dash/tours',
      mobileRoute: '/dash/tours',
      group: 'config',
    ),
    ManagementModule(
      id: 'home_page',
      icon: Icons.home_outlined,
      gate: Permission.manageHomePage,
      actions: ['view', 'add', 'edit', 'delete', 'manage_layout', 'reorder', 'toggle', 'manage_banners', 'publish_banners', 'manage_campaigns', 'manage_offers', 'schedule', 'preview', 'manage_verse', 'schedule_verse', 'publish_verse', 'submit', 'review', 'publish', 'view_analytics', 'view_audit', 'manage_approval', 'duplicate'],
      dashRoute: '/dash/home',
      mobileRoute: '/dash/home',
      group: 'config',
    ),
    ManagementModule(
      id: 'families',
      icon: Icons.family_restroom,
      gate: Permission.manageFamilyMembers,
      bindings: {Permission.manageFamilies: 'edit'},
      actions: ['view', 'create', 'edit', 'delete', 'manage_members'],
      dashRoute: '/dash/families',
      mobileRoute: '/staff/families',
      group: 'people',
    ),
    ManagementModule(
      id: 'permissions',
      icon: Icons.admin_panel_settings_outlined,
      gate: Permission.managePermissions,
      actions: ['view', 'manage', 'delegate'],
      dashRoute: '/dash/access',
      mobileRoute: '/staff/access',
      group: 'people',
    ),
    ManagementModule(
      id: 'media',
      icon: Icons.perm_media_outlined,
      gate: Permission.manageMedia,
      actions: ['view', 'upload', 'add_external_url', 'select_existing', 'replace', 'delete', 'reorder', 'manage_library', 'manage_shared_assets'],
      dashRoute: '/dash/media',
      mobileRoute: '/staff/media',
    ),
    ManagementModule(
      id: 'announcements',
      icon: Icons.campaign_outlined,
      gate: Permission.announce,
      actions: ['view', 'create', 'delete'],
      dashRoute: '/dash/notifications',
      mobileRoute: '/dash/notifications',
    ),
  ];

  static ManagementModule? byId(String id) {
    for (final m in modules) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// The (module, action) a coarse permission mirrors, if any.
  static (ManagementModule, String)? bindingOf(Permission p) {
    for (final m in modules) {
      if (m.gate == p) return (m, view);
      final a = m.bindings[p];
      if (a != null) return (m, a);
    }
    return null;
  }
}
