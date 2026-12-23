using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IOrgFamiliesService
{
    Task<PagedResult<FamilyDto>> ListFamilies(PageQuery p, CancellationToken ct);
    Task<FamilyDto> GetFamily(Guid familyId, CancellationToken ct);
    Task<ApiResult> CreateFamily(FamilyWrite w, CancellationToken ct);
    Task<FamilyDto> UpdateFamily(Guid familyId, FamilyWrite w, CancellationToken ct);
    Task<ApiResult> DeleteFamily(Guid familyId, CancellationToken ct);
    Task<ApiResult> AddFamilyMember(Guid familyId, FamilyMemberRequest r, CancellationToken ct);
    Task<ApiResult> RemoveFamilyMember(Guid familyId, Guid userId, CancellationToken ct);
    Task<ApiResult> MoveFamilyMember(Guid familyId, Guid userId, MoveMemberRequest r, CancellationToken ct);
}

public sealed class OrgFamiliesService : ServiceBase, IOrgFamiliesService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;

    public OrgFamiliesService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }



    public async Task<PagedResult<FamilyDto>> ListFamilies(PageQuery p, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var q = _db.Families.AsQueryable();
        if (!s.IsAdmin) { var ids = s.FamilyIds; q = q.Where(f => ids.Contains(f.Id)); }
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(f => EF.Functions.Like(f.Name, Text.Like(p.Q!), "\\") || (f.NameEn != null && EF.Functions.Like(f.NameEn, Text.Like(p.Q!), "\\")));
        q = q.OrderByKey(p, FamSort, "name");
        return await q.ToPagedAsync(p, f => new FamilyDto(f.Id, f.Name, f.Description ?? "", f.Tagline ?? "", f.Logo, f.Enabled, null, f.NameEn, f.DescriptionEn, f.TaglineEn), ct);
    }


    public async Task<FamilyDto> GetFamily(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var f = await _db.Families.FirstAsync(x => x.Id == familyId, ct);
        return new FamilyDto(f.Id, f.Name, f.Description ?? "", f.Tagline ?? "", f.Logo, f.Enabled, await StatsAsync(familyId, ct), f.NameEn, f.DescriptionEn, f.TaglineEn);
    }


    public async Task<ApiResult> CreateFamily(FamilyWrite w, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("families.create", null, ct);
        var f = new Family { Name = w.Name.Trim(), NameEn = Clean(w.NameEn), Description = w.Description, DescriptionEn = w.DescriptionEn, Tagline = w.Tagline, TaglineEn = w.TaglineEn, Logo = w.Logo, Enabled = w.Enabled, CreatedBy = _a.UserId };
        _db.Families.Add(f);
        _db.AttendancePolicies.Add(new AttendancePolicy { FamilyId = f.Id });
        Audit("family.create", f.Id);
        await _db.SaveChangesAsync(ct);
        return Created($"/api/v1/families/{f.Id}", new FamilyDto(f.Id, f.Name, f.Description ?? "", f.Tagline ?? "", f.Logo, f.Enabled, null, f.NameEn, f.DescriptionEn, f.TaglineEn));
    }

    private static string? Clean(string? v) => string.IsNullOrWhiteSpace(v) ? null : v.Trim();


    public async Task<FamilyDto> UpdateFamily(Guid familyId, FamilyWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync("families.edit", familyId, ct);
        var f = await _db.Families.FirstAsync(x => x.Id == familyId, ct);
        f.Name = w.Name.Trim(); f.Description = w.Description; f.Tagline = w.Tagline; f.Logo = w.Logo; f.Enabled = w.Enabled; f.UpdatedBy = _a.UserId;
        if (w.NameEn != null) f.NameEn = Clean(w.NameEn);
        if (w.DescriptionEn != null) f.DescriptionEn = w.DescriptionEn;
        if (w.TaglineEn != null) f.TaglineEn = w.TaglineEn;
        Audit("family.update", f.Id);
        await _db.SaveChangesAsync(ct);
        return new FamilyDto(f.Id, f.Name, f.Description ?? "", f.Tagline ?? "", f.Logo, f.Enabled, null, f.NameEn, f.DescriptionEn, f.TaglineEn);
    }


    public async Task<ApiResult> DeleteFamily(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync("families.delete", familyId, ct);
        if (await _db.Stages.AnyAsync(s => s.FamilyId == familyId, ct) || await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId, ct)) throw ApiException.Conflict("The family still has stages or members.", "family_not_empty");
        var f = await _db.Families.FirstAsync(x => x.Id == familyId, ct);
        f.IsDeleted = true; Audit("family.delete", familyId);
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    public async Task<ApiResult> AddFamilyMember(Guid familyId, FamilyMemberRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync("families.manage_members", familyId, ct);
        if (r.Role == Roles.Admin || !Roles.All.Contains(r.Role)) throw ApiException.Validation("role", "Invalid role.");
        if (r.Role == Roles.Secretary && _a.Role != Roles.Admin) throw ApiException.Forbidden("Only the system administrator may appoint a family secretary.");
        var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == r.UserId, ct) ?? throw ApiException.NotFound("User");
        if (u.Role != r.Role) throw ApiException.Validation("role", "Role does not match the user's role.");
        if (Roles.Rank(r.Role) >= Roles.Rank(_a.Role) && _a.Role != Roles.Admin) throw ApiException.Forbidden("You cannot add users of your own or a higher role.");
        if (await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId && m.UserId == r.UserId, ct)) throw ApiException.Conflict("The user is already a member.");
        if (r.Role == Roles.Secretary && await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Secretary, ct)) throw ApiException.Conflict("This family already has a secretary.", "family_secretary_exists");
        _db.FamilyMembers.Add(new FamilyMember { FamilyId = familyId, UserId = r.UserId, RoleInFamily = r.Role, CreatedBy = _a.UserId });
        Audit("family.member.add", familyId, r.UserId.ToString());
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    public async Task<ApiResult> RemoveFamilyMember(Guid familyId, Guid userId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync("families.manage_members", familyId, ct);
        var m = await _db.FamilyMembers.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.UserId == userId, ct) ?? throw ApiException.NotFound("Member");
        if (Roles.Rank(m.RoleInFamily) >= Roles.Rank(_a.Role) && _a.Role != Roles.Admin) throw ApiException.Forbidden("You cannot remove users of your own or a higher role.");
        await EndAssignments(familyId, userId, ct);
        m.IsDeleted = true;
        Audit("family.member.remove", familyId, userId.ToString());
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    public async Task<ApiResult> MoveFamilyMember(Guid familyId, Guid userId, MoveMemberRequest r, CancellationToken ct)
    {
        if (r.ToFamilyId == familyId) throw ApiException.Validation("toFamilyId", "The target family is the current one.");
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.EnsureFamilyAsync(r.ToFamilyId, ct);
        await _a.RequirePermissionAsync("families.manage_members", familyId, ct);
        await _a.RequirePermissionAsync("families.manage_members", r.ToFamilyId, ct);
        var m = await _db.FamilyMembers.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.UserId == userId, ct) ?? throw ApiException.NotFound("Member");
        if (Roles.Rank(m.RoleInFamily) >= Roles.Rank(_a.Role) && _a.Role != Roles.Admin) throw ApiException.Forbidden("You cannot move users of your own or a higher role.");
        if (m.RoleInFamily == Roles.Secretary && _a.Role != Roles.Admin) throw ApiException.Forbidden("Only the system administrator may move a family secretary.");
        if (m.RoleInFamily == Roles.Secretary && await _db.FamilyMembers.AnyAsync(x => x.FamilyId == r.ToFamilyId && x.RoleInFamily == Roles.Secretary, ct)) throw ApiException.Conflict("The target family already has a secretary.", "family_secretary_exists");
        if (await _db.FamilyMembers.AnyAsync(x => x.FamilyId == r.ToFamilyId && x.UserId == userId, ct)) throw ApiException.Conflict("The user is already a member of the target family.");
        await EndAssignments(familyId, userId, ct);
        m.IsDeleted = true;
        _db.FamilyMembers.Add(new FamilyMember { FamilyId = r.ToFamilyId, UserId = userId, RoleInFamily = m.RoleInFamily });
        Audit("family.member.move", familyId, userId + "->" + r.ToFamilyId);
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    private async Task EndAssignments(Guid familyId, Guid userId, CancellationToken ct)
    {
        var now = DateTime.UtcNow;
        var groupIds = _db.Groups.Where(g => g.FamilyId == familyId).Select(g => g.Id);
        await _db.GroupAssignments.Where(a => a.UserId == userId && a.To == null && groupIds.Contains(a.GroupId)).ExecuteUpdateAsync(x => x.SetProperty(a => a.To, now), ct);
    }


    private static readonly Dictionary<string, System.Linq.Expressions.Expression<Func<Family, object?>>> FamSort = new() { ["name"] = f => f.Name, ["createdAt"] = f => f.CreatedAt };



    private async Task<FamilyStatsDto> StatsAsync(Guid familyId, CancellationToken ct)
    {
        var byRole = await _db.FamilyMembers.Where(m => m.FamilyId == familyId && _db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).GroupBy(m => m.RoleInFamily).Select(g => new { g.Key, N = g.Count() }).ToListAsync(ct);
        int N(string r) => byRole.FirstOrDefault(x => x.Key == r)?.N ?? 0;
        var classes = await _db.Groups.CountAsync(g => g.FamilyId == familyId, ct);
        var points = await _db.PointsTransactions.Where(t => t.FamilyId == familyId).SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var recs = _db.AttendanceRecords.Where(r => _db.AttendanceSessions.Any(s => s.Id == r.SessionId && s.FamilyId == familyId));
        var total = await recs.CountAsync(ct);
        var present = await recs.CountAsync(r => r.Status == "present" || r.Status == "late", ct);
        return new FamilyStatsDto(N(Roles.Secretary), N(Roles.AssistantSecretary), N(Roles.Servant), N(Roles.Student), classes, points, total == 0 ? null : (double)present / total);
    }



    private void Audit(string action, Guid id, string? detail = null) => _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = action, Entity = action.Split('.')[0], EntityId = id.ToString(), Detail = detail });
}
