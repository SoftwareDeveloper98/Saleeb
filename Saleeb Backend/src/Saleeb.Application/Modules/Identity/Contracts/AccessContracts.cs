namespace Saleeb.Application.Modules.Identity.Contracts;

/// <summary>Caller identity and the resolved family/group scope for the current request.</summary>
public interface ICurrentScope
{
    Guid UserId { get; }
    string Role { get; }
    Task<UserScope> ScopeAsync(CancellationToken ct = default);
    /// <summary>Throws 404 (not 403) when the family is outside the caller's scope, so existence is not leaked.</summary>
    Task EnsureFamilyAsync(Guid familyId, CancellationToken ct = default);
}

/// <summary>Evaluates whether the caller holds a permission key, including delegation and family policy rules.</summary>
public interface IPermissionEvaluator
{
    Task<bool> CanPermitAsync(string key, Guid? familyId, CancellationToken ct = default);
    Task RequirePermissionAsync(string key, Guid? familyId, CancellationToken ct = default);
    /// <summary>For a student caller, throws 403 when the Admin switched off this own-account ability (`self.*`); no-op for staff.</summary>
    Task RequireStudentAbilityAsync(string key, CancellationToken ct = default);
}

/// <summary>Student and group reach derived from the caller's scope.</summary>
public interface IStudentScope
{
    /// <summary>Group ids the caller may act in for the given family.</summary>
    Task<IQueryable<Guid>> GroupIdsInScopeAsync(Guid? familyId, CancellationToken ct = default);
    /// <summary>Student ids in the caller's scope (admin: all; secretary: family; assistant/servant: assigned groups; student: self).</summary>
    Task<IQueryable<Guid>> StudentIdsInScopeAsync(Guid? familyId, CancellationToken ct = default);
    Task EnsureStudentAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default);
}

/// <summary>Custom role document access needed by other modules.</summary>
public interface ICustomRoleStore
{
    Task<CustomRoleSet> GetCustomRolesAsync(CancellationToken ct = default, bool freshFromDatabase = false);
    Task SaveCustomRolesAsync(CustomRoleSet set, CancellationToken ct = default);
}
