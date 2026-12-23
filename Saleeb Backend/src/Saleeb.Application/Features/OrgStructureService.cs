using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IOrgStructureService
{
    Task<List<StageDto>> Stages(Guid familyId, CancellationToken ct);
    Task<ApiResult> CreateStage(Guid familyId, StageWrite w, CancellationToken ct);
    Task<StageDto> UpdateStage(Guid familyId, Guid stageId, StageWrite w, CancellationToken ct);
    Task<ApiResult> DeleteStage(Guid familyId, Guid stageId, CancellationToken ct);
    Task<PagedResult<GroupDto>> Groups(Guid familyId, PageQuery p, Guid? stageId, CancellationToken ct);
    Task<ApiResult> CreateGroup(Guid familyId, GroupWrite w, CancellationToken ct);
    Task<GroupDto> UpdateGroup(Guid familyId, Guid groupId, GroupWrite w, CancellationToken ct);
    Task<ApiResult> DeleteGroup(Guid familyId, Guid groupId, CancellationToken ct);
    Task<StageDto> SetStageStatus(Guid familyId, Guid stageId, string status, CancellationToken ct);
    Task<GroupDto> SetGroupStatus(Guid familyId, Guid groupId, string status, CancellationToken ct);
}

public sealed class OrgStructureService : ServiceBase, IOrgStructureService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;

    public OrgStructureService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }



    public async Task<List<StageDto>> Stages(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        return await _db.Stages.Where(s => s.FamilyId == familyId).OrderBy(s => s.Order).ThenBy(s => s.Name).Select(s => new StageDto(s.Id, s.FamilyId, s.Name, s.Order, s.Status, s.NameEn)).ToListAsync(ct);
    }


    public async Task<ApiResult> CreateStage(Guid familyId, StageWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_stages", familyId, ct);
        var s = new Stage { FamilyId = familyId, Name = w.Name.Trim(), NameEn = string.IsNullOrWhiteSpace(w.NameEn) ? null : w.NameEn.Trim(), Order = w.Order, CreatedBy = _a.UserId };
        _db.Stages.Add(s); Audit("stage.create", s.Id); await _db.SaveChangesAsync(ct);
        return Created($"api/v1/families/{familyId}/stages/{s.Id}", new StageDto(s.Id, s.FamilyId, s.Name, s.Order, s.Status, s.NameEn));
    }


    public async Task<StageDto> UpdateStage(Guid familyId, Guid stageId, StageWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_stages", familyId, ct);
        var s = await _db.Stages.FirstOrDefaultAsync(x => x.Id == stageId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Stage");
        s.Name = w.Name.Trim(); s.Order = w.Order; if (w.NameEn != null) s.NameEn = string.IsNullOrWhiteSpace(w.NameEn) ? null : w.NameEn.Trim(); Audit("stage.update", s.Id); await _db.SaveChangesAsync(ct);
        return new StageDto(s.Id, s.FamilyId, s.Name, s.Order, s.Status, s.NameEn);
    }


    public async Task<ApiResult> DeleteStage(Guid familyId, Guid stageId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_stages", familyId, ct);
        var s = await _db.Stages.FirstOrDefaultAsync(x => x.Id == stageId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Stage");
        if (await _db.Groups.AnyAsync(g => g.StageId == stageId, ct)) throw ApiException.Conflict("The stage still has groups.", "stage_not_empty");
        s.IsDeleted = true; Audit("stage.delete", s.Id); await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    public async Task<PagedResult<GroupDto>> Groups(Guid familyId, PageQuery p, Guid? stageId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var ids = await _a.GroupIdsInScopeAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        var q = s.IsStudent ? _db.Groups.Where(g => g.FamilyId == familyId) : _db.Groups.Where(g => ids.Contains(g.Id));
        if (stageId.HasValue) q = q.Where(g => g.StageId == stageId);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(g => EF.Functions.Like(g.Name, Text.Like(p.Q!), "\\") || (g.NameEn != null && EF.Functions.Like(g.NameEn, Text.Like(p.Q!), "\\")));
        var sort = new Dictionary<string, System.Linq.Expressions.Expression<Func<Group, object?>>> { ["name"] = g => g.Name, ["order"] = g => g.Order };
        q = q.OrderByKey(p, sort, "order");
        var now = DateTime.UtcNow;
        return await q.ToPagedAsync(p, g => new GroupDto(g.Id, g.FamilyId, g.StageId, g.Name, g.Order, _db.GroupAssignments.Count(a => a.GroupId == g.Id && a.AssignmentRole == "student" && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")), g.Status, g.NameEn), ct);
    }


    public async Task<ApiResult> CreateGroup(Guid familyId, GroupWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_groups", familyId, ct);
        var stage = await _db.Stages.FirstOrDefaultAsync(s => s.Id == w.StageId && s.FamilyId == familyId, ct) ?? throw ApiException.Validation("stageId", "Stage does not belong to this family.");
        if (stage.Status != "active") throw ApiException.Conflict("The stage is not active.", "stage_inactive");
        var g = new Group { FamilyId = familyId, StageId = w.StageId, Name = w.Name.Trim(), NameEn = string.IsNullOrWhiteSpace(w.NameEn) ? null : w.NameEn.Trim(), Order = w.Order, CreatedBy = _a.UserId };
        _db.Groups.Add(g); Audit("group.create", g.Id); await _db.SaveChangesAsync(ct);
        return Created($"api/v1/families/{familyId}/groups/{g.Id}", new GroupDto(g.Id, familyId, g.StageId, g.Name, g.Order, 0, g.Status, g.NameEn));
    }


    public async Task<GroupDto> UpdateGroup(Guid familyId, Guid groupId, GroupWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_groups", familyId, ct);
        var g = await _db.Groups.FirstOrDefaultAsync(x => x.Id == groupId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Group");
        if (!await _db.Stages.AnyAsync(s => s.Id == w.StageId && s.FamilyId == familyId, ct)) throw ApiException.Validation("stageId", "Stage does not belong to this family.");
        g.Name = w.Name.Trim(); g.Order = w.Order; g.StageId = w.StageId; if (w.NameEn != null) g.NameEn = string.IsNullOrWhiteSpace(w.NameEn) ? null : w.NameEn.Trim(); Audit("group.update", g.Id); await _db.SaveChangesAsync(ct);
        return new GroupDto(g.Id, familyId, g.StageId, g.Name, g.Order, 0, g.Status, g.NameEn);
    }


    public async Task<ApiResult> DeleteGroup(Guid familyId, Guid groupId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_groups", familyId, ct);
        var g = await _db.Groups.FirstOrDefaultAsync(x => x.Id == groupId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Group");
        var now = DateTime.UtcNow;
        if (await _db.GroupAssignments.AnyAsync(a => a.GroupId == groupId && (a.To == null || a.To > now), ct)) throw ApiException.Conflict("The group still has members.", "group_not_empty");
        g.IsDeleted = true; Audit("group.delete", g.Id); await _db.SaveChangesAsync(ct);
        return NoContent();
    }



    private static readonly string[] States = { "active", "inactive", "archived" };

    public async Task<StageDto> SetStageStatus(Guid familyId, Guid stageId, string status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_stages", familyId, ct);
        if (!States.Contains(status)) throw ApiException.Validation("status", "Status must be active, inactive or archived.");
        var s = await _db.Stages.FirstOrDefaultAsync(x => x.Id == stageId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Stage");
        var prev = s.Status; s.Status = status; Audit("stage.status", s.Id, prev + "->" + status); await _db.SaveChangesAsync(ct);
        return new StageDto(s.Id, s.FamilyId, s.Name, s.Order, s.Status, s.NameEn);
    }

    public async Task<GroupDto> SetGroupStatus(Guid familyId, Guid groupId, string status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.manage_groups", familyId, ct);
        if (!States.Contains(status)) throw ApiException.Validation("status", "Status must be active, inactive or archived.");
        var g = await _db.Groups.FirstOrDefaultAsync(x => x.Id == groupId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Group");
        if (status == "active" && await _db.Stages.AnyAsync(x => x.Id == g.StageId && x.Status != "active", ct)) throw ApiException.Conflict("The stage is not active.", "stage_inactive");
        var prev = g.Status; g.Status = status; Audit("group.status", g.Id, prev + "->" + status); await _db.SaveChangesAsync(ct);
        return new GroupDto(g.Id, familyId, g.StageId, g.Name, g.Order, 0, g.Status, g.NameEn);
    }

    private void Audit(string action, Guid id, string? detail = null) => _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = action, Entity = action.Split('.')[0], EntityId = id.ToString(), Detail = detail });
}
