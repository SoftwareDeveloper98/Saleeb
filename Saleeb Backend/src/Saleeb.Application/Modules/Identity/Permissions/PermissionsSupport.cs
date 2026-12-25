using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Permissions;

/// <summary>Shared permission lookups and grant projection for the permission handlers.</summary>
public sealed class PermissionsSupport
{
    private readonly IIdentityDbContext _db;
    private readonly IAccessService _a;
    private readonly PermissionWorkspaceStore _store;

    public PermissionsSupport(IIdentityDbContext db, IAccessService a, PermissionWorkspaceStore store)
    {
        _db = db;
        _a = a;
        _store = store;
    }

    public IIdentityDbContext Db => _db;
    public IAccessService Access => _a;
    public PermissionWorkspaceStore Store => _store;

    public static List<GrantDto> ToGrantDtos(WorkspaceGrants ws, Guid userId)
    {
        var list = new List<GrantDto>();
        if (!ws.Users.TryGetValue(userId.ToString(), out var mods) || mods == null) return list;
        foreach (var (module, mg) in mods)
        {
            if (mg?.Actions == null) continue;
            foreach (var (action, effect) in mg.Actions)
            {
                if (effect is not ("allow" or "deny")) continue;
                if (PermissionCatalog.Find(module + "." + action) == null) continue;
                var meta = mg.Meta?.GetValueOrDefault(action);
                Guid? familyId = null;
                if (mg.Scope == "family" && mg.FamilyIds is { Count: 1 } && Guid.TryParse(mg.FamilyIds[0], out var fid)) familyId = fid;
                Guid.TryParse(meta?.By, out var by);
                list.Add(new GrantDto(module + "." + action, effect, familyId, meta?.Exp, by));
            }
        }
        return list.OrderBy(g => g.Key).ThenBy(g => g.FamilyId).ToList();
    }

    public async Task<User> EnsureTargetAsync(Guid userId, Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == userId, ct) ?? throw ApiException.NotFound("User");
        if (s.IsAdmin) return u;
        if (u.Id == s.UserId) throw ApiException.Forbidden("You cannot change your own permissions.");
        if (Roles.Rank(u.Role) >= Roles.Rank(s.Role)) throw ApiException.Forbidden("You can only manage people below your own role.");
        var fams = await _db.FamilyMembers.Where(m => m.UserId == userId).Select(m => m.FamilyId).ToListAsync(ct);
        if (!fams.Any(f => s.FamilyIds.Contains(f)) || (familyId.HasValue && !fams.Contains(familyId.Value))) throw ApiException.NotFound("User");
        return u;
    }
}
