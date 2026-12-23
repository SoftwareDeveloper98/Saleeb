using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IStudentsService
{
    Task<PagedResult<StudentRowDto>> List(PageQuery p, Guid? familyId, Guid? groupId, CancellationToken ct);
    Task<StudentDetailDto> Get(Guid id, CancellationToken ct);
}

public sealed class StudentsService : ServiceBase, IStudentsService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;

    public StudentsService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }

    private static readonly Dictionary<string, System.Linq.Expressions.Expression<Func<User, object?>>> Sort = new() { ["name"] = u => u.FullName, ["joinedAt"] = u => u.JoinedAt };

    public async Task<PagedResult<StudentRowDto>> List(PageQuery p, Guid? familyId, Guid? groupId, CancellationToken ct)
    {
        if ((await _a.ScopeAsync(ct)).IsStudent) throw ApiException.Forbidden();
        if (familyId.HasValue) await _a.EnsureFamilyAsync(familyId.Value, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var q = _db.Users.AsNoTracking().Where(u => ids.Contains(u.Id) && u.Role == Roles.Student && u.Status == "active");
        var now = DateTime.UtcNow;
        if (groupId.HasValue)
        {
            var allowed = await _a.GroupIdsInScopeAsync(familyId, ct);
            if (!await allowed.AnyAsync(g => g == groupId, ct)) throw ApiException.NotFound("Group");
            q = q.Where(u => _db.GroupAssignments.Any(a => a.UserId == u.Id && a.GroupId == groupId && (a.To == null || a.To > now)));
        }
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(u => EF.Functions.Like(u.FullName, Text.Like(p.Q!), "\\"));
        q = q.OrderByKey(p, Sort, "name");
        return await q.ToPagedAsync(p, u => new StudentRowDto(u.Id, u.DisplayName ?? u.FullName,
            _db.GroupAssignments.Where(a => a.UserId == u.Id && a.To == null).Join(_db.Groups, a => a.GroupId, g => g.Id, (a, g) => g).Join(_db.Stages, g => g.StageId, s => s.Id, (g, s) => s.Name).FirstOrDefault() ?? "",
            _db.GroupAssignments.Where(a => a.UserId == u.Id && a.To == null).Join(_db.Groups, a => a.GroupId, g => g.Id, (a, g) => g.Name).FirstOrDefault() ?? "",
            _db.PointsTransactions.Where(t => t.StudentId == u.Id).Sum(t => (int?)t.Amount) ?? 0, u.Avatar,
            _db.GroupAssignments.Where(a => a.UserId == u.Id && a.To == null).Join(_db.Groups, a => a.GroupId, g => g.Id, (a, g) => g).Join(_db.Stages, g => g.StageId, s => s.Id, (g, s) => s.NameEn).FirstOrDefault(),
            _db.GroupAssignments.Where(a => a.UserId == u.Id && a.To == null).Join(_db.Groups, a => a.GroupId, g => g.Id, (a, g) => g.NameEn).FirstOrDefault()), ct);
    }

    public async Task<StudentDetailDto> Get(Guid id, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent && id != s.UserId) throw ApiException.NotFound("Student");
        if (!s.IsStudent) await _a.EnsureStudentAsync(id, null, ct);
        var u = await _db.Users.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id && x.Role == Roles.Student, ct) ?? throw ApiException.NotFound("Student");
        var fam = await _db.FamilyMembers.Where(m => m.UserId == id).Select(m => m.FamilyId).FirstOrDefaultAsync(ct);
        var famInfo = await _db.Families.Where(f => f.Id == fam).Select(f => new { f.Name, f.NameEn }).FirstOrDefaultAsync(ct);
        var famName = famInfo?.Name ?? "";
        var g = await _db.GroupAssignments.Where(a => a.UserId == id && a.To == null).Join(_db.Groups, a => a.GroupId, gg => gg.Id, (a, gg) => gg).FirstOrDefaultAsync(ct);
        var stage = g == null ? null : await _db.Stages.Where(x => x.Id == g.StageId).Select(x => new { x.Name, x.NameEn }).FirstOrDefaultAsync(ct);
        var stageName = stage?.Name ?? "";
        var bal = await _db.PointsTransactions.Where(t => t.StudentId == id).SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var present = await _db.AttendanceRecords.CountAsync(r => r.StudentId == id && (r.Status == "present" || r.Status == "late"), ct);
        var absent = await _db.AttendanceRecords.CountAsync(r => r.StudentId == id && (r.Status == "absent"), ct);
        var can = !s.IsStudent && await _a.CanPermitAsync("gamification.points_distribute", fam, ct);
        string? En(string? v) => string.IsNullOrWhiteSpace(v) ? null : v;
        return new StudentDetailDto(new StudentRowDto(u.Id, u.DisplayName ?? u.FullName, stageName, g?.Name ?? "", bal, u.Avatar, En(stage?.NameEn), En(g?.NameEn)), famName, u.BirthDate, present, absent, can, En(famInfo?.NameEn));
    }
}
