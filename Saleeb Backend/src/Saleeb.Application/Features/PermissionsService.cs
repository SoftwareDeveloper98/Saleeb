using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IPermissionsService
{
    List<PermissionDto> Catalog();
    Task<List<string>> Mine(Guid? familyId, CancellationToken ct);
    Task<List<GrantDto>> UserGrants(Guid userId, CancellationToken ct);
    Task<List<GrantDto>> SetGrants(Guid userId, SetGrantsRequest r, CancellationToken ct);

    /// <summary>The full permission workspace (roles, users, audit, policies, templates). Any signed-in caller may read it so the app can evaluate the same rules locally.</summary>
    Task<WorkspaceGrants> GetWorkspace(CancellationToken ct);
    /// <summary>Replaces the workspace. Admin: everything. Managers holding `permissions.manage`: only their delegated user grants and family templates, validated server-side.</summary>
    Task<WorkspaceGrants> SaveWorkspace(WorkspaceGrants ws, CancellationToken ct);
    /// <summary>Admin only: clears every grant, policy and template and writes a reset audit entry.</summary>
    Task<WorkspaceGrants> ResetWorkspace(CancellationToken ct);

    Task<CustomRoleSet> GetCustomRoles(CancellationToken ct);
    /// <summary>Admin only: replaces the custom role definitions and assignments.</summary>
    Task<CustomRoleSet> SaveCustomRoles(CustomRoleSet set, CancellationToken ct);
    /// <summary>Admin only: gives a staff account a custom role (null = back to the built-in role).</summary>
    Task<CustomRoleSet> AssignCustomRole(Guid userId, AssignCustomRoleRequest r, CancellationToken ct);
}

public sealed class PermissionsService : ServiceBase, IPermissionsService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly PermissionWorkspaceStore _store;

    public PermissionsService(IAppDbContext db, IAccessService a, PermissionWorkspaceStore store) { _db = db; _a = a; _store = store; }

    public List<PermissionDto> Catalog() => PermissionCatalog.All
        .Select(p => new PermissionDto(p.Key, p.Module, p.Action, p.Sensitive, p.Delegatable, p.RequiresApproval, p.ApplicableRoles, p.Scopes, p.Category, p.Active))
        .ToList();

    public async Task<List<string>> Mine(Guid? familyId, CancellationToken ct)
    {
        if (familyId.HasValue) await _a.EnsureFamilyAsync(familyId.Value, ct);
        var res = new List<string>();
        foreach (var p in PermissionCatalog.All) if (await _a.CanPermitAsync(p.Key, familyId, ct)) res.Add(p.Key);
        return res;
    }

    public async Task<List<GrantDto>> UserGrants(Guid userId, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("permissions.view", null, ct);
        await EnsureTargetAsync(userId, null, ct);
        var ws = await _store.GetAsync(false, ct);
        return ToGrantDtos(ws, userId);
    }

    private static List<GrantDto> ToGrantDtos(WorkspaceGrants ws, Guid userId)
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

    public async Task<List<GrantDto>> SetGrants(Guid userId, SetGrantsRequest r, CancellationToken ct)
    {
        if (r.Grants == null) throw ApiException.Validation("grants", "Grants are required.");
        if (r.FamilyId.HasValue) await _a.EnsureFamilyAsync(r.FamilyId.Value, ct);
        var s = await _a.ScopeAsync(ct);
        await _a.RequirePermissionAsync(s.IsAdmin ? "permissions.manage" : "permissions.delegate", r.FamilyId, ct);
        var target = await EnsureTargetAsync(userId, r.FamilyId, ct);
        if (target.Role == Roles.Student || target.Role == Roles.Admin) throw ApiException.Forbidden("Permissions cannot be granted to this role.");

        var parsed = new List<(PermissionDef Def, string Effect, DateTime? ExpiresAt)>();
        foreach (var it in r.Grants)
        {
            var key = PermissionCatalog.Normalize(it.Key);
            var def = PermissionCatalog.Find(key) ?? throw ApiException.Validation("key", $"Unknown permission '{it.Key}'.");
            var effect = it.Effect ?? (it.Allow.HasValue ? (it.Allow.Value ? "allow" : "deny") : null);
            if (effect is not ("allow" or "deny" or "inherit")) throw ApiException.Validation("effect", "Effect must be allow, deny or inherit.");
            if (!def.ApplicableRoles.Contains(target.Role)) throw ApiException.Validation("key", $"'{it.Key}' does not apply to role {target.Role}.");
            if (!s.IsAdmin)
            {
                if (!def.Delegatable || def.RequiresApproval) throw ApiException.Forbidden($"'{def.Key}' can only be granted by the Admin.");
                if (effect == "allow" && !await _a.CanPermitAsync(def.Key, r.FamilyId, ct)) throw ApiException.Forbidden($"You cannot grant '{def.Key}' because you do not hold it.");
                if (effect == "allow" && def.Module == "permissions" && def.Action != "view" && !await _a.CanPermitAsync("permissions.delegate", r.FamilyId, ct))
                    throw ApiException.Forbidden("You need 'permissions.delegate' to grant permissions.");
            }
            parsed.Add((def, effect, it.ExpiresAt.HasValue ? PermissionTime.Utc(it.ExpiresAt.Value) : null));
        }

        var existing = await _db.PermissionGrants.Where(g => g.UserId == userId && g.FamilyId == r.FamilyId).ToListAsync(ct);
        var ws = await _store.GetAsync(false, ct);
        var custom = await _store.GetCustomRolesAsync(ct);
        var now = _store.Now;
        var uid = userId.ToString();
        var inTargetFamily = r.FamilyId.HasValue && await _db.FamilyMembers.AnyAsync(m => m.UserId == userId && m.FamilyId == r.FamilyId.Value, ct);
        var audits = new List<WorkspaceAuditEntry>();
        if (!ws.Users.TryGetValue(uid, out var mods)) { mods = new(); ws.Users[uid] = mods; }

        string? customRoleId = custom.Assignments.GetValueOrDefault(uid);
        var customRole = customRoleId == null ? null : custom.Roles.FirstOrDefault(x => x.Id == customRoleId);

        foreach (var (def, effect, expiresAt) in parsed)
        {
            // ---- legacy row (kept in sync for older readers)
            var cur = existing.FirstOrDefault(g => PermissionCatalog.Normalize(g.Key) == def.Key);
            if (effect == "inherit") { if (cur != null) cur.IsDeleted = true; }
            else if (cur == null)
            {
                _db.PermissionGrants.Add(new PermissionGrant { UserId = userId, Key = def.Key, Allow = effect == "allow", FamilyId = r.FamilyId, GrantedBy = s.UserId, ExpiresAt = expiresAt, CreatedBy = s.UserId });
            }
            else { cur.Allow = effect == "allow"; cur.ExpiresAt = expiresAt; cur.GrantedBy = s.UserId; cur.Key = def.Key; }
            _db.AuditLogs.Add(new AuditLog { ActorId = s.UserId, Action = "permission." + effect, Entity = "PermissionGrant", EntityId = userId.ToString(), Detail = def.Key });

            // ---- workspace user grant (canonical)
            if (!mods.TryGetValue(def.Module, out var mg) || mg == null) { mg = new WorkspaceModuleGrant(); mods[def.Module] = mg; }
            var prev = mg.Actions.GetValueOrDefault(def.Action) ?? "inherit";
            if (effect == "inherit")
            {
                mg.Actions.Remove(def.Action);
                mg.Meta?.Remove(def.Action);
                if (mg.Actions.GetValueOrDefault("view") == "allow" && !mg.Actions.Any(a => a.Key != "view" && a.Value == "allow") && mg.Meta?.GetValueOrDefault("view")?.Tpl == "_auto")
                {
                    mg.Actions.Remove("view"); mg.Meta?.Remove("view");
                }
                if (mg.IsEmpty && mg.GroupIds == null && mg.StageIds == null && mg.FamilyIds == null) mods.Remove(def.Module);
            }
            else
            {
                mg.Actions[def.Action] = effect;
                mg.Meta ??= new();
                mg.Meta[def.Action] = new WorkspaceGrantMeta { By = s.UserId.ToString(), Role = s.Role, At = now, Exp = expiresAt };
                if (effect == "allow")
                {
                    if (def.Action != "view" && mg.Actions.GetValueOrDefault("view") == null)
                    {
                        mg.Actions["view"] = "allow";
                        mg.Meta["view"] = new WorkspaceGrantMeta { By = s.UserId.ToString(), Role = s.Role, At = now, Exp = expiresAt, Tpl = "_auto" };
                    }
                    if (mg.Scope == null && CustomRoles.ModuleGate.ContainsKey(def.Module))
                    {
                        var gateName = CustomRoles.ModuleGate[def.Module];
                        var gateScope = customRole == null ? null : customRole.Scopes.GetValueOrDefault(gateName) ?? "none";
                        var baseHeld = customRole == null
                            ? PermissionCatalog.OfModule(def.Module).Any(p => p.DefaultFor(target.Role))
                            : gateScope != "none";
                        if (!baseHeld) mg.Scope = "family";
                    }
                }
                // A legacy grant for a family the user does not belong to becomes explicit extra reach.
                if (r.FamilyId.HasValue && !inTargetFamily)
                {
                    mg.Scope ??= "family";
                    mg.FamilyIds ??= new();
                    if (!mg.FamilyIds.Contains(r.FamilyId.Value.ToString())) mg.FamilyIds.Add(r.FamilyId.Value.ToString());
                }
            }
            if (mods.TryGetValue(def.Module, out var still) && still != null && still.Actions.Count == 0 && string.IsNullOrEmpty(still.Scope) && still.GroupIds == null && still.StageIds == null && still.FamilyIds == null)
                mods.Remove(def.Module);
            if (mods.Count == 0) ws.Users.Remove(uid);
            if (effect != "inherit" || prev != "inherit")
            {
                var action = effect == "inherit" ? "revoke" : effect == "allow" ? "grant" : "deny";
                var targetFamily = target.Id.ToString();
                audits.Add(new WorkspaceAuditEntry
                {
                    At = now, ActorId = s.UserId.ToString(), Target = "user:" + targetFamily, Module = def.Module,
                    Summary = $"{action} {def.Key}", Action = action, Key = def.Key, Prev = prev, Next = effect,
                    Fam = r.FamilyId?.ToString() ?? "", Reason = "",
                });
            }
        }
        if (audits.Count > 0) ws.Audit.InsertRange(0, audits);
        await _store.SaveWorkspaceAsync(ws, ct);
        return ToGrantDtos(ws, userId);
    }

    public async Task<WorkspaceGrants> GetWorkspace(CancellationToken ct) => await _store.GetAsync(true, ct);

    public async Task<WorkspaceGrants> SaveWorkspace(WorkspaceGrants ws, CancellationToken ct)
    {
        if (ws == null) throw ApiException.Validation("workspace", "A workspace document is required.");
        PermissionWorkspaceStore.NormalizeWorkspace(ws);
        var cur = await _store.GetAsync(true, ct);
        var guard = new WorkspaceWriteGuard(_db, _a, _store);
        await guard.ValidateAsync(cur, ws, ct);
        PermissionWorkspaceStore.NormalizeWorkspace(ws);
        await _store.SaveWorkspaceAsync(ws, ct);
        return ws;
    }

    public async Task<WorkspaceGrants> ResetWorkspace(CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin) throw ApiException.Forbidden("Only the Admin can reset permissions.");
        var rows = await _db.PermissionGrants.ToListAsync(ct);
        foreach (var row in rows) row.IsDeleted = true;
        var ws = new WorkspaceGrants
        {
            Audit = new List<WorkspaceAuditEntry>
            {
                new() { At = _store.Now, ActorId = s.UserId.ToString(), Target = "all", Module = "*", Summary = "reset" },
            },
        };
        await _store.SaveWorkspaceAsync(ws, ct);
        return ws;
    }

    public async Task<CustomRoleSet> GetCustomRoles(CancellationToken ct) => await _store.GetCustomRolesAsync(ct);

    public async Task<CustomRoleSet> SaveCustomRoles(CustomRoleSet set, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin) throw ApiException.Forbidden("Only the Admin can manage custom roles.");
        if (set == null) throw ApiException.Validation("roles", "A custom-roles document is required.");
        PermissionWorkspaceStore.NormalizeCustomRoles(set);
        await _store.SaveCustomRolesAsync(set, ct);
        return set;
    }

    public async Task<CustomRoleSet> AssignCustomRole(Guid userId, AssignCustomRoleRequest r, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin) throw ApiException.Forbidden("Only the Admin can assign custom roles.");
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, ct) ?? throw ApiException.NotFound("User");
        if (!Roles.IsStaff(user.Role)) throw ApiException.Validation("userId", "Custom roles can only be assigned to staff accounts.");
        var set = await _store.GetCustomRolesAsync(ct);
        var rid = string.IsNullOrWhiteSpace(r.CustomRoleId) ? null : r.CustomRoleId.Trim();
        if (rid != null && !set.Roles.Any(x => x.Id == rid)) throw ApiException.Validation("customRoleId", $"Unknown custom role '{rid}'.");
        if (rid == null) set.Assignments.Remove(userId.ToString());
        else set.Assignments[userId.ToString()] = rid;
        await _store.SaveCustomRolesAsync(set, ct);
        return set;
    }

    private async Task<User> EnsureTargetAsync(Guid userId, Guid? familyId, CancellationToken ct)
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
