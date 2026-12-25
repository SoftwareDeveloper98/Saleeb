using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Permissions;

/// <summary>
/// Server-side validation for writes to the permission workspace. Admin writes are checked for
/// structural validity; delegated (non-admin) writes are checked with the same rules as the
/// Flutter <c>DelegationManager</c>/<c>AccessEngine</c> so the device cannot widen its own rights.
/// </summary>
internal sealed class WorkspaceWriteGuard
{
    private static readonly JsonSerializerOptions JsonOpts = PermissionWorkspaceStore.CreateJsonOptions();
    private static readonly HashSet<string> KnownModules = PermissionCatalog.RuntimeAll.Select(p => p.Module).ToHashSet(StringComparer.Ordinal);

    private readonly IIdentityDbContext _db;
    private readonly IAccessService _a;
    private readonly PermissionWorkspaceStore _store;

    public WorkspaceWriteGuard(IIdentityDbContext db, IAccessService a, PermissionWorkspaceStore store) { _db = db; _a = a; _store = store; }

    private static bool SameJson<T>(T a, T b) =>
        JsonNode.DeepEquals(JsonNode.Parse(JsonSerializer.Serialize(a, JsonOpts)), JsonNode.Parse(JsonSerializer.Serialize(b, JsonOpts)));

    private static bool MetaSame(WorkspaceGrantMeta? a, WorkspaceGrantMeta? b)
    {
        if (a == null || b == null) return a == null && b == null;
        return a.By == b.By && (a.Role ?? "") == (b.Role ?? "") && a.Exp == b.Exp && (a.Tpl ?? "") == (b.Tpl ?? "") && (a.Locked == true) == (b.Locked == true);
    }

    private static bool EmptyGuid(Guid g) => g == Guid.Empty;

    public async Task ValidateAsync(WorkspaceGrants cur, WorkspaceGrants next, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var now = _store.Now;
        if (s.IsAdmin) { await ValidateAdminAsync(next, now, ct); return; }
        await ValidateDelegatedAsync(s, cur, next, now, ct);
    }

    // ------------------------------------------------------------------ admin

    private async Task ValidateAdminAsync(WorkspaceGrants ws, DateTime now, CancellationToken ct)
    {
        void CheckModule(string module, WorkspaceModuleGrant mg)
        {
            if (module == "self") module = "self";
            if (!KnownModules.Contains(module)) throw ApiException.Validation("module", $"Unknown module '{module}'.");
            foreach (var a in mg.Actions.Keys)
            {
                var def = PermissionCatalog.Find(module + "." + a);
                if (def == null || def.Module != module) throw ApiException.Validation("actions", $"Unknown permission '{module}.{a}'.");
            }
        }
        foreach (var (roleKey, mods) in ws.Roles)
        {
            if (roleKey == Roles.Admin) throw ApiException.Validation("roles", $"Role '{roleKey}' cannot hold role-level grants.");
            foreach (var (module, mg) in mods)
            {
                // Students only hold their own-account abilities (module `self`); staff never do.
                if (roleKey == Roles.Student && module != "self") throw ApiException.Validation("roles", $"Students cannot hold '{module}' grants.");
                if (roleKey != Roles.Student && module == "self") throw ApiException.Validation("roles", "Only students hold self permissions.");
                CheckModule(module, mg);
                if (roleKey == Roles.Student)
                {
                    foreach (var a in mg.Actions.Keys)
                        if (PermissionCatalog.Find("self." + a) is not { StudentDefault: true }) throw ApiException.Validation("actions", $"'self.{a}' does not apply to students.");
                    if (mg.Scope != null || mg.FamilyIds is { Count: > 0 }) throw ApiException.Validation("scope", "Student abilities have no scope.");
                }
            }
        }
        foreach (var (_, mods) in ws.Users) foreach (var (module, mg) in mods) CheckModule(module, mg);

        if (ws.Policies != null)
        {
            var familyIds = await _db.Families.AsNoTracking().Select(f => f.Id).ToListAsync(ct);
            var knownFamilies = familyIds.Select(f => f.ToString()).ToHashSet(StringComparer.Ordinal);
            foreach (var (key, p) in ws.Policies)
            {
                if (p == null) continue;
                if (!knownFamilies.Contains(key)) throw ApiException.Validation("policy", $"Unknown family '{key}'.");
                if (p.AllowedModules != null)
                {
                    p.AllowedModules = p.AllowedModules.Distinct().ToList();
                    foreach (var m in p.AllowedModules) if (!KnownModules.Contains(m) || m == "self") throw ApiException.Validation("allowedModules", $"Unknown module '{m}'.");
                    if (p.AllowedModules.Count == 0) p.AllowedModules = new List<string>();
                }
                if (p.LockedDeny != null)
                {
                    p.LockedDeny = p.LockedDeny.Select(PermissionCatalog.Normalize).Where(k => k.Length > 0).Distinct().ToList();
                    foreach (var k in p.LockedDeny) if (PermissionCatalog.Find(k) == null) throw ApiException.Validation("lockedDeny", $"Unknown permission '{k}'.");
                }
                if (p.Delegation != null)
                {
                    foreach (var dk in p.Delegation.Keys.ToList())
                    {
                        var vals = (p.Delegation[dk] ?? new()).Select(PermissionCatalog.Normalize).Where(k => k.Length > 0).Distinct().ToList();
                        foreach (var k in vals) if (PermissionCatalog.Find(k) == null) throw ApiException.Validation("delegation", $"Unknown permission '{k}'.");
                        p.Delegation[dk] = vals;
                    }
                }
            }
        }

        if (ws.Templates != null)
        {
            foreach (var t in ws.Templates)
            {
                if (t == null) continue;
                if (!new[] { Roles.Secretary, Roles.AssistantSecretary, Roles.Servant, Roles.Student }.Contains(t.Role))
                    throw ApiException.Validation("role", $"Invalid template role '{t.Role}'.");
                if (string.IsNullOrWhiteSpace(t.Name) || t.Name.Trim().Length > 80) throw ApiException.Validation("name", "Template name must be 1-80 characters.");
                foreach (var (key, v) in t.Permissions.ToList())
                {
                    var norm = PermissionCatalog.Normalize(key);
                    var def = PermissionCatalog.Find(norm);
                    if (def == null) throw ApiException.Validation("permissions", $"Unknown permission '{key}'.");
                    if (!def.AppliesTo(t.Role)) throw ApiException.Validation("permissions", $"'{norm}' does not apply to role {t.Role}.");
                    if (norm != key) { t.Permissions.Remove(key); t.Permissions[norm] = v; }
                }
                t.Name = t.Name.Trim();
            }
        }
        _ = now;
    }

    // ------------------------------------------------------------------ delegated managers

    private async Task ValidateDelegatedAsync(UserScope s, WorkspaceGrants cur, WorkspaceGrants next, DateTime now, CancellationToken ct)
    {
        if (!SameJson(cur.Roles, next.Roles)) throw ApiException.Forbidden("Only the Admin can change role-level grants.");
        if (!SameJson(cur.Policies ?? new(), next.Policies ?? new())) throw ApiException.Forbidden("Only the Admin can change family policies.");

        // ---- users
        var oldUsers = cur.Users ?? new();
        var newUsers = next.Users ?? new();
        foreach (var uid in oldUsers.Keys.Union(newUsers.Keys).ToList())
        {
            var oldMods = oldUsers.GetValueOrDefault(uid) ?? new();
            var newMods = newUsers.GetValueOrDefault(uid) ?? new();
            if (SameJson(oldMods, newMods)) continue;
            if (!Guid.TryParse(uid, out var targetId)) throw ApiException.Forbidden("Invalid target user.");
            var target = await _db.Users.FirstOrDefaultAsync(u => u.Id == targetId, ct) ?? throw ApiException.NotFound("User");
            var fam = await ChooseTargetFamilyAsync(s, target, ct);
            await EnsureCanManageAsync(s, target, fam, cur, ct);
            var reach = s.Role == Roles.Secretary ? null : await ReachGroupsAsync(s, fam, cur, ct);
            await ValidateUserDiffAsync(s, target, fam, oldMods, newMods, reach, now, ct);
        }

        // ---- templates
        var oldTpls = (cur.Templates ?? new()).Where(t => t != null).GroupBy(t => t.Id).ToDictionary(g => g.Key, g => g.First());
        var newTpls = (next.Templates ?? new()).Where(t => t != null).GroupBy(t => t.Id).ToDictionary(g => g.Key, g => g.First());
        foreach (var id in oldTpls.Keys.Union(newTpls.Keys).ToList())
        {
            var oldT = oldTpls.GetValueOrDefault(id);
            var newT = newTpls.GetValueOrDefault(id);
            if (SameJson(oldT, newT)) continue;
            Guid? ownFam = await OwnFamilyAsync(s.UserId, ct);
            var famStr = ownFam?.ToString() ?? "";
            // Template ids must be stable and non-empty
            if (newT != null && (string.IsNullOrWhiteSpace(newT.Id) || newT.Id.Length > 100)) throw ApiException.Validation("id", "Invalid template id.");
            if (newT == null)
            {
                if (oldT == null) continue;
                if (famStr == "" || oldT.FamilyId != famStr || Roles.Rank(oldT.Role) >= Roles.Rank(s.Role))
                    throw ApiException.Forbidden("You cannot delete this template.");
                continue;
            }
            if (!new[] { Roles.Secretary, Roles.AssistantSecretary, Roles.Servant, Roles.Student }.Contains(newT.Role))
                throw ApiException.Validation("role", $"Invalid template role '{newT.Role}'.");
            if (string.IsNullOrWhiteSpace(newT.Name) || newT.Name.Trim().Length > 80) throw ApiException.Validation("name", "Template name must be 1-80 characters.");
            if (oldT != null && (oldT.FamilyId ?? "") != (newT.FamilyId ?? "")) throw ApiException.Forbidden("A template's family cannot be changed.");
            if (famStr == "" || newT.FamilyId != famStr) throw ApiException.Forbidden("You can only manage templates of your own family.");
            if (Roles.Rank(newT.Role) >= Roles.Rank(s.Role)) throw ApiException.Forbidden("You can only create templates for lower roles.");
            if (oldT != null && oldT.CreatedBy != s.UserId.ToString())
            {
                var creatorRank = await CreatorRankAsync(oldT.CreatedBy, ct);
                if (creatorRank > Roles.Rank(s.Role)) throw ApiException.Forbidden("This template was created by a higher role.");
            }
            var normalized = new Dictionary<string, string>();
            foreach (var (key, v) in newT.Permissions)
            {
                var def = PermissionCatalog.Find(PermissionCatalog.Normalize(key));
                if (def == null) throw ApiException.Validation("permissions", $"Unknown permission '{key}'.");
                if (!def.AppliesTo(newT.Role)) throw ApiException.Validation("permissions", $"'{def.Key}' does not apply to role {newT.Role}.");
                if (v == "allow")
                {
                    if (!def.Delegatable || def.RequiresApproval) throw ApiException.Forbidden($"'{def.Key}' can only be granted by the Admin.");
                    if (!await _a.CanPermitAsync(def.Key, ownFam, ct)) throw ApiException.Forbidden($"You cannot include '{def.Key}' because you do not hold it.");
                }
                normalized[def.Key] = v;
            }
            newT.Permissions = normalized;
            newT.Name = newT.Name.Trim();
            newT.CreatedBy = oldT?.CreatedBy ?? s.UserId.ToString();
            newT.UpdatedAt = now;
        }
    }

    private async Task<Guid?> OwnFamilyAsync(Guid userId, CancellationToken ct) =>
        await _db.FamilyMembers.AsNoTracking().Where(m => m.UserId == userId).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);

    private async Task<int> CreatorRankAsync(string createdBy, CancellationToken ct)
    {
        if (!Guid.TryParse(createdBy, out var id)) return 0;
        var role = await _db.Users.AsNoTracking().Where(u => u.Id == id).Select(u => u.Role).FirstOrDefaultAsync(ct);
        return role == null ? 0 : Roles.Rank(role);
    }

    private async Task<Guid> ChooseTargetFamilyAsync(UserScope s, User target, CancellationToken ct)
    {
        var fams = await _db.FamilyMembers.AsNoTracking().Where(m => m.UserId == target.Id).Select(m => m.FamilyId).ToListAsync(ct);
        if (s.Role == Roles.Admin) return fams.FirstOrDefault();
        var mine = fams.Where(s.FamilyIds.Contains).OrderBy(x => x).ToList();
        if (mine.Count > 0) return mine[0];
        throw ApiException.Forbidden("The target is outside your family.");
    }

    private async Task EnsureCanManageAsync(UserScope s, User target, Guid fam, WorkspaceGrants ws, CancellationToken ct)
    {
        if (s.IsAdmin) return;
        if (target.Id == s.UserId) throw ApiException.Forbidden("You cannot change your own permissions.");
        if (target.Role == Roles.Admin) throw ApiException.Forbidden("Admin permissions cannot be changed.");
        if (s.IsStudent) throw ApiException.Forbidden("Students cannot manage permissions.");
        if (Roles.Rank(target.Role) >= Roles.Rank(s.Role)) throw ApiException.Forbidden("You can only manage people below your own role.");
        if (EmptyGuid(fam) || !s.FamilyIds.Contains(fam)) throw ApiException.Forbidden("The target is outside your family.");
        if (target.Role == Roles.Student)
        {
            var policy = ws.Policies?.GetValueOrDefault(fam.ToString());
            if (policy?.StudentPermissionsEnabled != true) throw ApiException.Forbidden("Student permissions are disabled for this family.");
        }
        if (!await _a.CanPermitAsync("permissions.manage", fam, ct)) throw ApiException.Forbidden("Missing permission 'permissions.manage'.");
        if (s.Role == Roles.Secretary) return;
        var reach = await ReachGroupsAsync(s, fam, ws, ct);
        if (target.Role == Roles.Student)
        {
            var now = _store.Now;
            var assign = await (from ga in _db.GroupAssignments.AsNoTracking()
                                join g in _db.Groups.AsNoTracking() on ga.GroupId equals g.Id
                                where ga.UserId == target.Id && ga.AssignmentRole == "student" && g.FamilyId == fam && (ga.To == null || ga.To > now)
                                orderby ga.CreatedAt
                                select ga).FirstOrDefaultAsync(ct);
            if (assign == null || !reach.Contains(assign.GroupId)) throw ApiException.Forbidden("The student is outside your scope.");
            if (s.Role == Roles.Servant && assign.ServantId.HasValue && assign.ServantId.Value != s.UserId) throw ApiException.Forbidden("The student is outside your scope.");
            return;
        }
        if (target.Role == Roles.Servant)
        {
            if (s.Role != Roles.AssistantSecretary) throw ApiException.Forbidden("You can only manage people below your own role.");
            var now = _store.Now;
            var theirGroups = await _db.GroupAssignments.AsNoTracking().Where(a => a.UserId == target.Id && (a.To == null || a.To > now)).Select(a => a.GroupId).ToListAsync(ct);
            if (!theirGroups.Any(reach.Contains)) throw ApiException.Forbidden("The servant is outside your scope.");
            return;
        }
        throw ApiException.Forbidden("You can only manage people below your own role.");
    }

    /// <summary>Groups the manager reaches in one family, narrowed by any group/stage limits on their `permissions` grant.</summary>
    private async Task<HashSet<Guid>> ReachGroupsAsync(UserScope s, Guid fam, WorkspaceGrants ws, CancellationToken ct)
    {
        if (s.IsAdmin) return new HashSet<Guid>(await _db.Groups.AsNoTracking().Where(g => g.FamilyId == fam).Select(g => g.Id).ToListAsync(ct));
        if (s.Role == Roles.Secretary) return new HashSet<Guid>(await _db.Groups.AsNoTracking().Where(g => g.FamilyId == fam).Select(g => g.Id).ToListAsync(ct));
        var mine = (await _db.Groups.AsNoTracking().Where(g => g.FamilyId == fam && s.GroupIds.Contains(g.Id)).Select(g => new { g.Id, g.StageId }).ToListAsync(ct));
        var set = mine.ToDictionary(x => x.Id, x => x.StageId);
        var mg = ws.Users.GetValueOrDefault(s.UserId.ToString())?.GetValueOrDefault("permissions");
        if (mg != null)
        {
            if (mg.GroupIds is { Count: > 0 })
            {
                var lim = mg.GroupIds.Select(x => Guid.TryParse(x, out var g) ? g : Guid.Empty).Where(g => g != Guid.Empty).ToHashSet();
                foreach (var id in set.Keys.ToList()) if (!lim.Contains(id)) set.Remove(id);
            }
            if (mg.StageIds is { Count: > 0 })
            {
                var lim = mg.StageIds.Select(x => Guid.TryParse(x, out var g) ? g : Guid.Empty).Where(g => g != Guid.Empty).ToHashSet();
                foreach (var (id, stage) in set.ToList()) if (!lim.Contains(stage)) set.Remove(id);
            }
        }
        return set.Keys.ToHashSet();
    }

    private async Task ValidateUserDiffAsync(UserScope s, User target, Guid fam, Dictionary<string, WorkspaceModuleGrant> oldMods,
        Dictionary<string, WorkspaceModuleGrant> newMods, HashSet<Guid>? reach, DateTime now, CancellationToken ct)
    {
        var policy = await PolicyAsync(fam, ct);
        foreach (var module in oldMods.Keys.Union(newMods.Keys).ToList())
        {
            var oldMg = oldMods.GetValueOrDefault(module);
            var newMg = newMods.GetValueOrDefault(module);
            if (SameJson(oldMg, newMg)) continue;
            if (module != "self" && !KnownModules.Contains(module)) throw ApiException.Validation("module", $"Unknown module '{module}'.");
            if (module == "self" && target.Role != Roles.Student) throw ApiException.Validation("module", "Only students hold self permissions.");

            if (newMg != null)
            {
                if (newMg.Scope != null && newMg.Scope != "family") throw ApiException.Forbidden("You cannot widen the scope of a grant.");
                foreach (var fid in newMg.FamilyIds ?? new())
                {
                    if (!oldMg?.FamilyIds?.Contains(fid) ?? true) throw ApiException.Forbidden("You cannot grant access to another family.");
                }
                await ValidateNarrowingAsync(newMg, fam, reach, ct);
            }

            var oldActions = oldMg?.Actions ?? new();
            var newActions = newMg?.Actions ?? new();
            foreach (var act in oldActions.Keys.Union(newActions.Keys).ToList())
            {
                var oldE = oldActions.GetValueOrDefault(act);
                var newE = newActions.GetValueOrDefault(act);
                var oldMeta = oldMg?.Meta?.GetValueOrDefault(act);
                var newMeta = newMg?.Meta?.GetValueOrDefault(act);
                if (oldE == newE && MetaSame(oldMeta, newMeta)) continue;

                var def = PermissionCatalog.Find(module + "." + act);
                if (def == null || def.Module != module) throw ApiException.Validation("key", $"Unknown permission '{module}.{act}'.");

                if (target.Role == Roles.Student)
                {
                    if (module != "self" || !def.StudentDefault) throw ApiException.Validation("key", $"'{def.Key}' does not apply to this role.");
                    if (newE == null) { CheckExistingMeta(s, oldMeta); continue; }
                    CheckExistingMeta(s, oldMeta);
                    if (newMeta?.Exp != null && PermissionTime.Utc(newMeta.Exp.Value) <= now) throw ApiException.Forbidden("The expiry must be in the future.");
                    var mg = newMg!;
                    if (mg.Meta == null) mg.Meta = new();
                    mg.Meta[act] = new WorkspaceGrantMeta
                    {
                        By = s.UserId.ToString(), Role = s.Role, At = now,
                        Exp = newMeta?.Exp, Tpl = Blank(newMeta?.Tpl), Locked = null,
                    };
                    continue;
                }

                if (!def.AppliesTo(target.Role)) throw ApiException.Validation("key", $"'{def.Key}' does not apply to role {target.Role}.");
                if (newE == null)
                {
                    CheckExistingMeta(s, oldMeta);
                    continue;
                }
                if (newMeta?.Exp != null && PermissionTime.Utc(newMeta.Exp.Value) <= now) throw ApiException.Forbidden("The expiry must be in the future.");
                CheckExistingMeta(s, oldMeta);
                if (policy != null)
                {
                    if (policy.LockedDeny?.Contains(def.Key) == true) throw ApiException.Forbidden($"'{def.Key}' is locked by the family policy.");
                    if (policy.AllowedModules != null && def.Module != "permissions" && !policy.AllowedModules.Contains(def.Module))
                        throw ApiException.Forbidden($"Module '{def.Module}' is disabled for this family.");
                    if (policy.Delegation != null && policy.Delegation.TryGetValue($"{s.Role}>{target.Role}", out var pair) && pair != null && !pair.Contains(def.Key))
                        throw ApiException.Forbidden($"The family policy does not allow you to grant '{def.Key}'.");
                }
                if (newE == "allow")
                {
                    if (!def.Delegatable) throw ApiException.Forbidden($"'{def.Key}' can only be granted by the Admin.");
                    if (def.RequiresApproval) throw ApiException.Forbidden($"'{def.Key}' requires Admin approval.");
                    if (!await _a.CanPermitAsync(def.Key, fam, ct)) throw ApiException.Forbidden($"You cannot grant '{def.Key}' because you do not hold it.");
                    if (def.Module == "permissions" && def.Action != "view" && !await _a.CanPermitAsync("permissions.delegate", fam, ct))
                        throw ApiException.Forbidden("You need 'permissions.delegate' to grant permissions.");
                }
                if (newMeta?.Locked == true) throw ApiException.Forbidden("Only the Admin can lock a permission.");
                var mg2 = newMg!;
                if (mg2.Meta == null) mg2.Meta = new();
                mg2.Meta[act] = new WorkspaceGrantMeta
                {
                    By = s.UserId.ToString(), Role = s.Role, At = now,
                    Exp = newMeta?.Exp, Tpl = Blank(newMeta?.Tpl), Locked = null,
                };
            }

            // Any allow implies an implicit view allow (auto view), mirroring DelegationManager._write.
            if (newMg != null && module != "self" && newMg.Actions.Values.Contains("allow"))
            {
                var viewKey = "view";
                var viewDef = PermissionCatalog.Find(module + "." + viewKey);
                var viewEffect = newMg.Actions.GetValueOrDefault(viewKey);
                var viewMeta = newMg.Meta?.GetValueOrDefault(viewKey);
                var expired = viewMeta?.Exp != null && PermissionTime.Utc(viewMeta.Exp.Value) <= now;
                if (viewDef != null && (viewEffect == null || expired))
                {
                    var anyNonViewAllow = newMg.Actions.Any(a => a.Key != viewKey && a.Value == "allow");
                    if (anyNonViewAllow)
                    {
                        // Only add when the manager could otherwise view (they hold the module by granting an action).
                        newMg.Actions[viewKey] = "allow";
                        newMg.Meta ??= new();
                        var srcMeta = newMg.Meta.Values.FirstOrDefault(m => m != null);
                        newMg.Meta[viewKey] = new WorkspaceGrantMeta
                        {
                            By = s.UserId.ToString(), Role = s.Role, At = now,
                            Exp = srcMeta?.Exp, Tpl = "_auto",
                        };
                    }
                }
            }
        }
    }

    private async Task<WorkspacePolicy?> PolicyAsync(Guid fam, CancellationToken ct)
    {
        var ws = await _store.GetAsync(false, ct);
        return ws.Policies?.GetValueOrDefault(fam.ToString());
    }

    private static void CheckExistingMeta(UserScope s, WorkspaceGrantMeta? oldMeta)
    {
        if (oldMeta == null) return;
        if (oldMeta.Locked == true) throw ApiException.Forbidden("This permission is locked by the Admin.");
        if (!string.IsNullOrEmpty(oldMeta.Role) && Roles.Rank(oldMeta.Role) > Roles.Rank(s.Role))
            throw ApiException.Forbidden("This permission was set by a higher role.");
    }

    private async Task ValidateNarrowingAsync(WorkspaceModuleGrant mg, Guid fam, HashSet<Guid>? reach, CancellationToken ct)
    {
        foreach (var gidStr in mg.GroupIds ?? new())
        {
            if (!Guid.TryParse(gidStr, out var gid)) throw ApiException.Validation("groupIds", "Invalid group id.");
            var group = await _db.Groups.AsNoTracking().Where(g => g.Id == gid).Select(g => new { g.FamilyId }).FirstOrDefaultAsync(ct);
            if (group == null || group.FamilyId != fam) throw ApiException.Forbidden("The group is outside the target's family.");
            if (reach != null && !reach.Contains(gid)) throw ApiException.Forbidden("The group is outside your scope.");
        }
        foreach (var sidStr in mg.StageIds ?? new())
        {
            if (!Guid.TryParse(sidStr, out var sid)) throw ApiException.Validation("stageIds", "Invalid stage id.");
            var stage = await _db.Stages.AsNoTracking().Where(s => s.Id == sid).Select(s => new { s.FamilyId }).FirstOrDefaultAsync(ct);
            if (stage == null || stage.FamilyId != fam) throw ApiException.Forbidden("The stage is outside the target's family.");
            if (reach != null)
            {
                var stageGroups = await _db.Groups.AsNoTracking().Where(g => g.StageId == sid && g.FamilyId == fam).Select(g => g.Id).ToListAsync(ct);
                if (!stageGroups.Any(reach.Contains)) throw ApiException.Forbidden("The stage is outside your scope.");
            }
        }
    }

    private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s;
}
