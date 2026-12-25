using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Access;

/// <summary>Outcome of one rule in the permission evaluation chain.</summary>
public enum Decision { Allow, Deny, Next }

/// <summary>Normalized allow/deny effect stored in workspace grants.</summary>
public enum Effect { Allow, Deny }

/// <summary>Everything the permission rules need after scope, workspace and delegation were resolved.</summary>
public sealed record PermissionContext(
    Guid UserId,
    string Role,
    PermissionDef Def,
    Guid? FamilyId,
    WorkspaceGrants Workspace,
    CustomRoleDto? CustomRole,
    Effect? UserEffect,
    Effect? RoleEffect,
    Effect? UserViewEffect,
    Effect? RoleViewEffect,
    bool IsStudent,
    bool IsDelegated,
    IReadOnlySet<Guid> Families,
    IReadOnlySet<Guid> ExtraFamilyReach,
    Guid? PolicyFamily);

/// <summary>One ordered predicate of the permission evaluation chain.</summary>
public interface IPermissionRule
{
    Decision Evaluate(PermissionContext context);
}
