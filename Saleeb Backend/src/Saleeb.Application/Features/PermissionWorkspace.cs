using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Features;

// --------------------------------------------------------------------------- Flutter-compatible JSON models
// These mirror lib/core/permissions/permission_grants.dart and lib/core/auth/rbac.dart.
// Optional properties are emitted as null (or omitted by [JsonIgnore]) exactly like the
// Flutter toJson() methods so the app's PermissionGrants.fromJson()/Rbac.restoreCustom()
// read the same document the local repository used to store on the device.

public sealed class WorkspaceGrantMeta
{
    [JsonPropertyName("by")] public string By { get; set; } = "";
    [JsonPropertyName("role"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Role { get; set; }
    [JsonPropertyName("at")] public DateTime At { get; set; }
    [JsonPropertyName("exp"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public DateTime? Exp { get; set; }
    [JsonPropertyName("tpl"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Tpl { get; set; }
    [JsonPropertyName("locked"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public bool? Locked { get; set; }
}

public sealed class WorkspaceModuleGrant
{
    [JsonPropertyName("actions")] public Dictionary<string, string> Actions { get; set; } = new();
    [JsonPropertyName("scope"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Scope { get; set; }
    [JsonPropertyName("familyIds"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public List<string>? FamilyIds { get; set; }
    [JsonPropertyName("groupIds"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public List<string>? GroupIds { get; set; }
    [JsonPropertyName("stageIds"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public List<string>? StageIds { get; set; }
    [JsonPropertyName("meta"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public Dictionary<string, WorkspaceGrantMeta>? Meta { get; set; }

    [JsonIgnore] public bool IsEmpty => Actions.Count == 0 && string.IsNullOrEmpty(Scope);
}

public sealed class WorkspaceAuditEntry
{
    [JsonPropertyName("at")] public DateTime At { get; set; }
    [JsonPropertyName("actorId")] public string ActorId { get; set; } = "";
    [JsonPropertyName("target")] public string Target { get; set; } = "";
    [JsonPropertyName("module")] public string Module { get; set; } = "";
    [JsonPropertyName("summary")] public string Summary { get; set; } = "";
    [JsonPropertyName("action"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Action { get; set; }
    [JsonPropertyName("key"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Key { get; set; }
    [JsonPropertyName("prev"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Prev { get; set; }
    [JsonPropertyName("next"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Next { get; set; }
    [JsonPropertyName("fam"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Fam { get; set; }
    [JsonPropertyName("scope"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Scope { get; set; }
    [JsonPropertyName("reason"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Reason { get; set; }
}

public sealed class WorkspaceTemplate
{
    [JsonPropertyName("id")] public string Id { get; set; } = "";
    [JsonPropertyName("name")] public string Name { get; set; } = "";
    [JsonPropertyName("role")] public string Role { get; set; } = "";
    [JsonPropertyName("familyId"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? FamilyId { get; set; }
    [JsonPropertyName("permissions")] public Dictionary<string, string> Permissions { get; set; } = new();
    [JsonPropertyName("description"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public string? Description { get; set; }
    [JsonPropertyName("createdBy")] public string CreatedBy { get; set; } = "";
    [JsonPropertyName("updatedAt")] public DateTime UpdatedAt { get; set; }
}

public sealed class WorkspacePolicy
{
    [JsonPropertyName("familyId")] public string FamilyId { get; set; } = "";
    [JsonPropertyName("allowedModules"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public List<string>? AllowedModules { get; set; }
    [JsonPropertyName("delegation")] public Dictionary<string, List<string>> Delegation { get; set; } = new();
    [JsonPropertyName("studentPermissionsEnabled")] public bool StudentPermissionsEnabled { get; set; }
    [JsonPropertyName("lockedDeny"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public List<string>? LockedDeny { get; set; }
}

public sealed class WorkspaceGrants
{
    [JsonPropertyName("version")] public int Version { get; set; } = 1;
    [JsonPropertyName("roles")] public Dictionary<string, Dictionary<string, WorkspaceModuleGrant>> Roles { get; set; } = new();
    [JsonPropertyName("users")] public Dictionary<string, Dictionary<string, WorkspaceModuleGrant>> Users { get; set; } = new();
    [JsonPropertyName("audit")] public List<WorkspaceAuditEntry> Audit { get; set; } = new();
    [JsonPropertyName("policies"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public Dictionary<string, WorkspacePolicy>? Policies { get; set; }
    [JsonPropertyName("templates"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public List<WorkspaceTemplate>? Templates { get; set; }
    [JsonPropertyName("templatesSeeded"), JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] public bool? TemplatesSeeded { get; set; }
}

public sealed class CustomRoleDto
{
    [JsonPropertyName("id")] public string Id { get; set; } = "";
    [JsonPropertyName("nameAr")] public string NameAr { get; set; } = "";
    [JsonPropertyName("nameEn")] public string NameEn { get; set; } = "";
    [JsonPropertyName("baseRole")] public string BaseRole { get; set; } = Roles.Servant;
    [JsonPropertyName("scopes")] public Dictionary<string, string> Scopes { get; set; } = new();
}

public sealed class CustomRoleSet
{
    [JsonPropertyName("roles")] public List<CustomRoleDto> Roles { get; set; } = new();
    [JsonPropertyName("assignments")] public Dictionary<string, string> Assignments { get; set; } = new();
}

/// <summary>Maintains the JSON documents that back the Flutter permission workspace and custom roles.</summary>
public sealed class PermissionWorkspaceStore
{
    public const string WorkspaceKey = "rbac.workspace";
    public const string CustomRolesKey = "rbac.custom_roles";

    private static readonly JsonSerializerOptions JsonOptions = CreateJsonOptions();
    private static readonly TimeSpan CacheTtl = TimeSpan.FromMinutes(5);
    private const string WorkspaceCacheKey = "rbac.workspace.v1";
    private const string CustomRolesCacheKey = "rbac.custom_roles.v1";
    private readonly IAppDbContext _db;
    private readonly IClock _clock;
    private readonly IMemoryCache _cache;
    private WorkspaceGrants? _workspace;
    private CustomRoleSet? _custom;

    public PermissionWorkspaceStore(IAppDbContext db, IClock clock, IMemoryCache cache) { _db = db; _clock = clock; _cache = cache; }

    public DateTime Now => PermissionTime.Utc(_clock.UtcNow);

    public static JsonSerializerOptions CreateJsonOptions()
    {
        var o = new JsonSerializerOptions(JsonSerializerDefaults.Web)
        {
            PropertyNameCaseInsensitive = true,
            DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
        };
        o.Converters.Add(new WorkspaceDateTimeConverter());
        return o;
    }

    private static T? Deserialize<T>(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return default;
        try { return JsonSerializer.Deserialize<T>(json, JsonOptions); }
        catch (JsonException) { return default; }
    }

    private static string Serialize<T>(T value) => JsonSerializer.Serialize(value, JsonOptions);

    private async Task<AppSetting?> RowAsync(string key, CancellationToken ct) =>
        await _db.AppSettings.FirstOrDefaultAsync(s => s.Key == key, ct);

    public async Task<WorkspaceGrants> GetAsync(bool seedTemplates = false, CancellationToken ct = default)
    {
        if (_workspace == null)
        {
            // The workspace document only changes through the permission endpoints, so a
            // short-lived shared cache avoids re-reading and re-parsing it on every request.
            // A fresh graph is always deserialized so one request can never mutate another's copy.
            if (_cache.TryGetValue<string>(WorkspaceCacheKey, out var cachedJson) && !string.IsNullOrWhiteSpace(cachedJson))
            {
                _workspace = Deserialize<WorkspaceGrants>(cachedJson) ?? new WorkspaceGrants();
            }
            else
            {
                var row = await RowAsync(WorkspaceKey, ct);
                if (row != null && !string.IsNullOrWhiteSpace(row.Json))
                {
                    _workspace = Deserialize<WorkspaceGrants>(row.Json) ?? new WorkspaceGrants();
                }
                else
                {
                    var imported = await ImportLegacyAsync(ct);
                    _workspace = imported;
                    if (imported.Users.Count > 0 || imported.Audit.Count > 0)
                    {
                        // Keep the migrated document durable so the canonical store really owns it.
                        await PersistAsync(imported, ct);
                    }
                }
                NormalizeWorkspace(_workspace);
                _cache.Set(WorkspaceCacheKey, Serialize(_workspace), CacheTtl);
            }
            NormalizeWorkspace(_workspace);
        }
        if (seedTemplates && _workspace.TemplatesSeeded != true)
        {
            SeedDefaultTemplates(_workspace);
            await PersistAsync(_workspace, ct);
        }
        return _workspace;
    }

    /// <summary>Reads cached workspace, or throws when it has not been loaded yet (used by rules helpers).</summary>
    public async Task<CustomRoleSet> GetCustomRolesAsync(CancellationToken ct = default)
    {
        if (_custom != null) return _custom;
        if (_cache.TryGetValue<string>(CustomRolesCacheKey, out var cachedJson) && !string.IsNullOrWhiteSpace(cachedJson))
        {
            _custom = Deserialize<CustomRoleSet>(cachedJson) ?? new CustomRoleSet();
            NormalizeCustomRoles(_custom);
            return _custom;
        }
        var row = await RowAsync(CustomRolesKey, ct);
        _custom = row == null ? new CustomRoleSet() : (Deserialize<CustomRoleSet>(row.Json) ?? new CustomRoleSet());
        NormalizeCustomRoles(_custom);
        _cache.Set(CustomRolesCacheKey, Serialize(_custom), CacheTtl);
        return _custom;
    }

    public async Task SaveWorkspaceAsync(WorkspaceGrants ws, CancellationToken ct = default)
    {
        NormalizeWorkspace(ws);
        _workspace = ws;
        await PersistAsync(ws, ct);
    }

    public async Task SaveCustomRolesAsync(CustomRoleSet set, CancellationToken ct = default)
    {
        NormalizeCustomRoles(set);
        _custom = set;
        await PersistAsync(set, CustomRolesKey, ct);
    }

    private async Task PersistAsync(WorkspaceGrants ws, CancellationToken ct)
    {
        ws.Version = 1;
        NormalizeWorkspace(ws);
        var row = await RowAsync(WorkspaceKey, ct);
        var json = Serialize(ws);
        if (row == null) _db.AppSettings.Add(new AppSetting { Key = WorkspaceKey, Json = json });
        else { row.Json = json; row.UpdatedAt = Now; }
        await _db.SaveChangesAsync(ct);
        _cache.Set(WorkspaceCacheKey, json, CacheTtl);
    }

    private async Task PersistAsync(CustomRoleSet set, string key, CancellationToken ct)
    {
        NormalizeCustomRoles(set);
        var row = await RowAsync(key, ct);
        var json = Serialize(set);
        if (row == null) _db.AppSettings.Add(new AppSetting { Key = key, Json = json });
        else { row.Json = json; row.UpdatedAt = Now; }
        await _db.SaveChangesAsync(ct);
        if (key == CustomRolesKey) _cache.Set(CustomRolesCacheKey, json, CacheTtl);
    }

    // ---------------------------------------------------------------- normalization

    public static void NormalizeWorkspace(WorkspaceGrants ws)
    {
        ws.Version = 1;
        ws.Roles ??= new();
        ws.Users ??= new();
        ws.Audit ??= new();
        NormalizeTable(ws.Roles);
        NormalizeTable(ws.Users);
        foreach (var e in ws.Roles.ToList()) if (e.Value.Count == 0) ws.Roles.Remove(e.Key);
        foreach (var e in ws.Users.ToList()) if (e.Value.Count == 0) ws.Users.Remove(e.Key);

        if (ws.Policies != null && ws.Policies.Count > 0)
        {
            var policies = new Dictionary<string, WorkspacePolicy>();
            foreach (var kv in ws.Policies)
            {
                var p = kv.Value ?? new WorkspacePolicy();
                var fid = string.IsNullOrWhiteSpace(p.FamilyId) ? kv.Key : p.FamilyId;
                p.FamilyId = fid;
                p.Delegation ??= new();
                foreach (var dk in p.Delegation.Keys.ToList())
                {
                    p.Delegation[dk] = (p.Delegation[dk] ?? new()).Where(x => !string.IsNullOrWhiteSpace(x)).Distinct().ToList();
                }
                p.AllowedModules = p.AllowedModules == null ? null : p.AllowedModules.Where(x => !string.IsNullOrWhiteSpace(x)).Distinct().ToList();
                p.LockedDeny = p.LockedDeny == null || p.LockedDeny.Count == 0 ? null : p.LockedDeny.Select(PermissionCatalog.Normalize).Where(x => x.Length > 0).Distinct().ToList();
                if (p.LockedDeny == null) p.LockedDeny = null;
                policies[fid] = p;
            }
            ws.Policies = policies;
        }
        else ws.Policies = null;

        if (ws.Templates != null && ws.Templates.Count > 0)
        {
            foreach (var t in ws.Templates)
            {
                t.Id ??= ""; t.Name ??= ""; t.Role ??= ""; t.CreatedBy ??= ""; t.Permissions ??= new();
                t.FamilyId = string.IsNullOrWhiteSpace(t.FamilyId) ? null : t.FamilyId;
                t.Description = string.IsNullOrWhiteSpace(t.Description) ? null : t.Description;
                foreach (var k in t.Permissions.Keys.ToList())
                {
                    if (string.IsNullOrWhiteSpace(t.Permissions[k])) t.Permissions.Remove(k);
                }
            }
        }
        else ws.Templates = null;

        if (ws.Audit.Count > 0)
        {
            ws.Audit = ws.Audit.Select((a, i) => (a, i)).OrderByDescending(x => x.a.At).ThenBy(x => x.i).Select(x => x.a).Take(500).ToList();
        }
        foreach (var a in ws.Audit)
        {
            a.ActorId ??= ""; a.Target ??= ""; a.Module ??= ""; a.Summary ??= "";
            a.Action = Blank(a.Action); a.Key = Blank(a.Key); a.Prev = Blank(a.Prev); a.Next = Blank(a.Next);
            a.Fam = Blank(a.Fam); a.Scope = Blank(a.Scope); a.Reason = Blank(a.Reason);
        }
        if (ws.TemplatesSeeded == true) ws.TemplatesSeeded = true; else ws.TemplatesSeeded = null;
        // Policies key should be familyId (already ensured above).
    }

    private static void NormalizeTable(Dictionary<string, Dictionary<string, WorkspaceModuleGrant>> table)
    {
        foreach (var (owner, mods) in table.ToList())
        {
            if (mods == null) { table.Remove(owner); continue; }
            foreach (var (module, g) in mods.ToList())
            {
                if (g == null) { mods.Remove(module); continue; }
                g.Actions ??= new();
                foreach (var ak in g.Actions.Keys.ToList())
                {
                    if (g.Actions[ak] is not ("allow" or "deny")) g.Actions.Remove(ak);
                }
                // A view allow that was auto-added for a non-view allow disappears with the last allow.
                if (g.Actions.GetValueOrDefault("view") == "allow"
                    && !g.Actions.Any(a => a.Key != "view" && a.Value == "allow")
                    && g.Meta?.GetValueOrDefault("view")?.Tpl == "_auto")
                {
                    g.Actions.Remove("view");
                    g.Meta?.Remove("view");
                }
                g.Scope = Blank(g.Scope);
                if (g.Scope == "none") g.Scope = null;
                if (g.Scope is not null and not ("self" or "classes" or "family" or "church" or "all")) g.Scope = null;
                g.FamilyIds = CleanList(g.FamilyIds);
                g.GroupIds = CleanList(g.GroupIds);
                g.StageIds = CleanList(g.StageIds);
                if (g.Meta != null)
                {
                    foreach (var mk in g.Meta.Keys.ToList())
                    {
                        var m = g.Meta[mk];
                        if (m == null) { g.Meta.Remove(mk); continue; }
                        m.By ??= "";
                        m.Role = Blank(m.Role);
                        m.Tpl = Blank(m.Tpl);
                        if (m.Locked != true) m.Locked = null;
                        m.At = PermissionTime.Utc(m.At);
                        if (m.Exp.HasValue) m.Exp = PermissionTime.Utc(m.Exp.Value);
                    }
                    if (g.Meta.Count == 0) g.Meta = null;
                }
                if (g.IsEmpty && g.GroupIds == null && g.StageIds == null && g.FamilyIds == null) mods.Remove(module);
            }
        }
    }

    private static List<string>? CleanList(List<string>? list)
    {
        if (list == null) return null;
        var clean = list.Where(x => !string.IsNullOrWhiteSpace(x)).Distinct().ToList();
        return clean.Count == 0 ? null : clean;
    }

    private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s;

    public static void NormalizeCustomRoles(CustomRoleSet set)
    {
        set.Roles ??= new();
        set.Assignments ??= new();
        var roles = new List<CustomRoleDto>();
        var seen = new HashSet<string>(StringComparer.Ordinal);
        foreach (var r in set.Roles)
        {
            if (r == null || string.IsNullOrWhiteSpace(r.Id) || !seen.Add(r.Id)) continue;
            r.NameAr = string.IsNullOrWhiteSpace(r.NameAr) ? r.Id : r.NameAr;
            r.NameEn = string.IsNullOrWhiteSpace(r.NameEn) ? r.Id : r.NameEn;
            r.BaseRole = r.BaseRole is Roles.Servant or Roles.AssistantSecretary or Roles.Secretary ? r.BaseRole : Roles.Servant;
            r.Scopes ??= new();
            var scopes = new Dictionary<string, string>();
            foreach (var kv in r.Scopes)
            {
                if (CustomRoles.PermissionNames.Contains(kv.Key) && CustomRoles.ScopeNames.Contains(kv.Value)) scopes[kv.Key] = kv.Value;
            }
            r.Scopes = scopes;
            roles.Add(r);
        }
        set.Roles = roles;
        var ids = roles.Select(r => r.Id).ToHashSet(StringComparer.Ordinal);
        var assignments = new Dictionary<string, string>();
        foreach (var kv in set.Assignments)
        {
            if (!string.IsNullOrWhiteSpace(kv.Key) && ids.Contains(kv.Value)) assignments[kv.Key] = kv.Value;
        }
        set.Assignments = assignments;
    }

    // ---------------------------------------------------------------- seeding / migration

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
                Permissions = Allow(PermissionCatalog.All.Where(p => p.Module == "self").Select(p => p.Key)),
                CreatedBy = "system",
                UpdatedAt = t,
            },
        };
    }

    private void SeedDefaultTemplates(WorkspaceGrants ws)
    {
        var list = ws.Templates ?? new List<WorkspaceTemplate>();
        var existing = list.Select(x => x.Id).ToHashSet(StringComparer.Ordinal);
        foreach (var t in DefaultTemplates(Now)) if (!existing.Contains(t.Id)) list.Add(t);
        ws.Templates = list.Count == 0 ? null : list;
        ws.TemplatesSeeded = true;
    }

    private async Task<WorkspaceGrants> ImportLegacyAsync(CancellationToken ct)
    {
        var ws = new WorkspaceGrants();
        var now = Now;
        var rows = await _db.PermissionGrants.AsNoTracking().OrderBy(g => g.CreatedAt).ToListAsync(ct);
        if (rows.Count == 0) return ws;
        var userIds = rows.Select(r => r.UserId).Distinct().ToList();
        var roles = await _db.Users.AsNoTracking().Where(u => userIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.Role, ct);
        var userFams = new Dictionary<Guid, HashSet<Guid>>();
        foreach (var m in await _db.FamilyMembers.AsNoTracking().Where(m => userIds.Contains(m.UserId)).Select(m => new { m.UserId, m.FamilyId }).ToListAsync(ct))
        {
            if (!userFams.TryGetValue(m.UserId, out var set)) { set = new(); userFams[m.UserId] = set; }
            set.Add(m.FamilyId);
        }
        foreach (var r in rows)
        {
            if (r.ExpiresAt.HasValue && PermissionTime.Utc(r.ExpiresAt.Value) <= now) continue;
            var norm = PermissionCatalog.Normalize(r.Key);
            var def = PermissionCatalog.Find(norm);
            if (def == null) continue;
            var uid = r.UserId.ToString();
            if (!ws.Users.TryGetValue(uid, out var mods)) { mods = new(); ws.Users[uid] = mods; }
            if (!mods.TryGetValue(def.Module, out var mg)) { mg = new WorkspaceModuleGrant(); mods[def.Module] = mg; }
            mg.Actions[def.Action] = r.Allow ? "allow" : "deny";
            var meta = mg.Meta ??= new();
            meta[def.Action] = new WorkspaceGrantMeta
            {
                By = r.GrantedBy.ToString(),
                Role = roles.GetValueOrDefault(r.GrantedBy),
                At = PermissionTime.Utc(r.CreatedAt),
                Exp = r.ExpiresAt.HasValue ? PermissionTime.Utc(r.ExpiresAt.Value) : null,
            };
            if (r.FamilyId.HasValue)
            {
                // Legacy family-scoped grants targeted one family; expose it as extra reach when it is not the user's own family.
                var fams = userFams.GetValueOrDefault(r.UserId) ?? new();
                if (!fams.Contains(r.FamilyId.Value))
                {
                    mg.Scope ??= "family";
                    mg.FamilyIds ??= new();
                    if (!mg.FamilyIds.Contains(r.FamilyId.Value.ToString())) mg.FamilyIds.Add(r.FamilyId.Value.ToString());
                }
            }
        }
        return ws;
    }
}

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
