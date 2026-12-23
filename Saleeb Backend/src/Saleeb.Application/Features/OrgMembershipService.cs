using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IOrgMembershipService
{
    Task<PagedResult<MemberDto>> Members(Guid familyId, Guid groupId, PageQuery p, string? role, CancellationToken ct);
    Task<ApiResult> Assign(Guid familyId, Guid groupId, AssignRequest r, CancellationToken ct);
    Task<ApiResult> Unassign(Guid familyId, Guid groupId, Guid userId, Guid? moveStudentsTo, CancellationToken ct);
    Task<ApiResult> MoveServant(Guid familyId, Guid fromGroupId, Guid servantId, MoveServantRequest r, CancellationToken ct);
    Task<ApiResult> AssignAssistantStage(Guid familyId, Guid stageId, Guid assistantId, CancellationToken ct);
    Task<ApiResult> UnassignAssistantStage(Guid familyId, Guid stageId, Guid assistantId, CancellationToken ct);
    Task<List<OrgTreeStage>> Tree(Guid familyId, CancellationToken ct);
}

public sealed class OrgMembershipService : ServiceBase, IOrgMembershipService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;

    public OrgMembershipService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }



    public async Task<PagedResult<MemberDto>> Members(Guid familyId, Guid groupId, PageQuery p, string? role, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var ids = await _a.GroupIdsInScopeAsync(familyId, ct);
        if (!await ids.AnyAsync(i => i == groupId, ct)) throw ApiException.NotFound("Group");
        var now = DateTime.UtcNow;
        var q = from a in _db.GroupAssignments join u in _db.Users on a.UserId equals u.Id where a.GroupId == groupId && (a.To == null || a.To > now) && u.Status == "active" select new { a, u };
        if (!string.IsNullOrWhiteSpace(role)) q = q.Where(x => x.a.AssignmentRole == role);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(x => EF.Functions.Like(x.u.FullName, Text.Like(p.Q!), "\\"));
        q = p.Desc ? q.OrderByDescending(x => x.u.FullName) : q.OrderBy(x => x.u.FullName);
        return await q.ToPagedAsync(p, x => new MemberDto(x.u.Id, x.u.DisplayName ?? x.u.FullName, x.a.AssignmentRole, x.u.Avatar, x.a.IsLeader, x.a.ServantId), ct);
    }


    public async Task<ApiResult> Assign(Guid familyId, Guid groupId, AssignRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var perm = r.Role switch { "student" => "org.assign_students", "servant" => "org.assign_servants", "assistant_secretary" => "org.assign_assistants", _ => throw ApiException.Validation("role", "Role must be student, servant or assistant_secretary.") };
        await _a.RequirePermissionAsync(perm, familyId, ct);
        var grp = await _db.Groups.FirstOrDefaultAsync(g => g.Id == groupId && g.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Group");
        if (grp.Status != "active") throw ApiException.Conflict("The group is not active.", "group_inactive");
        if (!await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId && m.UserId == r.UserId && m.RoleInFamily == r.Role, ct)) throw ApiException.Validation("userId", "The user is not a member of this family with that role.");
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin && s.Role != Roles.Secretary && !s.GroupIds.Contains(groupId)) throw ApiException.Forbidden("You can only assign inside your own groups.");
        var now = DateTime.UtcNow;
        if (r.ServantId != null)
        {
            if (r.Role != "student") throw ApiException.Validation("servantId", "Only a student can be linked to a servant.");
            if (!await _db.GroupAssignments.AnyAsync(a => a.GroupId == groupId && a.UserId == r.ServantId && a.AssignmentRole == "servant" && a.To == null, ct)) throw ApiException.Validation("servantId", "That servant is not serving in this group.");
        }
        if (r.Role == "student") await _db.GroupAssignments.Where(a => a.UserId == r.UserId && a.AssignmentRole == "student" && a.To == null).ExecuteUpdateAsync(x => x.SetProperty(a => a.To, now), ct);
        else if (await _db.GroupAssignments.AnyAsync(a => a.GroupId == groupId && a.UserId == r.UserId && a.To == null, ct)) throw ApiException.Conflict("Already assigned to this group.");
        _db.GroupAssignments.Add(new GroupAssignment { GroupId = groupId, UserId = r.UserId, AssignmentRole = r.Role, IsLeader = r.IsLeader, ServantId = r.ServantId, CreatedBy = s.UserId });
        Audit("group.assign", groupId, r.UserId + ":" + r.Role);
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    public async Task<ApiResult> Unassign(Guid familyId, Guid groupId, Guid userId, Guid? moveStudentsTo, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var a = await _db.GroupAssignments.FirstOrDefaultAsync(x => x.GroupId == groupId && x.UserId == userId && x.To == null, ct) ?? throw ApiException.NotFound("Assignment");
        var perm = a.AssignmentRole switch { "student" => "org.assign_students", "servant" => "org.assign_servants", _ => "org.assign_assistants" };
        await _a.RequirePermissionAsync(perm, familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin && s.Role != Roles.Secretary && !s.GroupIds.Contains(groupId)) throw ApiException.Forbidden("You can only change your own groups.");
        if (moveStudentsTo != null)
        {
            if (a.AssignmentRole != "servant") throw ApiException.Validation("moveStudentsTo", "Only a servant's students can be moved.");
            await _a.RequirePermissionAsync("org.assign_students", familyId, ct);
            await MoveStudents(familyId, groupId, userId, moveStudentsTo.Value, keepLink: false, s.UserId, ct);
        }
        else if (a.AssignmentRole == "servant") await ClearLinks(groupId, userId, ct);
        a.To = DateTime.UtcNow; Audit("group.unassign", groupId, userId + (moveStudentsTo != null ? "|students->" + moveStudentsTo : ""));
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    public async Task<ApiResult> MoveServant(Guid familyId, Guid fromGroupId, Guid servantId, MoveServantRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.assign_servants", familyId, ct);
        if (r.ToGroupId == fromGroupId) throw ApiException.Validation("toGroupId", "The target group is the current one.");
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin && s.Role != Roles.Secretary && !s.GroupIds.Contains(fromGroupId)) throw ApiException.Forbidden("You can only change your own groups.");
        var cur = await _db.GroupAssignments.FirstOrDefaultAsync(x => x.GroupId == fromGroupId && x.UserId == servantId && x.AssignmentRole == "servant" && x.To == null, ct) ?? throw ApiException.NotFound("Assignment");
        var to = await _db.Groups.FirstOrDefaultAsync(g => g.Id == r.ToGroupId && g.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Group");
        if (to.Status != "active") throw ApiException.Conflict("The group is not active.", "group_inactive");
        if (await _db.GroupAssignments.AnyAsync(x => x.GroupId == r.ToGroupId && x.UserId == servantId && x.To == null, ct)) throw ApiException.Conflict("Already assigned to this group.");
        if (r.WithStudents) await _a.RequirePermissionAsync("org.assign_students", familyId, ct);
        var now = DateTime.UtcNow;
        cur.To = now;
        _db.GroupAssignments.Add(new GroupAssignment { GroupId = r.ToGroupId, UserId = servantId, AssignmentRole = "servant", IsLeader = cur.IsLeader, CreatedBy = s.UserId });
        if (r.WithStudents) await MoveStudents(familyId, fromGroupId, servantId, r.ToGroupId, keepLink: true, s.UserId, ct);
        else await ClearLinks(fromGroupId, servantId, ct);
        Audit("group.moveServant", fromGroupId, servantId + "->" + r.ToGroupId + (r.WithStudents ? "|withStudents" : ""));
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }


    /// <summary>Closes the placements of the servant's students and re-opens them in the target group (linked to the same servant when he moves too).</summary>
    private async Task MoveStudents(Guid familyId, Guid fromGroupId, Guid servantId, Guid toGroupId, bool keepLink, Guid actor, CancellationToken ct)
    {
        var to = await _db.Groups.FirstOrDefaultAsync(g => g.Id == toGroupId && g.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Group");
        if (to.Status != "active") throw ApiException.Conflict("The group is not active.", "group_inactive");
        var rows = await _db.GroupAssignments.Where(x => x.GroupId == fromGroupId && x.AssignmentRole == "student" && x.ServantId == servantId && x.To == null).ToListAsync(ct);
        var now = DateTime.UtcNow;
        foreach (var row in rows)
        {
            row.To = now;
            _db.GroupAssignments.Add(new GroupAssignment { GroupId = toGroupId, UserId = row.UserId, AssignmentRole = "student", ServantId = keepLink ? servantId : null, CreatedBy = actor });
        }
    }

    private async Task ClearLinks(Guid groupId, Guid servantId, CancellationToken ct) =>
        await _db.GroupAssignments.Where(x => x.GroupId == groupId && x.AssignmentRole == "student" && x.ServantId == servantId && x.To == null).ExecuteUpdateAsync(x => x.SetProperty(a => a.ServantId, (Guid?)null), ct);


    public async Task<ApiResult> AssignAssistantStage(Guid familyId, Guid stageId, Guid assistantId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync("org.assign_assistants", familyId, ct);
        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsAdmin && scope.Role != Roles.Secretary) throw ApiException.Forbidden("Only the family secretary or system administrator may assign assistant secretaries to academic years.");
        if (!await _db.Stages.AnyAsync(st => st.Id == stageId && st.FamilyId == familyId && st.Status == "active", ct)) throw ApiException.NotFound("Academic year");
        if (!await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId && m.UserId == assistantId && m.RoleInFamily == Roles.AssistantSecretary, ct)) throw ApiException.Validation("assistantId", "The user is not an assistant secretary in this family.");
        if (await _db.StageAssignments.AnyAsync(a => a.StageId == stageId && a.UserId == assistantId && (a.To == null || a.To > DateTime.UtcNow), ct)) throw ApiException.Conflict("The assistant is already assigned to this academic year.");
        _db.StageAssignments.Add(new StageAssignment { StageId = stageId, UserId = assistantId, CreatedBy = scope.UserId });
        Audit("stage.assignAssistant", stageId, assistantId.ToString());
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }

    public async Task<ApiResult> UnassignAssistantStage(Guid familyId, Guid stageId, Guid assistantId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync("org.assign_assistants", familyId, ct);
        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsAdmin && scope.Role != Roles.Secretary) throw ApiException.Forbidden("Only the family secretary or system administrator may change assistant assignments.");
        if (!await _db.Stages.AnyAsync(st => st.Id == stageId && st.FamilyId == familyId, ct)) throw ApiException.NotFound("Academic year");
        var assignment = await _db.StageAssignments.FirstOrDefaultAsync(a => a.StageId == stageId && a.UserId == assistantId && (a.To == null || a.To > DateTime.UtcNow), ct)
            ?? throw ApiException.NotFound("Assistant assignment");
        if (!await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId && m.UserId == assistantId && m.RoleInFamily == Roles.AssistantSecretary, ct)) throw ApiException.NotFound("Assistant assignment");
        assignment.To = DateTime.UtcNow;
        assignment.UpdatedBy = scope.UserId;
        Audit("stage.unassignAssistant", stageId, assistantId.ToString());
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }

    public async Task<List<OrgTreeStage>> Tree(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden();
        var gids = await _a.GroupIdsInScopeAsync(familyId, ct);
        var now = DateTime.UtcNow;
        var groups = await _db.Groups.Where(g => gids.Contains(g.Id)).OrderBy(g => g.Order).Select(g => new { g.Id, g.StageId, g.Name, g.NameEn, Students = _db.GroupAssignments.Count(a => a.GroupId == g.Id && a.AssignmentRole == "student" && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")), Servants = _db.GroupAssignments.Count(a => a.GroupId == g.Id && a.AssignmentRole == "servant" && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")) }).ToListAsync(ct);
        var stages = await _db.Stages.Where(x => x.FamilyId == familyId).OrderBy(x => x.Order).ToListAsync(ct);
        return stages.Select(st => new OrgTreeStage(st.Id, st.Name, groups.Where(g => g.StageId == st.Id).Select(g => new OrgTreeGroup(g.Id, g.Name, g.Students, g.Servants, g.NameEn)).ToList(), st.NameEn)).Where(st => s.Role is Roles.Admin or Roles.Secretary || st.Groups.Count > 0).ToList();
    }



    private void Audit(string action, Guid id, string? detail = null) => _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = action, Entity = action.Split('.')[0], EntityId = id.ToString(), Detail = detail });
}
