using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Permissions;

/// <summary>Sample custom roles and default workspace templates seeded by the permission store.</summary>
public static class PermissionWorkspaceSeeder
{
    public static readonly IReadOnlyList<CustomRoleDto> SampleCustomRoles = new List<CustomRoleDto>
    {
        new()
        {
            Id = "role-group-leader",
            NameAr = "قائد مجموعة",
            NameEn = "Group Leader",
            BaseRole = Roles.Servant,
            Scopes = new()
            {
                ["manageCompetitions"] = "classes",
                ["manageAccounts"] = "classes",
                ["managePermissions"] = "classes",
                ["awardPoints"] = "classes",
                ["takeAttendance"] = "classes",
                ["editAttendance"] = "classes",
                ["viewStudents"] = "classes",
                ["chatWithStudents"] = "classes",
                ["moderateContent"] = "classes",
            },
        },
        new()
        {
            Id = "role-content-editor",
            NameAr = "محرر المحتوى",
            NameEn = "Content Editor",
            BaseRole = Roles.AssistantSecretary,
            Scopes = new()
            {
                ["manageEvents"] = "family",
                ["manageHomePage"] = "family",
                ["manageMedia"] = "family",
                ["moderateContent"] = "family",
                ["announce"] = "family",
                ["manageOnboarding"] = "family",
            },
        },
    };

    public static List<WorkspaceTemplate> DefaultTemplates(DateTime at)
    {
        var t = PermissionTime.Utc(at);
        Dictionary<string, string> Allow(IEnumerable<string> keys) => keys.Distinct().ToDictionary(k => k, _ => "allow");
        return new List<WorkspaceTemplate>
        {
            new()
            {
                Id = "tpl-assistant-group",
                Name = "Assistant Secretary — Full Group Management",
                Role = Roles.AssistantSecretary,
                Description = "Run the assigned groups: competitions, challenges, servants and students.",
                Permissions = Allow(new[]
                {
                    "gamification.view", "gamification.competitions_view", "gamification.competitions_create", "gamification.competitions_edit", "gamification.competitions_publish",
                    "gamification.challenges_view", "gamification.challenges_create", "gamification.challenges_edit", "gamification.challenges_review_submissions", "gamification.challenges_approve",
                    "gamification.challenges_reject", "gamification.achievements_view", "gamification.leaderboards_view_group", "gamification.points_view",
                    "org.view", "org.assign_servants", "org.assign_students", "accounts.view", "permissions.view", "permissions.manage",
                }),
                CreatedBy = "system",
                UpdatedAt = t,
            },
            new()
            {
                Id = "tpl-servant-students",
                Name = "Servant — Student and Attendance Management",
                Role = Roles.Servant,
                Description = "Look after their own students: challenges, review and student records.",
                Permissions = Allow(new[]
                {
                    "gamification.view", "gamification.challenges_view", "gamification.challenges_create", "gamification.challenges_edit", "gamification.challenges_review_submissions",
                    "gamification.challenges_approve", "gamification.leaderboards_view_group", "gamification.points_view", "org.view", "accounts.view",
                }),
                CreatedBy = "system",
                UpdatedAt = t,
            },
            new()
            {
                Id = "tpl-servant-permissions",
                Name = "Servant — Student Permission Manager",
                Role = Roles.Servant,
                Description = "A servant who may also set permissions for their own students.",
                Permissions = Allow(new[] { "permissions.view", "permissions.manage" }),
                CreatedBy = "system",
                UpdatedAt = t,
            },
            new()
            {
                Id = "tpl-student-standard",
                Name = "Student — Standard Access",
                Role = Roles.Student,
                Description = "Own profile, challenges, evidence and the leaderboards of their scope.",
                Permissions = Allow(PermissionCatalog.RuntimeAll.Where(p => p.Module == "self").Select(p => p.Key)),
                CreatedBy = "system",
                UpdatedAt = t,
            },
        };
    }

    public static void SeedDefaultTemplates(WorkspaceGrants ws, DateTime now)
    {
        var list = ws.Templates ?? new List<WorkspaceTemplate>();
        var existing = list.Select(x => x.Id).ToHashSet(StringComparer.Ordinal);
        foreach (var t in DefaultTemplates(now)) if (!existing.Contains(t.Id)) list.Add(t);
        ws.Templates = list.Count == 0 ? null : list;
        ws.TemplatesSeeded = true;
    }
}
