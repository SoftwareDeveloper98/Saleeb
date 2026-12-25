using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Saleeb.Application.Modules.Identity.Permissions;

public static class PermissionTime
{
    public static DateTime Utc(DateTime d) => d.Kind switch
    {
        DateTimeKind.Utc => d,
        DateTimeKind.Local => d.ToUniversalTime(),
        _ => DateTime.SpecifyKind(d, DateTimeKind.Utc),
    };
    public static DateTime? Utc(DateTime? d) => d.HasValue ? Utc(d.Value) : null;
}

public sealed class WorkspaceDateTimeConverter : JsonConverter<DateTime>
{
    public override DateTime Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
    {
        var s = reader.GetString();
        if (DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal, out var d))
            return DateTime.SpecifyKind(d, DateTimeKind.Utc);
        return default;
    }
    public override void Write(Utf8JsonWriter writer, DateTime value, JsonSerializerOptions options) =>
        writer.WriteStringValue(PermissionTime.Utc(value).ToString("yyyy-MM-ddTHH:mm:ss.fffZ", CultureInfo.InvariantCulture));
}

public static class CustomRoles
{
    /// <summary>Coarse Permission enum names from lib/core/auth/rbac.dart accepted in CustomRole.scopes.</summary>
    public static readonly HashSet<string> PermissionNames = new(StringComparer.Ordinal)
    {
        "takeAttendance", "editAttendance", "viewAttendanceReports", "viewStudents", "manageStudents", "manageFamilies",
        "manageFamilyMembers", "manageClasses", "manageStaff", "createPost", "moderateContent", "announce", "manageEvents",
        "manageShop", "awardPoints", "manageCompetitions", "uploadReel", "chatWithStudents", "createGroupChat",
        "viewAdminTools", "manageSeasons", "accessDashboard", "viewAnalytics", "manageWheel", "manageUsers", "manageRoles",
        "manageNotifications", "manageAppSettings", "manageHomePage", "manageOnboarding", "manageInternalOnboarding",
        "manageHotCampaigns", "manageOrg", "manageAccounts", "manageResets", "managePermissions", "manageMedia",
    };
    public static readonly HashSet<string> ScopeNames = new(StringComparer.Ordinal) { "none", "self", "classes", "family", "church", "all" };

    /// <summary>Management module -> coarse Permission enum name used as its gate (same table as ManagementCatalog).</summary>
    public static readonly IReadOnlyDictionary<string, string> ModuleGate = new Dictionary<string, string>(StringComparer.Ordinal)
    {
        ["events"] = "manageEvents",
        ["gamification"] = "manageCompetitions",
        ["shop"] = "manageShop",
        ["community"] = "moderateContent",
        ["profile_layout"] = "manageHomePage",
        ["reports"] = "moderateContent",
        ["lucky_wheel"] = "manageWheel",
        ["org"] = "manageOrg",
        ["accounts"] = "manageAccounts",
        ["password_resets"] = "manageResets",
        ["seasonal_theme"] = "manageSeasons",
        ["onboarding_first"] = "manageOnboarding",
        ["onboarding_internal"] = "manageInternalOnboarding",
        ["home_page"] = "manageHomePage",
        ["families"] = "manageFamilyMembers",
        ["permissions"] = "managePermissions",
        ["media"] = "manageMedia",
        ["announcements"] = "announce",
    };
}
