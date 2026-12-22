using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using Saleeb.Domain;

namespace Saleeb.Application.Services;

/// <summary>
/// Server-side enforcement of the permission workspace. Mirrors the Flutter
/// <c>AuthorizationService</c>/<c>AccessEngine</c> precedence:
/// admin always allowed; students only their own-account defaults unless an
/// explicit user deny exists; family policy boundaries; explicit user grants
/// beat role grants; delegated allows die with their grantor and lose to a role
/// deny; role/custom-role grants beat the shipped role defaults.
/// </summary>
public sealed class AccessService : IAccessService
{
    private readonly IAppDbContext _db;
    private readonly ICurrentUser _user;
    private readonly PermissionWorkspaceStore _store;
    private readonly IClock _clock;
    private UserScope? _scope;
    private readonly Dictionary<Guid, string?> _roleCache = new();
    private readonly Dictionary<Guid, HashSet<Guid>> _familyCache = new();

    public AccessService(IAppDbContext db, ICurrentUser user, PermissionWorkspaceStore store, IClock clock)
    {
        _db = db; _user = user; _store = store; _clock = clock;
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

    public async Task<bool> CanPermitAsync(string key, Guid? familyId, CancellationToken ct = default)
    {
        var def = PermissionCatalog.Find(key) ?? throw new InvalidOperationException($"Unknown permission '{key}'.");
        var s = await ScopeAsync(ct);
        if (s.IsAdmin) return true;
        return await HoldsAsync(s.UserId, s.Role, def, familyId, 0, ct);
    }

    public async Task RequirePermissionAsync(string key, Guid? familyId, CancellationToken ct = default)
    {
        if (!await CanPermitAsync(key, familyId, ct)) throw ApiException.Forbidden($"Missing permission '{key}'.");
    }

    public async Task RequireStudentAbilityAsync(string key, CancellationToken ct = default)
    {
        if (Role != Roles.Student) return;
        if (!await CanPermitAsync(key, null, ct)) throw ApiException.Forbidden($"Missing permission '{key}'.");
    }

    // ------------------------------------------------------------------ workspace evaluation

    private static string? EffectOf(WorkspaceModuleGrant? mg, string action, DateTime now)
    {
        if (mg == null || !mg.Actions.TryGetValue(action, out var e) || e is not ("allow" or "deny")) return null;
        if (mg.Meta != null && mg.Meta.TryGetValue(action, out var meta) && meta?.Exp != null && PermissionTime.Utc(meta.Exp.Value) <= now) return null;
        return e;
    }

    private static WorkspaceModuleGrant? UserGrant(WorkspaceGrants ws, Guid userId, string module) =>
        ws.Users.TryGetValue(userId.ToString(), out var mods) && mods != null ? mods.GetValueOrDefault(module) : null;

    private static WorkspaceModuleGrant? RoleEffectGrant(WorkspaceGrants ws, string? customRoleId, string role, string module, string action, DateTime now)
    {
        if (customRoleId != null && ws.Roles.TryGetValue("custom:" + customRoleId, out var cmods) && cmods != null)
        {
            var cg = cmods.GetValueOrDefault(module);
            if (EffectOf(cg, action, now) != null) return cg;
        }
        if (ws.Roles.TryGetValue(role, out var rmods) && rmods != null)
        {
            var rg = rmods.GetValueOrDefault(module);
            if (EffectOf(rg, action, now) != null) return rg;
        }
        return null;
    }

    private static HashSet<Guid> ExtraFamilyReach(WorkspaceGrants ws, Guid userId)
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

    private static CustomRoleDto? CustomRoleOf(CustomRoleSet custom, Guid userId, string role)
    {
        if (role is Roles.Admin or Roles.Student) return null;
        if (!custom.Assignments.TryGetValue(userId.ToString(), out var rid)) return null;
        return custom.Roles.FirstOrDefault(r => r.Id == rid);
    }

    private static bool PolicyBlocks(WorkspaceGrants ws, Guid? familyId, string module, string action)
    {
        if (!familyId.HasValue || ws.Policies == null) return false;
        if (!ws.Policies.TryGetValue(familyId.Value.ToString(), out var p) || p == null) return false;
        if (p.AllowedModules != null && module != "permissions" && !p.AllowedModules.Contains(module)) return true;
        return p.LockedDeny != null && p.LockedDeny.Contains(module + "." + action);
    }

    private static bool DefaultAllows(PermissionDef def, string role, CustomRoleDto? custom)
    {
        if (custom != null && CustomRoles.ModuleGate.TryGetValue(def.Module, out var gate))
        {
            var scope = custom.Scopes.GetValueOrDefault(gate) ?? "none";
            if (scope == "none") return false;
            return def.Delegatable && def.AppliesTo(role);
        }
        return def.DefaultFor(role);
    }

    private async Task<string?> RoleOfAsync(Guid userId, CancellationToken ct)
    {
        if (userId == Guid.Empty) return null;
        if (_roleCache.TryGetValue(userId, out var cached)) return cached;
        var r = userId == _user.UserId
            ? _user.Role
            : await _db.Users.AsNoTracking().Where(u => u.Id == userId).Select(u => u.Role).FirstOrDefaultAsync(ct);
        _roleCache[userId] = r;
        return r;
    }

    private async Task<HashSet<Guid>> FamiliesOfAsync(Guid userId, CancellationToken ct)
    {
        if (_familyCache.TryGetValue(userId, out var cached)) return cached;
        var fams = (await _db.FamilyMembers.AsNoTracking().Where(m => m.UserId == userId).Select(m => m.FamilyId).ToListAsync(ct)).ToHashSet();
        _familyCache[userId] = fams;
        return fams;
    }

    private async Task<bool> HoldsAsync(Guid userId, string role, PermissionDef def, Guid? familyId, int depth, CancellationToken ct)
    {
        var now = _clock.UtcNow;
        var ws = await _store.GetAsync(false, ct);
        var module = def.Module;
        var action = def.Action;

        if (role == Roles.Student)
        {
            // Students only hold their own-account abilities. A per-student grant wins;
            // otherwise the Admin's rule for all students (role key `student`) applies;
            // otherwise the ability is on.
            if (!def.StudentDefault) return false;
            var own = EffectOf(UserGrant(ws, userId, module), action, now);
            if (own != null) return own == "allow";
            var all = ws.Roles.TryGetValue(Roles.Student, out var smods) && smods != null ? smods.GetValueOrDefault(module) : null;
            return EffectOf(all, action, now) != "deny";
        }

        var fams = await FamiliesOfAsync(userId, ct);
        if (familyId.HasValue && !fams.Contains(familyId.Value) && !ExtraFamilyReach(ws, userId).Contains(familyId.Value)) return false;

        Guid? policyFam = familyId;
        if (!policyFam.HasValue && fams.Count > 0) policyFam = fams.OrderBy(x => x).First();
        if (PolicyBlocks(ws, policyFam, module, action)) return false;

        var custom = await _store.GetCustomRolesAsync(ct);
        var cr = CustomRoleOf(custom, userId, role);
        var customId = cr?.Id;

        var ugm = UserGrant(ws, userId, module);
        var ug = EffectOf(ugm, action, now);
        var rgm = RoleEffectGrant(ws, customId, role, module, action, now);
        var roleEffect = EffectOf(rgm, action, now);

        // A deny on the module's view gate closes the whole module.
        if (EffectOf(ugm, "view", now) == "deny") return false;
        if (EffectOf(RoleEffectGrant(ws, customId, role, module, "view", now), "view", now) == "deny") return false;

        // A delegated allow only lives while the grantor still holds the right (and loses to a role deny).
        var actionMeta = ugm?.Meta != null && ugm.Meta.TryGetValue(action, out var m) ? m : null;
        var delegated = actionMeta != null && !string.IsNullOrEmpty(actionMeta.Role) && actionMeta.Role != Roles.Admin;
        if (ug == "allow" && delegated)
        {
            if (depth > 4) ug = null;
            else
            {
                var grantorId = Guid.TryParse(actionMeta!.By, out var gid) ? gid : Guid.Empty;
                var grantorRole = await RoleOfAsync(grantorId, ct);
                if (grantorRole == null || !await HoldsAsync(grantorId, grantorRole, def, null, depth + 1, ct)) ug = null;
            }
        }

        if (ug == "deny") return false;
        if (roleEffect == "deny")
        {
            if (ug == "allow" && delegated) return false;
            if (ug != "allow") return false;
        }
        var applies = def.AppliesTo(role);
        if (ug == "allow") return applies;
        if (roleEffect == "allow") return applies;
        return DefaultAllows(def, role, cr);
    }

    public async Task<IQueryable<Guid>> GroupIdsInScopeAsync(Guid? familyId, CancellationToken ct = default)
    {
        var s = await ScopeAsync(ct);
        IQueryable<Group> g = _db.Groups;
        if (familyId.HasValue) g = g.Where(x => x.FamilyId == familyId.Value);
        if (s.IsAdmin) return g.Select(x => x.Id);
        if (s.Role == Roles.Secretary) { var fams = s.FamilyIds; return g.Where(x => fams.Contains(x.FamilyId)).Select(x => x.Id); }
        var gids = s.GroupIds; return g.Where(x => gids.Contains(x.Id)).Select(x => x.Id);
    }

    public async Task<IQueryable<Guid>> StudentIdsInScopeAsync(Guid? familyId, CancellationToken ct = default)
    {
        var s = await ScopeAsync(ct);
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
