using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Access;

/// <summary>Derives the groups and students the caller may act on inside a family.</summary>
public sealed class StudentScopeService : IStudentScope
{
    private readonly IIdentityDbContext _db;
    private readonly ICurrentScope _scope;
    private readonly IClock _clock;

    public StudentScopeService(IIdentityDbContext db, ICurrentScope scope, IClock clock)
    {
        _db = db;
        _scope = scope;
        _clock = clock;
    }

    public async Task<IQueryable<Guid>> GroupIdsInScopeAsync(Guid? familyId, CancellationToken ct = default)
    {
        var s = await _scope.ScopeAsync(ct);
        IQueryable<Group> g = _db.Groups;
        if (familyId.HasValue) g = g.Where(x => x.FamilyId == familyId.Value);
        if (s.IsAdmin) return g.Select(x => x.Id);
        if (s.Role == Roles.Secretary) { var fams = s.FamilyIds; return g.Where(x => fams.Contains(x.FamilyId)).Select(x => x.Id); }
        var gids = s.GroupIds; return g.Where(x => gids.Contains(x.Id)).Select(x => x.Id);
    }

    public async Task<IQueryable<Guid>> StudentIdsInScopeAsync(Guid? familyId, CancellationToken ct = default)
    {
        var s = await _scope.ScopeAsync(ct);
        if (s.IsStudent) { var me = s.UserId; return _db.Users.Where(u => u.Id == me).Select(u => u.Id); }
        var groups = await GroupIdsInScopeAsync(familyId, ct);
        var now = _clock.UtcNow;
        return _db.GroupAssignments.Where(a => a.AssignmentRole == "student" && (a.To == null || a.To > now) && groups.Contains(a.GroupId) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId).Distinct();
    }

    public async Task EnsureStudentAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default)
    {
        var ids = await StudentIdsInScopeAsync(familyId, ct);
        if (!await ids.AnyAsync(i => i == studentId, ct)) throw ApiException.NotFound("Student");
    }
}
