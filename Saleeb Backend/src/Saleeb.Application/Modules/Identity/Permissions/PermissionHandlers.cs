using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity.Permissions;

public sealed class GetPermissionCatalogHandler : IQueryHandler<GetPermissionCatalogQuery, List<PermissionDto>>
{
    public Task<List<PermissionDto>> Handle(GetPermissionCatalogQuery query, CancellationToken ct)
    {
        var list = PermissionCatalog.RuntimeAll
            .Select(p => new PermissionDto(p.Key, p.Module, p.Action, p.Sensitive, p.Delegatable, p.RequiresApproval, p.ApplicableRoles, p.Scopes, p.Category, p.Active))
            .ToList();
        return Task.FromResult(list);
    }
}

public sealed class GetMyPermissionsHandler(PermissionsSupport support) : IQueryHandler<GetMyPermissionsQuery, List<string>>
{
    public async Task<List<string>> Handle(GetMyPermissionsQuery query, CancellationToken ct)
    {
        if (query.FamilyId.HasValue) await support.Access.EnsureFamilyAsync(query.FamilyId.Value, ct);
        var res = new List<string>();
        foreach (var p in PermissionCatalog.RuntimeAll) if (await support.Access.CanPermitAsync(p.Key, query.FamilyId, ct)) res.Add(p.Key);
        return res;
    }
}

public sealed class GetUserGrantsHandler(PermissionsSupport support) : IQueryHandler<GetUserGrantsQuery, List<GrantDto>>
{
    public async Task<List<GrantDto>> Handle(GetUserGrantsQuery query, CancellationToken ct)
    {
        await support.Access.RequirePermissionAsync("permissions.view", null, ct);
        await support.EnsureTargetAsync(query.UserId, null, ct);
        var ws = await support.Store.GetAsync(false, ct);
        return PermissionsSupport.ToGrantDtos(ws, query.UserId);
    }
}

public sealed class SetUserGrantsHandler(PermissionsSupport support)
    : ICommandHandler<SetUserGrantsCommand, List<GrantDto>>
{
    public async Task<List<GrantDto>> Handle(SetUserGrantsCommand command, CancellationToken ct)
    {
        var userId = command.UserId;
        var r = command.Request;
        var _a = support.Access;
        var _store = support.Store;
        var _db = support.Db;

        if (r.Grants == null) throw ApiException.Validation("grants", "Grants are required.");
        if (r.FamilyId.HasValue) await _a.EnsureFamilyAsync(r.FamilyId.Value, ct);
        var s = await _a.ScopeAsync(ct);
        await _a.RequirePermissionAsync(s.IsAdmin ? "permissions.manage" : "permissions.delegate", r.FamilyId, ct);
        var target = await support.EnsureTargetAsync(userId, r.FamilyId, ct);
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
        var ws = await _store.GetAsync(false, ct, freshFromDatabase: true);
        var custom = await _store.GetCustomRolesAsync(ct, freshFromDatabase: true);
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
        await _store.SaveWorkspaceAsync(ws, ct, audits);
        return PermissionsSupport.ToGrantDtos(ws, userId);
    }
}

public sealed class GetPermissionWorkspaceHandler(PermissionsSupport support) : IQueryHandler<GetPermissionWorkspaceQuery, WorkspaceGrants>
{
    public Task<WorkspaceGrants> Handle(GetPermissionWorkspaceQuery query, CancellationToken ct) => support.Store.GetAsync(true, ct);
}

public sealed class SavePermissionWorkspaceHandler(PermissionsSupport support) : ICommandHandler<SavePermissionWorkspaceCommand, WorkspaceGrants>
{
    public async Task<WorkspaceGrants> Handle(SavePermissionWorkspaceCommand command, CancellationToken ct)
    {
        var ws = command.Workspace;
        var _store = support.Store;
        if (ws == null) throw ApiException.Validation("workspace", "A workspace document is required.");
        PermissionWorkspaceStore.NormalizeWorkspace(ws);
        var cur = await _store.GetAsync(true, ct, freshFromDatabase: true);
        var guard = new WorkspaceWriteGuard(support.Db, support.Access, _store);
        await guard.ValidateAsync(cur, ws, ct);
        PermissionWorkspaceStore.NormalizeWorkspace(ws);
        // Audit history is server-owned and stored in AuditLogs; never accept it from a client save.
        ws.Audit = cur.Audit.ToList();
        await _store.SaveWorkspaceAsync(ws, ct, newAudits: null);
        return ws;
    }
}

public sealed class ResetPermissionWorkspaceHandler(PermissionsSupport support) : ICommandHandler<ResetPermissionWorkspaceCommand, WorkspaceGrants>
{
    public async Task<WorkspaceGrants> Handle(ResetPermissionWorkspaceCommand command, CancellationToken ct)
    {
        var _a = support.Access;
        var _store = support.Store;
        var _db = support.Db;
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin) throw ApiException.Forbidden("Only the Admin can reset permissions.");
        var cur = await _store.GetAsync(false, ct, freshFromDatabase: true);
        var rows = await _db.PermissionGrants.ToListAsync(ct);
        foreach (var row in rows) row.IsDeleted = true;
        var resetAudits = new List<WorkspaceAuditEntry>
        {
            new() { At = _store.Now, ActorId = s.UserId.ToString(), Target = "all", Module = "*", Summary = "reset" },
        };
        var ws = new WorkspaceGrants
        {
            Audit = resetAudits.Concat(cur.Audit).ToList(),
        };
        await _store.SaveWorkspaceAsync(ws, ct, resetAudits);
        return ws;
    }
}

public sealed class GetCustomRolesHandler(PermissionsSupport support) : IQueryHandler<GetCustomRolesQuery, CustomRoleSet>
{
    public Task<CustomRoleSet> Handle(GetCustomRolesQuery query, CancellationToken ct) => support.Store.GetCustomRolesAsync(ct);
}

public sealed class SaveCustomRolesHandler(PermissionsSupport support) : ICommandHandler<SaveCustomRolesCommand, CustomRoleSet>
{
    public async Task<CustomRoleSet> Handle(SaveCustomRolesCommand command, CancellationToken ct)
    {
        var s = await support.Access.ScopeAsync(ct);
        if (!s.IsAdmin) throw ApiException.Forbidden("Only the Admin can manage custom roles.");
        var set = command.Roles;
        if (set == null) throw ApiException.Validation("roles", "A custom-roles document is required.");
        PermissionWorkspaceStore.NormalizeCustomRoles(set);
        await support.Store.SaveCustomRolesAsync(set, ct);
        return set;
    }
}

public sealed class AssignCustomRoleHandler(PermissionsSupport support) : ICommandHandler<AssignCustomRoleCommand, CustomRoleSet>
{
    public async Task<CustomRoleSet> Handle(AssignCustomRoleCommand command, CancellationToken ct)
    {
        var s = await support.Access.ScopeAsync(ct);
        if (!s.IsAdmin) throw ApiException.Forbidden("Only the Admin can assign custom roles.");
        var _db = support.Db;
        var _store = support.Store;
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == command.UserId, ct) ?? throw ApiException.NotFound("User");
        if (!Roles.IsStaff(user.Role)) throw ApiException.Validation("userId", "Custom roles can only be assigned to staff accounts.");
        var set = await _store.GetCustomRolesAsync(ct, freshFromDatabase: true);
        var rid = string.IsNullOrWhiteSpace(command.Request.CustomRoleId) ? null : command.Request.CustomRoleId.Trim();
        if (rid != null && !set.Roles.Any(x => x.Id == rid)) throw ApiException.Validation("customRoleId", $"Unknown custom role '{rid}'.");
        if (rid == null) set.Assignments.Remove(command.UserId.ToString());
        else set.Assignments[command.UserId.ToString()] = rid;
        await _store.SaveCustomRolesAsync(set, ct);
        return set;
    }
}
