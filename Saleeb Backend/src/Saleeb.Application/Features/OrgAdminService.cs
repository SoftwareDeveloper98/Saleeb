using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IOrgAdminService
{
    Task<AnnounceResult> Announce(AnnounceRequest r, CancellationToken ct);
    Task<List<OrgAuditDto>> Audit(Guid? familyId, CancellationToken ct);
    Task<PlacementDto?> Placement(CancellationToken ct);
    Task<ApiResult> SetSecretary(Guid familyId, Guid? userId, CancellationToken ct);
}

/// <summary>Audience announcements, the organisation audit trail, the student's own placement path and replacing the family secretary.</summary>
public sealed class OrgAdminService : ServiceBase, IOrgAdminService
{
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly INotifier _notify;
    public OrgAdminService(IAppDbContext db, IAccessService a, INotifier n) { _db = db; _a = a; _notify = n; }

    private static bool Parse(string audience, out string kind, out Guid id)
    {
        var parts = audience.Split(':', 2); kind = parts[0]; id = Guid.Empty;
        return kind == "all" ? parts.Length == 1 : parts.Length == 2 && kind is "family" or "stage" or "group" && Guid.TryParse(parts[1], out id);
    }

    /// <summary>Audience: all | family:{id} | stage:{id} | group:{id}. Staff only; whole-family reach needs a scope that reaches the family.</summary>
    public async Task<AnnounceResult> Announce(AnnounceRequest r, CancellationToken ct)
    {
        if (!Parse(r.Audience, out var kind, out var id)) throw ApiException.Validation("audience", "Audience must be all, family:<id>, stage:<id> or group:<id>.");
        if (string.IsNullOrWhiteSpace(r.Title) || string.IsNullOrWhiteSpace(r.Body)) throw ApiException.Validation("title", "Title and message are required.");
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden();
        Guid? fam = null; IQueryable<Guid> users;
        var now = DateTime.UtcNow;
        switch (kind)
        {
            case "all":
                if (!s.IsAdmin) throw ApiException.Forbidden("Only an administrator can announce to everyone.");
                users = _db.Users.Where(u => u.Status == "active").Select(u => u.Id); break;
            case "family":
                fam = id; await _a.EnsureFamilyAsync(id, ct); await _a.RequirePermissionAsync("announcements.create", id, ct);
                if (s.Role is Roles.Servant or Roles.AssistantSecretary) throw ApiException.Forbidden("You can only announce to your groups.");
                users = _db.FamilyMembers.Where(m => m.FamilyId == id && _db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).Select(m => m.UserId); break;
            case "stage":
                var st = await _db.Stages.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Stage");
                fam = st.FamilyId; await _a.EnsureFamilyAsync(st.FamilyId, ct); await _a.RequirePermissionAsync("announcements.create", st.FamilyId, ct);
                if (s.Role is Roles.Servant or Roles.AssistantSecretary) throw ApiException.Forbidden("You can only announce to your groups.");
                var gids = _db.Groups.Where(g => g.StageId == id).Select(g => g.Id);
                users = _db.GroupAssignments.Where(a => gids.Contains(a.GroupId) && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId); break;
            default:
                var gr = await _db.Groups.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Group");
                fam = gr.FamilyId; await _a.EnsureFamilyAsync(gr.FamilyId, ct); await _a.RequirePermissionAsync("announcements.create", gr.FamilyId, ct);
                if (!s.IsAdmin && s.Role != Roles.Secretary && !s.GroupIds.Contains(id)) throw ApiException.Forbidden("You can only announce to your own groups.");
                users = _db.GroupAssignments.Where(a => a.GroupId == id && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId); break;
        }
        var ids = await users.Distinct().Where(u => u != s.UserId).ToListAsync(ct);
        var title = r.Title.Trim(); var body = r.Body.Trim();
        await _notify.SendManyAsync(ids.Select(u => new NotificationMessage(u, title, body, "announcement", null, r.TitleEn?.Trim(), r.BodyEn?.Trim())), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = s.UserId, Action = "org.notify", Entity = "org", EntityId = fam?.ToString() ?? "all", Detail = r.Audience + "|" + r.Title.Trim() });
        await _db.SaveChangesAsync(ct);
        return new AnnounceResult(ids.Count);
    }

    public async Task<List<OrgAuditDto>> Audit(Guid? familyId, CancellationToken ct)
    {
        if (familyId != null) { await _a.EnsureFamilyAsync(familyId.Value, ct); await _a.RequirePermissionAsync("org.view_audit", familyId.Value, ct); }
        else if (!(await _a.ScopeAsync(ct)).IsAdmin) throw ApiException.Forbidden();
        var q = _db.AuditLogs.AsQueryable();
        if (familyId != null)
        {
            var f = familyId.Value; var fs = f.ToString();
            var stages = (await _db.Stages.IgnoreQueryFilters().Where(x => x.FamilyId == f).Select(x => x.Id).ToListAsync(ct)).Select(x => x.ToString());
            var groups = (await _db.Groups.IgnoreQueryFilters().Where(x => x.FamilyId == f).Select(x => x.Id).ToListAsync(ct)).Select(x => x.ToString());
            var ids = stages.Concat(groups).Append(fs).ToList();
            q = q.Where(l => l.EntityId != null && ids.Contains(l.EntityId));
        }
        var rows = await q.AsNoTracking().Where(l => l.Entity == "stage" || l.Entity == "group" || l.Entity == "family" || l.Entity == "org").OrderByDescending(l => l.At).Take(500).ToListAsync(ct);
        var gfam = (await _db.Groups.IgnoreQueryFilters().Select(g => new { g.Id, g.FamilyId }).ToListAsync(ct)).ToDictionary(g => g.Id.ToString(), g => g.FamilyId);
        var sfam = (await _db.Stages.IgnoreQueryFilters().Select(g => new { g.Id, g.FamilyId }).ToListAsync(ct)).ToDictionary(g => g.Id.ToString(), g => g.FamilyId);
        Guid? FamOf(AuditLog l) => l.EntityId == null ? null : Guid.TryParse(l.EntityId, out var g) && (l.Entity == "family" || l.Entity == "org") ? g : gfam.TryGetValue(l.EntityId, out var a) ? a : sfam.TryGetValue(l.EntityId, out var b) ? b : null;
        return rows.Select(l => new OrgAuditDto(l.Id, l.At, l.ActorId, l.Action, FamOf(l), l.EntityId, l.Detail ?? "")).ToList();
    }

    public async Task<PlacementDto?> Placement(CancellationToken ct)
    {
        var me = _a.UserId; var now = DateTime.UtcNow;
        var a = await _db.GroupAssignments.AsNoTracking().Where(x => x.UserId == me && (x.To == null || x.To > now)).OrderByDescending(x => x.From).FirstOrDefaultAsync(ct);
        if (a == null) return null;
        var g = await _db.Groups.AsNoTracking().FirstOrDefaultAsync(x => x.Id == a.GroupId, ct); if (g == null) return null;
        var st = await _db.Stages.AsNoTracking().FirstOrDefaultAsync(x => x.Id == g.StageId, ct);
        var fam = await _db.Families.AsNoTracking().FirstOrDefaultAsync(x => x.Id == g.FamilyId, ct);
        string N(Guid id) => _db.Users.Where(u => u.Id == id).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "";
        var sec = await _db.FamilyMembers.Where(m => m.FamilyId == g.FamilyId && m.RoleInFamily == Roles.Secretary).Select(m => (Guid?)m.UserId).FirstOrDefaultAsync(ct);
        var asst = await _db.GroupAssignments.Where(x => x.GroupId == g.Id && x.AssignmentRole == "assistant_secretary" && (x.To == null || x.To > now)).Select(x => x.UserId).ToListAsync(ct);
        return new PlacementDto(fam?.Name ?? "", st?.Name ?? "", g.Name, sec == null ? null : N(sec.Value), a.ServantId == null ? null : N(a.ServantId.Value), asst.Select(N).ToList(), fam?.NameEn, st?.NameEn, g.NameEn);
    }

    public async Task<ApiResult> SetSecretary(Guid familyId, Guid? userId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("org.change_secretary", familyId, ct);
        if (userId != null)
        {
            var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == userId, ct) ?? throw ApiException.NotFound("User");
            if (u.Role != Roles.Secretary) throw ApiException.Validation("userId", "The user is not a secretary.");
        }
        var cur = await _db.FamilyMembers.Where(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Secretary).ToListAsync(ct);
        foreach (var m in cur.Where(m => m.UserId != userId)) m.IsDeleted = true;
        if (userId != null && cur.All(m => m.UserId != userId))
        {
            var other = await _db.FamilyMembers.FirstOrDefaultAsync(m => m.FamilyId == familyId && m.UserId == userId, ct);
            if (other != null) other.IsDeleted = true;
            _db.FamilyMembers.Add(new FamilyMember { FamilyId = familyId, UserId = userId.Value, RoleInFamily = Roles.Secretary });
        }
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "family.secretary", Entity = "family", EntityId = familyId.ToString(), Detail = userId?.ToString() ?? "cleared" });
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }
}
