using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Modules.Identity.Contracts;

public sealed record PermissionDto(string Key, string Module, string Action, bool Sensitive, bool Delegatable, bool RequiresApproval, string[] ApplicableRoles, string[] Scopes, string Category = "others", bool Active = true);

public sealed record GrantDto(string Key, string Effect, Guid? FamilyId, DateTime? ExpiresAt, Guid GrantedBy);

/// <summary>One requested change on the legacy delegation endpoint. Accepts either `effect` (+ optional expiry) or the older `allow` boolean.</summary>
public sealed record GrantItem
{
    [Required] public string Key { get; init; } = "";
    public string? Effect { get; init; }
    public DateTime? ExpiresAt { get; init; }
    public bool? Allow { get; init; }
}

public sealed record SetGrantsRequest
{
    public Guid? FamilyId { get; init; }
    [Required] public List<GrantItem> Grants { get; init; } = new();
}

public sealed record AssignCustomRoleRequest
{
    public string? CustomRoleId { get; init; }
}
