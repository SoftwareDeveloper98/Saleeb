using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Permissions;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Access;

/// <summary>Students only hold their own-account abilities; a per-student grant wins over the student role rule.</summary>
public sealed class StudentPermissionRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (!c.IsStudent) return Decision.Next;
        if (!c.Def.StudentDefault) return Decision.Deny;
        if (c.UserEffect != null) return c.UserEffect == Effect.Allow ? Decision.Allow : Decision.Deny;
        return c.RoleEffect == Effect.Deny ? Decision.Deny : Decision.Allow;
    }
}

/// <summary>Staff must belong to the requested family (or have explicit extra family reach from a workspace grant).</summary>
public sealed class FamilyReachRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (c.IsStudent || !c.FamilyId.HasValue) return Decision.Next;
        if (!c.Families.Contains(c.FamilyId.Value) && !c.ExtraFamilyReach.Contains(c.FamilyId.Value))
            return Decision.Deny;
        return Decision.Next;
    }
}

/// <summary>Family policy can close whole modules (except permissions) or lock specific permissions.</summary>
public sealed class FamilyPolicyRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (c.IsStudent) return Decision.Next;
        return PermissionEvaluator.PolicyBlocks(c.Workspace, c.PolicyFamily, c.Def.Module, c.Def.Action)
            ? Decision.Deny
            : Decision.Next;
    }
}

/// <summary>A deny on the module's view gate closes the whole module for that user or role.</summary>
public sealed class ViewGateDenyRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (c.IsStudent) return Decision.Next;
        return c.UserViewEffect == Effect.Deny || c.RoleViewEffect == Effect.Deny ? Decision.Deny : Decision.Next;
    }
}

/// <summary>An explicit user deny wins over everything after the view gate.</summary>
public sealed class UserDenyRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c) =>
        !c.IsStudent && c.UserEffect == Effect.Deny ? Decision.Deny : Decision.Next;
}

/// <summary>A role deny wins unless an explicit, non-delegated user allow is present.</summary>
public sealed class RoleDenyRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (c.IsStudent) return Decision.Next;
        return c.RoleEffect == Effect.Deny &&
               !(c.UserEffect == Effect.Allow && !c.IsDelegated)
            ? Decision.Deny
            : Decision.Next;
    }
}

/// <summary>Explicit user or role allows still require the permission to apply to the caller's role.</summary>
public sealed class ExplicitAllowRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (c.IsStudent) return Decision.Next;
        var applies = c.Def.AppliesTo(c.Role);
        if (c.UserEffect == Effect.Allow) return applies ? Decision.Allow : Decision.Deny;
        if (c.RoleEffect == Effect.Allow) return applies ? Decision.Allow : Decision.Deny;
        return Decision.Next;
    }
}

/// <summary>Shipped role defaults, narrowed by the module gate of an assigned custom role.</summary>
public sealed class RoleDefaultRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c)
    {
        if (c.IsStudent) return Decision.Next;
        return PermissionEvaluator.DefaultAllows(c.Def, c.Role, c.CustomRole) ? Decision.Allow : Decision.Deny;
    }
}
