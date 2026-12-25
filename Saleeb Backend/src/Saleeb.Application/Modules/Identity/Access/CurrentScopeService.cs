using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Permissions;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Access;

/// <summary>Resolves the caller's families and groups once per request, including workspace extra family reach.</summary>
public sealed class CurrentScopeService : ICurrentScope
{
    private readonly IIdentityDbContext _db;
    private readonly ICurrentUser _user;
    private readonly PermissionWorkspaceStore _store;
    private readonly IClock _clock;
    private UserScope? _scope;

    public CurrentScopeService(IIdentityDbContext db, ICurrentUser user, PermissionWorkspaceStore store, IClock clock)
    {
        _db = db;
        _user = user;
        _store = store;
        _clock = clock;
    }

    public Guid UserId => _user.UserId;
    public string Role => _user.Role;

    public async Task<UserScope> ScopeAsync(CancellationToken ct = default)
    {
        if (_scope != null) return _scope;
        var uid = UserId; var role = Role;
        var fams = (await _db.FamilyMembers.Where(f => f.UserId == uid).Select(f => f.FamilyId).ToListAsync(ct)).ToHashSet();
        if (role != Roles.Admin)
        {
            var ws = await _store.GetAsync(false, ct);
            foreach (var g in ExtraFamilyReach(ws, uid)) fams.Add(g);
        }
        var now = _clock.UtcNow;
        List<Guid> groups;
        if (role is Roles.Servant or Roles.AssistantSecretary or Roles.Student)
            groups = await _db.GroupAssignments.Where(a => a.UserId == uid && (a.To == null || a.To > now)).Select(a => a.GroupId).ToListAsync(ct);
        else groups = new();
        if (role == Roles.AssistantSecretary)
        {
            var stageIds = await _db.StageAssignments.Where(a => a.UserId == uid && (a.To == null || a.To > now)).Select(a => a.StageId).ToListAsync(ct);
            if (stageIds.Count > 0)
                groups.AddRange(await _db.Groups.Where(g => stageIds.Contains(g.StageId) && g.Status == "active").Select(g => g.Id).ToListAsync(ct));
        }
        _scope = new UserScope(uid, role, fams, groups.ToHashSet());
        return _scope;
    }

    public async Task EnsureFamilyAsync(Guid familyId, CancellationToken ct = default)
    {
        var s = await ScopeAsync(ct);
        if (s.IsAdmin) { if (!await _db.Families.AnyAsync(f => f.Id == familyId, ct)) throw ApiException.NotFound("Family"); return; }
        if (!s.FamilyIds.Contains(familyId)) throw ApiException.NotFound("Family");
    }

    internal static HashSet<Guid> ExtraFamilyReach(WorkspaceGrants ws, Guid userId)
    {
        var set = new HashSet<Guid>();
        if (!ws.Users.TryGetValue(userId.ToString(), out var mods) || mods == null) return set;
        foreach (var mg in mods.Values)
        {
            if (mg?.FamilyIds == null) continue;
            foreach (var f in mg.FamilyIds) if (Guid.TryParse(f, out var g)) set.Add(g);
        }
        return set;
    }
}
