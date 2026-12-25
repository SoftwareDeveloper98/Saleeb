using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Permissions;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Access;

/// <summary>
/// Evaluates whether the current caller (or a delegation grantor) holds a permission. The context is resolved
/// from the workspace document, family membership and custom roles, then the ordered rules decide the outcome.
/// </summary>
public sealed class PermissionEvaluator : IPermissionEvaluator
{
    private readonly IIdentityDbContext _db;
    private readonly ICurrentUser _user;
    private readonly PermissionWorkspaceStore _store;
    private readonly IClock _clock;
    private readonly ICurrentScope _scope;
    private readonly IReadOnlyList<IPermissionRule> _rules;
    private readonly Dictionary<Guid, string?> _roleCache = new();
    private readonly Dictionary<Guid, HashSet<Guid>> _familyCache = new();

    public PermissionEvaluator(IIdentityDbContext db, ICurrentUser user, PermissionWorkspaceStore store, IClock clock,
        ICurrentScope scope, IEnumerable<IPermissionRule> rules)
    {
        _db = db;
        _user = user;
        _store = store;
        _clock = clock;
        _scope = scope;
        _rules = rules.ToList();
    }

    public async Task<bool> CanPermitAsync(string key, Guid? familyId, CancellationToken ct = default)
    {
        var def = PermissionCatalog.Find(key) ?? throw new InvalidOperationException($"Unknown permission '{key}'.");
        var s = await _scope.ScopeAsync(ct);
        if (s.IsAdmin) return true;
        return await HoldAsync(s.UserId, s.Role, def, familyId, 0, ct);
    }

    public async Task RequirePermissionAsync(string key, Guid? familyId, CancellationToken ct = default)
    {
        if (!await CanPermitAsync(key, familyId, ct)) throw ApiException.Forbidden($"Missing permission '{key}'.");
    }

    public async Task RequireStudentAbilityAsync(string key, CancellationToken ct = default)
    {
        if (_scope.Role != Roles.Student) return;
        if (!await CanPermitAsync(key, null, ct)) throw ApiException.Forbidden($"Missing permission '{key}'.");
    }

    private async Task<bool> HoldAsync(Guid userId, string role, PermissionDef def, Guid? familyId, int depth, CancellationToken ct)
    {
        var context = await BuildContextAsync(userId, role, def, familyId, depth, ct);
        foreach (var rule in _rules)
        {
            var decision = rule.Evaluate(context);
            if (decision == Decision.Allow) return true;
            if (decision == Decision.Deny) return false;
        }
        return false;
    }

    private async Task<PermissionContext> BuildContextAsync(Guid userId, string role, PermissionDef def, Guid? familyId, int depth, CancellationToken ct)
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
            var ownMg = UserGrant(ws, userId, module);
            var own = EffectOf(ownMg, action, now);
            var all = ws.Roles.TryGetValue(Roles.Student, out var smods) && smods != null ? smods.GetValueOrDefault(module) : null;
            return new PermissionContext(userId, role, def, familyId, ws, null, own, EffectOf(all, action, now), null, null,
                IsStudent: true, IsDelegated: false, new HashSet<Guid>(), new HashSet<Guid>(), null);
        }

        var fams = await FamiliesOfAsync(userId, ct);
        var extraReach = ExtraFamilyReach(ws, userId);
        Guid? policyFam = familyId;
        if (!policyFam.HasValue && fams.Count > 0) policyFam = fams.OrderBy(x => x).First();

        var custom = await _store.GetCustomRolesAsync(ct);
        var cr = CustomRoleOf(custom, userId, role);
        var customId = cr?.Id;

        var ugm = UserGrant(ws, userId, module);
        var ug = EffectOf(ugm, action, now);
        var rgm = RoleEffectGrant(ws, customId, role, module, action, now);
        var roleEffect = EffectOf(rgm, action, now);
        var userView = EffectOf(ugm, "view", now);
        var roleView = EffectOf(RoleEffectGrant(ws, customId, role, module, "view", now), "view", now);

        // A view-gate deny closes the module before any delegated-grantor lookup runs.
        if (userView == Effect.Deny || roleView == Effect.Deny)
            return new PermissionContext(userId, role, def, familyId, ws, cr, ug, roleEffect, userView, roleView,
                IsStudent: false, IsDelegated: false, fams, extraReach, policyFam);

        // A delegated allow only lives while the grantor still holds the right.
        var actionMeta = ugm?.Meta != null && ugm.Meta.TryGetValue(action, out var m) ? m : null;
        var delegated = actionMeta != null && !string.IsNullOrEmpty(actionMeta.Role) && actionMeta.Role != Roles.Admin;
        if (ug == Effect.Allow && delegated)
        {
            if (depth > 4) ug = null;
            else
            {
                var grantorId = Guid.TryParse(actionMeta!.By, out var gid) ? gid : Guid.Empty;
                var grantorRole = await RoleOfAsync(grantorId, ct);
                if (grantorRole == null || !await HoldAsync(grantorId, grantorRole, def, null, depth + 1, ct)) ug = null;
            }
        }

        return new PermissionContext(userId, role, def, familyId, ws, cr, ug, roleEffect, userView, roleView,
            IsStudent: false, IsDelegated: delegated, fams, extraReach, policyFam);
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

    public static Effect? EffectOf(WorkspaceModuleGrant? mg, string action, DateTime now)
    {
        if (mg == null || !mg.Actions.TryGetValue(action, out var e) || e is not ("allow" or "deny")) return null;
        if (mg.Meta != null && mg.Meta.TryGetValue(action, out var meta) && meta?.Exp != null && PermissionTime.Utc(meta.Exp.Value) <= now) return null;
        return e == "allow" ? Effect.Allow : Effect.Deny;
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

    public static bool PolicyBlocks(WorkspaceGrants ws, Guid? familyId, string module, string action)
    {
        if (!familyId.HasValue || ws.Policies == null) return false;
        if (!ws.Policies.TryGetValue(familyId.Value.ToString(), out var p) || p == null) return false;
        if (p.AllowedModules != null && module != "permissions" && !p.AllowedModules.Contains(module)) return true;
        return p.LockedDeny != null && p.LockedDeny.Contains(module + "." + action);
    }

    public static bool DefaultAllows(PermissionDef def, string role, CustomRoleDto? custom)
    {
        if (custom != null && CustomRoles.ModuleGate.TryGetValue(def.Module, out var gate))
        {
            var scope = custom.Scopes.GetValueOrDefault(gate) ?? "none";
            if (scope == "none") return false;
            return def.Delegatable && def.AppliesTo(role);
        }
        return def.DefaultFor(role);
    }
}
