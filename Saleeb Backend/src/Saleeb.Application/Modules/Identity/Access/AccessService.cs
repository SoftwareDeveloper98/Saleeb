using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity.Access;

/// <summary>
/// Facade preserving the <see cref="IAccessService"/> contract used across modules while delegating scope
/// resolution, permission evaluation and student/group reach to their focused components.
/// </summary>
public sealed class AccessService : IAccessService
{
    private readonly ICurrentScope _scope;
    private readonly IPermissionEvaluator _evaluator;
    private readonly IStudentScope _students;

    public AccessService(ICurrentScope scope, IPermissionEvaluator evaluator, IStudentScope students)
    {
        _scope = scope;
        _evaluator = evaluator;
        _students = students;
    }

    public Guid UserId => _scope.UserId;
    public string Role => _scope.Role;

    public Task<UserScope> ScopeAsync(CancellationToken ct = default) => _scope.ScopeAsync(ct);
    public Task EnsureFamilyAsync(Guid familyId, CancellationToken ct = default) => _scope.EnsureFamilyAsync(familyId, ct);
    public Task<bool> CanPermitAsync(string key, Guid? familyId, CancellationToken ct = default) => _evaluator.CanPermitAsync(key, familyId, ct);
    public Task RequirePermissionAsync(string key, Guid? familyId, CancellationToken ct = default) => _evaluator.RequirePermissionAsync(key, familyId, ct);
    public Task RequireStudentAbilityAsync(string key, CancellationToken ct = default) => _evaluator.RequireStudentAbilityAsync(key, ct);
    public Task<IQueryable<Guid>> GroupIdsInScopeAsync(Guid? familyId, CancellationToken ct = default) => _students.GroupIdsInScopeAsync(familyId, ct);
    public Task<IQueryable<Guid>> StudentIdsInScopeAsync(Guid? familyId, CancellationToken ct = default) => _students.StudentIdsInScopeAsync(familyId, ct);
    public Task EnsureStudentAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default) => _students.EnsureStudentAsync(studentId, familyId, ct);
}
