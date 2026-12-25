using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Permissions;

/// <summary>Normalizes workspace and custom-role documents to the shape the Flutter clients expect.</summary>
public static class PermissionWorkspaceNormalizer
{
    public static void NormalizeWorkspace(WorkspaceGrants ws)
    {
        ws.Version = 1;
        ws.Roles ??= new();
        ws.Users ??= new();
        ws.Audit ??= new();
        NormalizeTable(ws.Roles);
        NormalizeTable(ws.Users);
        foreach (var e in ws.Roles.ToList()) if (e.Value.Count == 0) ws.Roles.Remove(e.Key);
        foreach (var e in ws.Users.ToList()) if (e.Value.Count == 0) ws.Users.Remove(e.Key);

        if (ws.Policies != null && ws.Policies.Count > 0)
        {
            var policies = new Dictionary<string, WorkspacePolicy>();
            foreach (var kv in ws.Policies)
            {
                var p = kv.Value ?? new WorkspacePolicy();
                var fid = string.IsNullOrWhiteSpace(p.FamilyId) ? kv.Key : p.FamilyId;
                p.FamilyId = fid;
                p.Delegation ??= new();
                foreach (var dk in p.Delegation.Keys.ToList())
                {
                    p.Delegation[dk] = (p.Delegation[dk] ?? new()).Where(x => !string.IsNullOrWhiteSpace(x)).Distinct().ToList();
                }
                p.AllowedModules = p.AllowedModules == null ? null : p.AllowedModules.Where(x => !string.IsNullOrWhiteSpace(x)).Distinct().ToList();
                p.LockedDeny = p.LockedDeny == null || p.LockedDeny.Count == 0 ? null : p.LockedDeny.Select(PermissionCatalog.Normalize).Where(x => x.Length > 0).Distinct().ToList();
                if (p.LockedDeny == null) p.LockedDeny = null;
                policies[fid] = p;
            }
            ws.Policies = policies;
        }
        else ws.Policies = null;

        if (ws.Templates != null && ws.Templates.Count > 0)
        {
            foreach (var t in ws.Templates)
            {
                t.Id ??= ""; t.Name ??= ""; t.Role ??= ""; t.CreatedBy ??= ""; t.Permissions ??= new();
                t.FamilyId = string.IsNullOrWhiteSpace(t.FamilyId) ? null : t.FamilyId;
                t.Description = string.IsNullOrWhiteSpace(t.Description) ? null : t.Description;
                foreach (var k in t.Permissions.Keys.ToList())
                {
                    if (string.IsNullOrWhiteSpace(t.Permissions[k])) t.Permissions.Remove(k);
                }
            }
        }
        else ws.Templates = null;

        if (ws.Audit.Count > 0)
        {
            ws.Audit = ws.Audit.Select((a, i) => (a, i)).OrderByDescending(x => x.a.At).ThenBy(x => x.i).Select(x => x.a).Take(500).ToList();
        }
        foreach (var a in ws.Audit)
        {
            a.ActorId ??= ""; a.Target ??= ""; a.Module ??= ""; a.Summary ??= "";
            a.Action = Blank(a.Action); a.Key = Blank(a.Key); a.Prev = Blank(a.Prev); a.Next = Blank(a.Next);
            a.Fam = Blank(a.Fam); a.Scope = Blank(a.Scope); a.Reason = Blank(a.Reason);
        }
        if (ws.TemplatesSeeded == true) ws.TemplatesSeeded = true; else ws.TemplatesSeeded = null;
        // Policies key should be familyId (already ensured above).
    }

    private static void NormalizeTable(Dictionary<string, Dictionary<string, WorkspaceModuleGrant>> table)
    {
        foreach (var (owner, mods) in table.ToList())
        {
            if (mods == null) { table.Remove(owner); continue; }
            foreach (var (module, g) in mods.ToList())
            {
                if (g == null) { mods.Remove(module); continue; }
                g.Actions ??= new();
                foreach (var ak in g.Actions.Keys.ToList())
                {
                    if (g.Actions[ak] is not ("allow" or "deny")) g.Actions.Remove(ak);
                }
                // A view allow that was auto-added for a non-view allow disappears with the last allow.
                if (g.Actions.GetValueOrDefault("view") == "allow"
                    && !g.Actions.Any(a => a.Key != "view" && a.Value == "allow")
                    && g.Meta?.GetValueOrDefault("view")?.Tpl == "_auto")
                {
                    g.Actions.Remove("view");
                    g.Meta?.Remove("view");
                }
                g.Scope = Blank(g.Scope);
                if (g.Scope == "none") g.Scope = null;
                if (g.Scope is not null and not ("self" or "classes" or "family" or "church" or "all")) g.Scope = null;
                g.FamilyIds = CleanList(g.FamilyIds);
                g.GroupIds = CleanList(g.GroupIds);
                g.StageIds = CleanList(g.StageIds);
                if (g.Meta != null)
                {
                    foreach (var mk in g.Meta.Keys.ToList())
                    {
                        var m = g.Meta[mk];
                        if (m == null) { g.Meta.Remove(mk); continue; }
                        m.By ??= "";
                        m.Role = Blank(m.Role);
                        m.Tpl = Blank(m.Tpl);
                        if (m.Locked != true) m.Locked = null;
                        m.At = PermissionTime.Utc(m.At);
                        if (m.Exp.HasValue) m.Exp = PermissionTime.Utc(m.Exp.Value);
                    }
                    if (g.Meta.Count == 0) g.Meta = null;
                }
                if (g.IsEmpty && g.GroupIds == null && g.StageIds == null && g.FamilyIds == null) mods.Remove(module);
            }
        }
    }

    private static List<string>? CleanList(List<string>? list)
    {
        if (list == null) return null;
        var clean = list.Where(x => !string.IsNullOrWhiteSpace(x)).Distinct().ToList();
        return clean.Count == 0 ? null : clean;
    }

    private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s;

    public static void NormalizeCustomRoles(CustomRoleSet set)
    {
        set.Roles ??= new();
        set.Assignments ??= new();
        var roles = new List<CustomRoleDto>();
        var seen = new HashSet<string>(StringComparer.Ordinal);
        foreach (var r in set.Roles)
        {
            if (r == null || string.IsNullOrWhiteSpace(r.Id) || !seen.Add(r.Id)) continue;
            r.NameAr = string.IsNullOrWhiteSpace(r.NameAr) ? r.Id : r.NameAr;
            r.NameEn = string.IsNullOrWhiteSpace(r.NameEn) ? r.Id : r.NameEn;
            r.BaseRole = r.BaseRole is Roles.Servant or Roles.AssistantSecretary or Roles.Secretary ? r.BaseRole : Roles.Servant;
            r.Scopes ??= new();
            var scopes = new Dictionary<string, string>();
            foreach (var kv in r.Scopes)
            {
                if (CustomRoles.PermissionNames.Contains(kv.Key) && CustomRoles.ScopeNames.Contains(kv.Value)) scopes[kv.Key] = kv.Value;
            }
            r.Scopes = scopes;
            roles.Add(r);
        }
        set.Roles = roles;
        var ids = roles.Select(r => r.Id).ToHashSet(StringComparer.Ordinal);
        var assignments = new Dictionary<string, string>();
        foreach (var kv in set.Assignments)
        {
            if (!string.IsNullOrWhiteSpace(kv.Key) && ids.Contains(kv.Value)) assignments[kv.Key] = kv.Value;
        }
        set.Assignments = assignments;
    }
}
