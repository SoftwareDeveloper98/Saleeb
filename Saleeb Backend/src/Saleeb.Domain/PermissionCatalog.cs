namespace Saleeb.Domain;

/// <summary>One permission of the catalogue (module.action). The 219 entries mirrored from Flutter, the student-registration review permission and the merged Backend 2 church permissions make up the catalogue.</summary>
public sealed record PermissionDef(string Key, string Module, string Action, bool Sensitive, bool Delegatable, bool RequiresApproval, bool StudentDefault, string RoleDefaults, string[] ApplicableRoles, string[] Scopes)
{
    /// <summary>Role default in order admin, secretary, assistant_secretary, servant, student.</summary>
    public bool DefaultFor(string role) => role switch { "admin" => RoleDefaults[0] == '1', "secretary" => RoleDefaults[1] == '1', "assistant_secretary" => RoleDefaults[2] == '1', "servant" => RoleDefaults[3] == '1', "student" => RoleDefaults[4] == '1', _ => false };
    /// <summary>Every catalogue entry is active; kept as a field on the DTO for Flutter parity.</summary>
    public bool Active => true;
    public string Category => PermissionCatalog.CategoryOf(Module, Action);
    public bool AppliesTo(string role) => role == Roles.Admin || ApplicableRoles.Contains(role) || (role == Roles.Student && StudentDefault);
}

/// <summary>
/// The single source of truth for every permission Saleeb recognises: the 219 keys shared with the Flutter
/// PermissionCatalog, the student-registration review permission and the three merged <c>church_management.*</c>
/// keys (223 baseline entries in <see cref="All"/>), plus the three extended account import/export permissions in
/// <see cref="Extended"/> that are included at runtime through <see cref="RuntimeAll"/>. Never rename an existing
/// key — persisted grants and the Flutter app both depend on the exact strings. Retired permissions (such as
/// <c>self.edit_profile</c>, students edit only their bio through the dedicated route) must not stay in the
/// catalogue because their defaults are no longer part of the role templates.
/// </summary>
public static class PermissionCatalog
{
    public static readonly IReadOnlyList<PermissionDef> All = new List<PermissionDef>
    {
        new("events.view", "events", "view", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.create", "events", "create", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.edit", "events", "edit", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.delete", "events", "delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.publish", "events", "publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.manage_registrations", "events", "manage_registrations", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.track_attendance", "events", "track_attendance", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("events.announce", "events", "announce", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.view", "gamification", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.competitions_view", "gamification", "competitions_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.competitions_create", "gamification", "competitions_create", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.competitions_edit", "gamification", "competitions_edit", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.competitions_delete", "gamification", "competitions_delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.competitions_publish", "gamification", "competitions_publish", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.competitions_manage_scope", "gamification", "competitions_manage_scope", true, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_view", "gamification", "challenges_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_create", "gamification", "challenges_create", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_edit", "gamification", "challenges_edit", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_delete", "gamification", "challenges_delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_review_submissions", "gamification", "challenges_review_submissions", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_approve", "gamification", "challenges_approve", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_reject", "gamification", "challenges_reject", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.challenges_override", "gamification", "challenges_override", true, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.achievements_view", "gamification", "achievements_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.achievements_manage", "gamification", "achievements_manage", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.leaderboards_view_group", "gamification", "leaderboards_view_group", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.leaderboards_view_family", "gamification", "leaderboards_view_family", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.leaderboards_view_global", "gamification", "leaderboards_view_global", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.points_view", "gamification", "points_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.points_distribute", "gamification", "points_distribute", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.points_adjust", "gamification", "points_adjust", true, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.analytics_view", "gamification", "analytics_view", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("gamification.settings_manage", "gamification", "settings_manage", true, false, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("gamification.cross_family_manage", "gamification", "cross_family_manage", true, false, true, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("shop.view", "shop", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.manage", "shop", "manage", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.products_view", "shop", "products_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.products_create", "shop", "products_create", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.products_edit", "shop", "products_edit", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.products_delete", "shop", "products_delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.categories_manage", "shop", "categories_manage", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.inventory_manage", "shop", "inventory_manage", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.offers_view", "shop", "offers_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.offers_create", "shop", "offers_create", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.offers_edit", "shop", "offers_edit", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.offers_delete", "shop", "offers_delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.offers_publish", "shop", "offers_publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.currency_view", "shop", "currency_view", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.currency_manage_settings", "shop", "currency_manage_settings", true, false, true, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("shop.currency_distribute", "shop", "currency_distribute", true, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.currency_view_transactions", "shop", "currency_view_transactions", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.orders_view", "shop", "orders_view", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.orders_manage", "shop", "orders_manage", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.analytics_view", "shop", "analytics_view", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_view", "shop", "banners_view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_create", "shop", "banners_create", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_edit", "shop", "banners_edit", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_delete", "shop", "banners_delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_publish", "shop", "banners_publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_schedule", "shop", "banners_schedule", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_manage_categories", "shop", "banners_manage_categories", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_manage_products", "shop", "banners_manage_products", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_manage_carousel", "shop", "banners_manage_carousel", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("shop.banners_reorder", "shop", "banners_reorder", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.view", "community", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.create", "community", "create", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.publish", "community", "publish", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.edit_own", "community", "edit_own", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.edit_any", "community", "edit_any", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.delete_own", "community", "delete_own", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.delete_any", "community", "delete_any", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.manage_comments", "community", "manage_comments", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.manage_comment_categories", "community", "manage_comment_categories", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.manage_comment_templates", "community", "manage_comment_templates", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_create", "community", "reels_create", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_publish", "community", "reels_publish", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_edit_own", "community", "reels_edit_own", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_edit_any", "community", "reels_edit_any", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_delete_own", "community", "reels_delete_own", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_delete_any", "community", "reels_delete_any", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.reels_manage_comments", "community", "reels_manage_comments", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.students_community_create", "community", "students_community_create", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.students_reels_create", "community", "students_reels_create", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("community.manage_settings", "community", "manage_settings", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("profile_layout.view", "profile_layout", "view", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("profile_layout.manage", "profile_layout", "manage", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("profile_layout.publish", "profile_layout", "publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("profile_layout.preview", "profile_layout", "preview", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("profile_layout.manage_family_configuration", "profile_layout", "manage_family_configuration", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("reports.view", "reports", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("reports.review", "reports", "review", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("reports.remove_content", "reports", "remove_content", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("reports.warn_user", "reports", "warn_user", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("reports.add_notes", "reports", "add_notes", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("reports.view_history", "reports", "view_history", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.view", "lucky_wheel", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.manage_appearance", "lucky_wheel", "manage_appearance", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.manage_settings", "lucky_wheel", "manage_settings", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.add_prize", "lucky_wheel", "add_prize", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.edit_prize", "lucky_wheel", "edit_prize", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.delete_prize", "lucky_wheel", "delete_prize", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.manage_inventory", "lucky_wheel", "manage_inventory", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.edit_probabilities", "lucky_wheel", "edit_probabilities", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.create_campaign", "lucky_wheel", "create_campaign", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.edit_campaign", "lucky_wheel", "edit_campaign", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.delete_campaign", "lucky_wheel", "delete_campaign", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.publish_campaign", "lucky_wheel", "publish_campaign", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.schedule_campaign", "lucky_wheel", "schedule_campaign", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.manage_daily_limits", "lucky_wheel", "manage_daily_limits", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.manage_points_spins", "lucky_wheel", "manage_points_spins", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.view_history", "lucky_wheel", "view_history", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.view_analytics", "lucky_wheel", "view_analytics", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("lucky_wheel.manage_redemptions", "lucky_wheel", "manage_redemptions", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.view", "org", "view", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.manage_stages", "org", "manage_stages", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.manage_groups", "org", "manage_groups", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.assign_assistants", "org", "assign_assistants", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.assign_servants", "org", "assign_servants", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.assign_students", "org", "assign_students", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("org.change_secretary", "org", "change_secretary", true, false, true, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("org.view_audit", "org", "view_audit", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.view", "accounts", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.create_secretary", "accounts", "create_secretary", false, false, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("accounts.create_assistant", "accounts", "create_assistant", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.create_servant", "accounts", "create_servant", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.create_student", "accounts", "create_student", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.review_registrations", "accounts", "review_registrations", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.edit", "accounts", "edit", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.edit_profile", "accounts", "edit_profile", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.edit_sensitive", "accounts", "edit_sensitive", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.view_national_id", "accounts", "view_national_id", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.copy", "accounts", "copy", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.bulk_copy", "accounts", "bulk_copy", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.export_sensitive", "accounts", "export_sensitive", true, true, true, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.set_status", "accounts", "set_status", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.bulk_status", "accounts", "bulk_status", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.bulk_assign", "accounts", "bulk_assign", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.view_history", "accounts", "view_history", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.view", "password_resets", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.start_review", "password_resets", "start_review", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.approve", "password_resets", "approve", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.reject", "password_resets", "reject", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.set_password", "password_resets", "set_password", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.generate_temporary", "password_resets", "generate_temporary", true, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.add_note", "password_resets", "add_note", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("password_resets.view_history", "password_resets", "view_history", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("seasonal_theme.view", "seasonal_theme", "view", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("seasonal_theme.edit_themes", "seasonal_theme", "edit_themes", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("seasonal_theme.edit_content", "seasonal_theme", "edit_content", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("seasonal_theme.activate", "seasonal_theme", "activate", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("seasonal_theme.manage_calendar", "seasonal_theme", "manage_calendar", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.view", "onboarding_first", "view", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.create", "onboarding_first", "create", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.edit", "onboarding_first", "edit", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.delete", "onboarding_first", "delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.upload_assets", "onboarding_first", "upload_assets", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.manage_seasonal_content", "onboarding_first", "manage_seasonal_content", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_first.publish", "onboarding_first", "publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.view", "onboarding_internal", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.create", "onboarding_internal", "create", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.edit", "onboarding_internal", "edit", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.delete", "onboarding_internal", "delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.upload_assets", "onboarding_internal", "upload_assets", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.schedule", "onboarding_internal", "schedule", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.target_audience", "onboarding_internal", "target_audience", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.manage_appearance", "onboarding_internal", "manage_appearance", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.manage_seasonal_content", "onboarding_internal", "manage_seasonal_content", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.submit", "onboarding_internal", "submit", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.review", "onboarding_internal", "review", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.publish", "onboarding_internal", "publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.view_analytics", "onboarding_internal", "view_analytics", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("onboarding_internal.view_audit", "onboarding_internal", "view_audit", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.view", "home_page", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.add", "home_page", "add", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.edit", "home_page", "edit", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.delete", "home_page", "delete", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.manage_layout", "home_page", "manage_layout", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.reorder", "home_page", "reorder", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.toggle", "home_page", "toggle", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.manage_banners", "home_page", "manage_banners", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.publish_banners", "home_page", "publish_banners", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.manage_campaigns", "home_page", "manage_campaigns", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.manage_offers", "home_page", "manage_offers", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.schedule", "home_page", "schedule", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.preview", "home_page", "preview", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.manage_verse", "home_page", "manage_verse", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.schedule_verse", "home_page", "schedule_verse", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.publish_verse", "home_page", "publish_verse", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.submit", "home_page", "submit", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.review", "home_page", "review", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.publish", "home_page", "publish", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.view_analytics", "home_page", "view_analytics", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.view_audit", "home_page", "view_audit", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.manage_approval", "home_page", "manage_approval", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("home_page.duplicate", "home_page", "duplicate", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("families.view", "families", "view", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("families.create", "families", "create", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("families.edit", "families", "edit", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("families.delete", "families", "delete", true, false, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("families.manage_members", "families", "manage_members", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("permissions.view", "permissions", "view", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("permissions.manage", "permissions", "manage", true, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("permissions.delegate", "permissions", "delegate", true, true, true, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.view", "media", "view", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.upload", "media", "upload", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.add_external_url", "media", "add_external_url", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.select_existing", "media", "select_existing", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.replace", "media", "replace", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.delete", "media", "delete", true, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.reorder", "media", "reorder", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.manage_library", "media", "manage_library", false, true, false, false, "11000", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("media.manage_shared_assets", "media", "manage_shared_assets", true, false, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("announcements.view", "announcements", "view", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("announcements.create", "announcements", "create", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("announcements.delete", "announcements", "delete", false, true, false, false, "11100", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("self.view_challenges", "self", "view_challenges", false, true, false, true, "11111", new[]{"student"}, new[]{"own"}),
        new("self.join_challenges", "self", "join_challenges", false, true, false, true, "11111", new[]{"student"}, new[]{"own"}),
        new("self.submit_evidence", "self", "submit_evidence", false, true, false, true, "11111", new[]{"student"}, new[]{"own"}),
        new("self.view_leaderboards", "self", "view_leaderboards", false, true, false, true, "11111", new[]{"student"}, new[]{"own"}),
        new("self.view_achievements", "self", "view_achievements", false, true, false, true, "11111", new[]{"student"}, new[]{"own"}),
        // merged from Backend 2: Church Management. Backend 2 restricted this module to church administrators;
        // here it stays admin-only by default and can be delegated through the existing permission grants.
        new("church_management.view", "church_management", "view", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("church_management.manage", "church_management", "manage", false, true, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
        new("church_management.view_private", "church_management", "view_private", true, true, true, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
    };

    /// <summary>
    /// Account import/export capabilities added after the documented 223-key baseline. They are validated and
    /// resolved everywhere at runtime (see <see cref="RuntimeAll"/> and <see cref="Find"/>), while
    /// <see cref="All"/> keeps the stable baseline catalogue contract.
    /// </summary>
    public static readonly IReadOnlyList<PermissionDef> Extended = new List<PermissionDef>
    {
        new("accounts.import", "accounts", "import", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.download_template", "accounts", "download_template", false, true, false, false, "11110", new[]{"secretary","assistant_secretary","servant"}, new[]{"family","stage","group","assignedStudents"}),
        new("accounts.export_real_data", "accounts", "export_real_data", true, false, false, false, "10000", new[]{"secretary","assistant_secretary","servant"}, new[]{"global"}),
    };

    /// <summary>The complete runtime catalogue: the baseline entries followed by <see cref="Extended"/>.</summary>
    public static readonly IReadOnlyList<PermissionDef> RuntimeAll = All.Concat(Extended).ToList();

    private static readonly Dictionary<string, PermissionDef> ByKey = RuntimeAll.ToDictionary(p => p.Key);

    /// <summary>Spec-style alias names the Flutter client accepts (`challenges.create` → `gamification.challenges_create`).</summary>
    public static readonly IReadOnlyDictionary<string, string> Aliases = new Dictionary<string, string>(StringComparer.Ordinal)
    {
        ["challenges.create"] = "gamification.challenges_create",
        ["challenges.edit"] = "gamification.challenges_edit",
        ["challenges.approve"] = "gamification.challenges_approve",
        ["competitions.create"] = "gamification.competitions_create",
        ["competitions.manage_scope"] = "gamification.competitions_manage_scope",
        ["achievements.manage"] = "gamification.achievements_manage",
        ["leaderboards.view_group"] = "gamification.leaderboards_view_group",
        ["leaderboards.view_family"] = "gamification.leaderboards_view_family",
        ["points.distribute"] = "gamification.points_distribute",
        ["users.create_student"] = "accounts.create_student",
        ["groups.assign_servant"] = "org.assign_servants",
        ["groups.assign_assistant_secretary"] = "org.assign_assistants",
        ["stages.manage"] = "org.manage_stages",
        ["groups.manage"] = "org.manage_groups",
        ["shop.distribute_currency"] = "shop.currency_distribute",
        ["home_page.manage"] = "home_page.edit",
        ["notifications.send"] = "announcements.create",
    };

    public static string Normalize(string? key)
    {
        if (string.IsNullOrWhiteSpace(key)) return "";
        var k = key.Trim();
        return Aliases.TryGetValue(k, out var target) ? target : k;
    }

    /// <summary>Resolves an exact key or a spec-style alias; case-sensitive and null for unknown keys.</summary>
    public static PermissionDef? Find(string key)
    {
        if (ByKey.TryGetValue(key, out var def)) return def;
        return Aliases.TryGetValue(key, out var norm) ? ByKey.GetValueOrDefault(norm) : null;
    }

    // ---- Flutter `PermCategory` parity --------------------------------------------------

    public static class Categories
    {
        public const string Users = "users", Family = "family", Stages = "stages", Groups = "groups", Competitions = "competitions",
            Challenges = "challenges", Achievements = "achievements", Leaderboards = "leaderboards", Points = "points", Shop = "shop",
            HomePage = "home_page", Events = "events", Community = "community", Media = "media", Notifications = "notifications",
            Reports = "reports", Permissions = "permissions", Others = "others";
    }

    public static readonly IReadOnlyList<string> CategoryOrder = new[]
    {
        Categories.Users, Categories.Family, Categories.Stages, Categories.Groups, Categories.Competitions, Categories.Challenges,
        Categories.Achievements, Categories.Leaderboards, Categories.Points, Categories.Shop, Categories.HomePage, Categories.Events,
        Categories.Community, Categories.Media, Categories.Notifications, Categories.Reports, Categories.Permissions, Categories.Others,
    };

    public static string CategoryOf(string moduleId, string action) => moduleId switch
    {
        "accounts" or "password_resets" => Categories.Users,
        "families" => Categories.Family,
        "org" => action.Contains("stage") ? Categories.Stages : Categories.Groups,
        "gamification" => action.StartsWith("competitions_", StringComparison.Ordinal) ? Categories.Competitions
            : action.StartsWith("challenges_", StringComparison.Ordinal) ? Categories.Challenges
            : action.StartsWith("achievements_", StringComparison.Ordinal) ? Categories.Achievements
            : action.StartsWith("leaderboards_", StringComparison.Ordinal) ? Categories.Leaderboards
            : action.StartsWith("points_", StringComparison.Ordinal) ? Categories.Points
            : action == "analytics_view" ? Categories.Reports
            : action == "view" ? Categories.Competitions : Categories.Others,
        "shop" => Categories.Shop,
        "home_page" => Categories.HomePage,
        "events" => Categories.Events,
        "reports" => Categories.Community,
        "announcements" => Categories.Notifications,
        "permissions" => Categories.Permissions,
        _ => Categories.Others,
    };

    public static IReadOnlyList<PermissionDef> OfModule(string module) => RuntimeAll.Where(p => p.Module == module).ToList();
    public static IReadOnlyList<PermissionDef> OfCategory(string category) => RuntimeAll.Where(p => p.Category == category).ToList();
    public static IReadOnlyList<string> CategoriesPresent() => CategoryOrder.Where(c => RuntimeAll.Any(p => p.Category == c)).ToList();
}
