using System.Text.Json.Serialization;

namespace Saleeb.Application.Modules.Identity.Contracts;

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
