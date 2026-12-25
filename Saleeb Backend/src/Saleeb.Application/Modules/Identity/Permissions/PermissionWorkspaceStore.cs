using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity.Permissions;

/// <summary>Maintains the JSON documents that back the Flutter permission workspace and custom roles.</summary>
public sealed class PermissionWorkspaceStore : ICustomRoleStore
{
    public const string WorkspaceKey = "rbac.workspace";
    public const string CustomRolesKey = "rbac.custom_roles";
    public const string WorkspaceAuditEntity = "PermissionWorkspace";

    private static readonly JsonSerializerOptions JsonOptions = CreateJsonOptions();
    private static readonly TimeSpan CacheTtl = TimeSpan.FromMinutes(5);
    private const string WorkspaceCacheKey = "rbac.workspace.v1";
    private const string CustomRolesCacheKey = "rbac.custom_roles.v1";
    private readonly IIdentityDbContext _db;
    private readonly IClock _clock;
    private readonly IMemoryCache _cache;
    private WorkspaceGrants? _workspace;
    private CustomRoleSet? _custom;
    private bool _workspaceRowLoaded;

    public PermissionWorkspaceStore(IIdentityDbContext db, IClock clock, IMemoryCache cache) { _db = db; _clock = clock; _cache = cache; }

    public DateTime Now => PermissionTime.Utc(_clock.UtcNow);

    public static void NormalizeWorkspace(WorkspaceGrants ws) => PermissionWorkspaceNormalizer.NormalizeWorkspace(ws);
    public static void NormalizeCustomRoles(CustomRoleSet set) => PermissionWorkspaceNormalizer.NormalizeCustomRoles(set);
    public static IReadOnlyList<CustomRoleDto> SampleCustomRoles => PermissionWorkspaceSeeder.SampleCustomRoles;
    public static List<WorkspaceTemplate> DefaultTemplates(DateTime at) => PermissionWorkspaceSeeder.DefaultTemplates(at);

    public static JsonSerializerOptions CreateJsonOptions()
    {
        var o = new JsonSerializerOptions(JsonSerializerDefaults.Web)
        {
            PropertyNameCaseInsensitive = true,
            DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
        };
        o.Converters.Add(new WorkspaceDateTimeConverter());
        return o;
    }

    private static T? Deserialize<T>(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return default;
        try { return JsonSerializer.Deserialize<T>(json, JsonOptions); }
        catch (JsonException) { return default; }
    }

    private static string Serialize<T>(T value) => JsonSerializer.Serialize(value, JsonOptions);

    private async Task<AppSetting?> RowAsync(string key, CancellationToken ct) =>
        await _db.AppSettings.FirstOrDefaultAsync(s => s.Key == key, ct);

    public async Task<WorkspaceGrants> GetAsync(bool seedTemplates = false, CancellationToken ct = default, bool freshFromDatabase = false)
    {
        if (_workspace == null || freshFromDatabase)
        {
            // Reads can be served from the short-lived shared cache. Writes bypass it so the row
            // is tracked together with its rowversion and a concurrent edit becomes a 409.
            if (!freshFromDatabase && _cache.TryGetValue<string>(WorkspaceCacheKey, out var cachedJson) && !string.IsNullOrWhiteSpace(cachedJson))
            {
                _workspace = Deserialize<WorkspaceGrants>(cachedJson) ?? new WorkspaceGrants();
                _workspaceRowLoaded = false;
            }
            else
            {
                _workspace = await LoadWorkspaceFromDatabaseAsync(ct);
                _workspaceRowLoaded = true;
            }
            PermissionWorkspaceNormalizer.NormalizeWorkspace(_workspace);
            _cache.Set(WorkspaceCacheKey, Serialize(_workspace), CacheTtl);
        }
        PermissionWorkspaceNormalizer.NormalizeWorkspace(_workspace);
        if (seedTemplates && _workspace.TemplatesSeeded != true)
        {
            if (!_workspaceRowLoaded)
            {
                // Seeding writes the row, so load it tracked instead of persisting from cached state.
                _workspace = await LoadWorkspaceFromDatabaseAsync(ct);
                _workspaceRowLoaded = true;
                PermissionWorkspaceNormalizer.NormalizeWorkspace(_workspace);
            }
            if (_workspace.TemplatesSeeded != true)
            {
                PermissionWorkspaceSeeder.SeedDefaultTemplates(_workspace, Now);
                await PersistAsync(_workspace, ct);
            }
            else
            {
                _cache.Set(WorkspaceCacheKey, Serialize(_workspace), CacheTtl);
            }
        }
        return _workspace;
    }

    private async Task<WorkspaceGrants> LoadWorkspaceFromDatabaseAsync(CancellationToken ct)
    {
        var row = await RowAsync(WorkspaceKey, ct);
        WorkspaceGrants ws;
        if (row != null && !string.IsNullOrWhiteSpace(row.Json))
        {
            ws = Deserialize<WorkspaceGrants>(row.Json) ?? new WorkspaceGrants();
            PermissionWorkspaceNormalizer.NormalizeWorkspace(ws);
            var legacyAudit = ws.Audit.ToList();
            if (legacyAudit.Count > 0)
            {
                // Older workspace documents embedded the audit trail. Move any entries that are not
                // already durable into AuditLogs (deduplicated by content and stable id, so parallel
                // first reads cannot duplicate history), strip the embedded copy from the stored
                // document, and keep the complete response history for this request.
                var dbAudit = await LoadAuditAsync(ct);
                var known = dbAudit.Select(AuditKey).ToHashSet(StringComparer.Ordinal);
                var missing = new List<WorkspaceAuditEntry>();
                foreach (var entry in legacyAudit)
                    if (known.Add(AuditKey(entry))) missing.Add(entry);
                var addedRows = missing.Count > 0 ? AddWorkspaceAuditRows(missing, stableIds: true) : new List<AuditLog>();
                ws.Audit = new List<WorkspaceAuditEntry>();
                row.Json = Serialize(ws);
                row.UpdatedAt = Now;
                try { await _db.SaveChangesAsync(ct); }
                catch (DbUpdateException ex) when (ex is DbUpdateConcurrencyException || PersistenceErrors.IsUniqueViolation(ex))
                {
                    // Another request migrated the same history or saved the workspace first.
                    // Undo only the rows staged by this migration; keep the tracked workspace row
                    // with its original concurrency token so later writes still detect conflicts.
                    foreach (var auditRow in addedRows)
                    {
                        var entry = _db.ChangeTracker.Entries<AuditLog>().FirstOrDefault(x => ReferenceEquals(x.Entity, auditRow));
                        if (entry != null) entry.State = EntityState.Detached;
                    }
                    var trackedRow = _db.ChangeTracker.Entries<AppSetting>().First(x => ReferenceEquals(x.Entity, row));
                    trackedRow.CurrentValues.SetValues(trackedRow.OriginalValues);
                    trackedRow.State = EntityState.Unchanged;
                }
                ws.Audit = dbAudit.Concat(missing).ToList();
                PermissionWorkspaceNormalizer.NormalizeWorkspace(ws);
            }
            _workspaceRowLoaded = true;
        }
        else
        {
            ws = await ImportLegacyAsync(ct);
            PermissionWorkspaceNormalizer.NormalizeWorkspace(ws);
            if (ws.Users.Count > 0 || ws.Audit.Count > 0)
            {
                // Persists through the same tracked row (or inserts one when absent).
                await PersistAsync(ws, ct, ws.Audit.Count > 0 ? ws.Audit.ToList() : null);
            }
            _workspaceRowLoaded = true;
        }
        return ws;
    }

    /// <summary>Reads cached custom roles, or reloads the row when a write needs its current concurrency token.</summary>
    public async Task<CustomRoleSet> GetCustomRolesAsync(CancellationToken ct = default, bool freshFromDatabase = false)
    {
        if (_custom != null && !freshFromDatabase) return _custom;
        if (!freshFromDatabase && _cache.TryGetValue<string>(CustomRolesCacheKey, out var cachedJson) && !string.IsNullOrWhiteSpace(cachedJson))
        {
            _custom = Deserialize<CustomRoleSet>(cachedJson) ?? new CustomRoleSet();
            PermissionWorkspaceNormalizer.NormalizeCustomRoles(_custom);
            return _custom;
        }
        var row = await RowAsync(CustomRolesKey, ct);
        _custom = row == null ? new CustomRoleSet() : (Deserialize<CustomRoleSet>(row.Json) ?? new CustomRoleSet());
        PermissionWorkspaceNormalizer.NormalizeCustomRoles(_custom);
        _cache.Set(CustomRolesCacheKey, Serialize(_custom), CacheTtl);
        return _custom;
    }

    public async Task SaveWorkspaceAsync(WorkspaceGrants ws, CancellationToken ct = default, IReadOnlyList<WorkspaceAuditEntry>? newAudits = null)
    {
        PermissionWorkspaceNormalizer.NormalizeWorkspace(ws);
        await PersistAsync(ws, ct, newAudits);
        _workspace = ws;
        _workspaceRowLoaded = true;
    }

    public async Task SaveCustomRolesAsync(CustomRoleSet set, CancellationToken ct = default)
    {
        PermissionWorkspaceNormalizer.NormalizeCustomRoles(set);
        await PersistAsync(set, CustomRolesKey, ct);
        _custom = set;
    }

    private async Task PersistAsync(WorkspaceGrants ws, CancellationToken ct, IReadOnlyList<WorkspaceAuditEntry>? newAudits = null)
    {
        ws.Version = 1;
        PermissionWorkspaceNormalizer.NormalizeWorkspace(ws);
        var row = await RowAsync(WorkspaceKey, ct);
        if (newAudits is { Count: > 0 }) AddWorkspaceAuditRows(newAudits);
        var audit = ws.Audit;
        ws.Audit = new List<WorkspaceAuditEntry>();
        string json;
        try { json = Serialize(ws); } finally { ws.Audit = audit; }
        var isNew = row == null;
        if (row == null) _db.AppSettings.Add(new AppSetting { Key = WorkspaceKey, Json = json });
        else { row.Json = json; row.UpdatedAt = Now; }
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateConcurrencyException)
        {
            _workspace = null;
            _workspaceRowLoaded = false;
            _cache.Remove(WorkspaceCacheKey);
            throw;
        }
        catch (DbUpdateException) when (isNew)
        {
            _workspace = null;
            _workspaceRowLoaded = false;
            _cache.Remove(WorkspaceCacheKey);
            throw ApiException.Conflict("The permission workspace was changed by someone else. Reload it and try again.", "concurrency_conflict");
        }
        _workspaceRowLoaded = true;
        _cache.Set(WorkspaceCacheKey, Serialize(ws), CacheTtl);
    }

    private async Task PersistAsync(CustomRoleSet set, string key, CancellationToken ct)
    {
        PermissionWorkspaceNormalizer.NormalizeCustomRoles(set);
        var row = await RowAsync(key, ct);
        var json = Serialize(set);
        var isNew = row == null;
        if (row == null) _db.AppSettings.Add(new AppSetting { Key = key, Json = json });
        else { row.Json = json; row.UpdatedAt = Now; }
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateConcurrencyException)
        {
            _custom = null;
            _cache.Remove(CustomRolesCacheKey);
            throw;
        }
        catch (DbUpdateException) when (isNew)
        {
            _custom = null;
            _cache.Remove(CustomRolesCacheKey);
            throw ApiException.Conflict("The custom roles were changed by someone else. Reload it and try again.", "concurrency_conflict");
        }
        if (key == CustomRolesKey) _cache.Set(CustomRolesCacheKey, json, CacheTtl);
    }

    private static string AuditKey(WorkspaceAuditEntry entry) => Serialize(entry);

    private static Guid StableAuditId(WorkspaceAuditEntry entry)
    {
        var hash = System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes("permission-workspace-audit:" + AuditKey(entry)));
        return new Guid(hash.AsSpan(0, 16));
    }

    private List<AuditLog> AddWorkspaceAuditRows(IEnumerable<WorkspaceAuditEntry> entries, bool stableIds = false)
    {
        var rows = new List<AuditLog>();
        foreach (var entry in entries)
        {
            if (entry == null) continue;
            entry.ActorId ??= ""; entry.Target ??= ""; entry.Module ??= ""; entry.Summary ??= "";
            var action = string.IsNullOrWhiteSpace(entry.Action) ? "workspace.update" : "workspace." + entry.Action!;
            var row = new AuditLog
            {
                ActorId = Guid.TryParse(entry.ActorId, out var actorId) ? actorId : null,
                Action = Truncate(action, 100),
                Entity = WorkspaceAuditEntity,
                EntityId = string.IsNullOrWhiteSpace(entry.Target) ? null : Truncate(entry.Target, 64),
                Detail = Serialize(entry),
                At = PermissionTime.Utc(entry.At),
            };
            if (stableIds) row.Id = StableAuditId(entry);
            _db.AuditLogs.Add(row);
            rows.Add(row);
        }
        return rows;
    }

    private async Task<List<WorkspaceAuditEntry>> LoadAuditAsync(CancellationToken ct)
    {
        var rows = await _db.AuditLogs.AsNoTracking()
            .Where(a => a.Entity == WorkspaceAuditEntity)
            .OrderByDescending(a => a.At)
            .ThenByDescending(a => a.Id)
            .Take(500)
            .ToListAsync(ct);
        var result = new List<WorkspaceAuditEntry>(rows.Count);
        foreach (var row in rows)
        {
            var entry = Deserialize<WorkspaceAuditEntry>(row.Detail);
            if (entry == null)
            {
                entry = new WorkspaceAuditEntry
                {
                    At = PermissionTime.Utc(row.At),
                    ActorId = row.ActorId?.ToString() ?? "",
                    Target = row.EntityId ?? "",
                    Summary = row.Action ?? "",
                };
            }
            result.Add(entry);
        }
        return result;
    }

    private static string Truncate(string value, int maxLength) => value.Length <= maxLength ? value : value[..maxLength];

    private async Task<WorkspaceGrants> ImportLegacyAsync(CancellationToken ct)
    {
        var ws = new WorkspaceGrants();
        var now = Now;
        var rows = await _db.PermissionGrants.AsNoTracking().OrderBy(g => g.CreatedAt).ToListAsync(ct);
        if (rows.Count == 0) return ws;
        var userIds = rows.Select(r => r.UserId).Distinct().ToList();
        var roles = await _db.Users.AsNoTracking().Where(u => userIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.Role, ct);
        var userFams = new Dictionary<Guid, HashSet<Guid>>();
        foreach (var m in await _db.FamilyMembers.AsNoTracking().Where(m => userIds.Contains(m.UserId)).Select(m => new { m.UserId, m.FamilyId }).ToListAsync(ct))
        {
            if (!userFams.TryGetValue(m.UserId, out var set)) { set = new(); userFams[m.UserId] = set; }
            set.Add(m.FamilyId);
        }
        foreach (var r in rows)
        {
            if (r.ExpiresAt.HasValue && PermissionTime.Utc(r.ExpiresAt.Value) <= now) continue;
            var norm = PermissionCatalog.Normalize(r.Key);
            var def = PermissionCatalog.Find(norm);
            if (def == null) continue;
            var uid = r.UserId.ToString();
            if (!ws.Users.TryGetValue(uid, out var mods)) { mods = new(); ws.Users[uid] = mods; }
            if (!mods.TryGetValue(def.Module, out var mg)) { mg = new WorkspaceModuleGrant(); mods[def.Module] = mg; }
            mg.Actions[def.Action] = r.Allow ? "allow" : "deny";
            var meta = mg.Meta ??= new();
            meta[def.Action] = new WorkspaceGrantMeta
            {
                By = r.GrantedBy.ToString(),
                Role = roles.GetValueOrDefault(r.GrantedBy),
                At = PermissionTime.Utc(r.CreatedAt),
                Exp = r.ExpiresAt.HasValue ? PermissionTime.Utc(r.ExpiresAt.Value) : null,
            };
            if (r.FamilyId.HasValue)
            {
                // Legacy family-scoped grants targeted one family; expose it as extra reach when it is not the user's own family.
                var fams = userFams.GetValueOrDefault(r.UserId) ?? new();
                if (!fams.Contains(r.FamilyId.Value))
                {
                    mg.Scope ??= "family";
                    mg.FamilyIds ??= new();
                    if (!mg.FamilyIds.Contains(r.FamilyId.Value.ToString())) mg.FamilyIds.Add(r.FamilyId.Value.ToString());
                }
            }
        }
        return ws;
    }
}
