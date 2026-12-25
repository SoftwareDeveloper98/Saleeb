using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Saleeb.Application.Modules.Content;

namespace Saleeb.Application.Features;

/// <summary>Where a piece of managed content is in its life ("expired" is derived from the schedule, never stored).</summary>
public static class ContentStatuses
{
    public const string Draft = "draft", Submitted = "submitted", UnderReview = "underReview", Approved = "approved", Rejected = "rejected", Scheduled = "scheduled", Published = "published", Archived = "archived";
    public static bool IsLive(string s) => s is Scheduled or Published;
}

public enum WorkflowAction { Submit, Approve, Reject, RequestChanges, Publish, Unpublish, Archive, Restore }

public sealed record ApprovalPolicy(bool Required, string[] Chain)
{
    public int Steps => Chain.Length == 0 ? 1 : Chain.Length;
    public string? RoleAt(int step) => Chain.Length == 0 || step >= Chain.Length ? null : Chain[step];
}

public sealed record WorkflowResult(string? Status, int Step, string? ErrorKey) { public bool Ok => ErrorKey == null; }

/// <summary>The one state machine for every kind of managed content (port of the app's ContentWorkflow). Permissions are checked by the callers.</summary>
public static class ContentWorkflow
{
    public static WorkflowResult Apply(string from, WorkflowAction action, ApprovalPolicy policy, int step, bool isAdmin, bool startsNow, bool reviewerMatchesStep)
    {
        var bad = new WorkflowResult(null, 0, "content.err.transition");
        WorkflowResult Ok(string s, int st = 0) => new(s, st, null);
        bool pending = from is ContentStatuses.Submitted or ContentStatuses.UnderReview;
        switch (action)
        {
            case WorkflowAction.Submit: return from is ContentStatuses.Draft or ContentStatuses.Rejected ? Ok(ContentStatuses.Submitted) : bad;
            case WorkflowAction.Approve:
                if (!pending) return bad;
                if (!isAdmin && !reviewerMatchesStep) return new(null, 0, "content.err.notYourStep");
                var next = step + 1;
                return isAdmin || next >= policy.Steps ? Ok(ContentStatuses.Approved) : Ok(ContentStatuses.UnderReview, next);
            case WorkflowAction.Reject:
                if (!pending) return bad;
                return !isAdmin && !reviewerMatchesStep ? new(null, 0, "content.err.notYourStep") : Ok(ContentStatuses.Rejected);
            case WorkflowAction.RequestChanges:
                if (!pending) return bad;
                return !isAdmin && !reviewerMatchesStep ? new(null, 0, "content.err.notYourStep") : Ok(ContentStatuses.Draft);
            case WorkflowAction.Publish:
                var needsApproval = policy.Required && !isAdmin;
                var allowed = from == ContentStatuses.Approved || (from == ContentStatuses.Draft && !needsApproval) || (isAdmin && (pending || from == ContentStatuses.Rejected));
                if (!allowed) return new(null, 0, needsApproval && from == ContentStatuses.Draft ? "content.err.needsApproval" : "content.err.transition");
                return Ok(startsNow ? ContentStatuses.Published : ContentStatuses.Scheduled);
            case WorkflowAction.Unpublish: return ContentStatuses.IsLive(from) ? Ok(ContentStatuses.Approved) : bad;
            case WorkflowAction.Archive: return from == ContentStatuses.Archived ? bad : Ok(ContentStatuses.Archived);
            case WorkflowAction.Restore: return from == ContentStatuses.Archived ? Ok(ContentStatuses.Draft) : bad;
        }
        return bad;
    }

    /// <summary>What an edit does to the status: an approval-required family sends reviewed/live content back to draft when a non-admin edits it.</summary>
    public static string AfterEdit(string s, ApprovalPolicy policy, bool isAdmin)
    {
        if (isAdmin) return s;
        if (s == ContentStatuses.Rejected) return ContentStatuses.Draft;
        if (!policy.Required) return s;
        return s is ContentStatuses.Submitted or ContentStatuses.UnderReview or ContentStatuses.Approved or ContentStatuses.Scheduled or ContentStatuses.Published ? ContentStatuses.Draft : s;
    }
}

/// <summary>Role defaults for family content, overridable by the admin's explicit per-user grants/denies (key = <c>module.action</c>).
/// Add, edit, review and publish are separate actions; holding one never implies another.</summary>
public sealed class ContentAccess
{
    public const string Home = "home_page", Intro = "onboarding_internal";
    private static readonly Dictionary<string, HashSet<string>> Defaults = new()
    {
        ["secretary:" + Home] = new() { "view", "add", "edit", "delete", "manage_layout", "reorder", "toggle", "manage_banners", "publish_banners", "manage_campaigns", "manage_offers", "schedule", "preview", "manage_verse", "schedule_verse", "publish_verse", "submit", "review", "publish", "view_analytics", "view_audit" },
        ["assistant_secretary:" + Home] = new() { "view", "add", "edit", "toggle", "preview", "manage_verse", "submit", "review" },
        ["servant:" + Home] = new() { "view", "add", "preview", "manage_verse", "submit" },
        ["secretary:" + Intro] = new() { "view", "create", "edit", "delete", "upload_assets", "schedule", "target_audience", "manage_appearance", "manage_seasonal_content", "submit", "review", "publish", "view_analytics", "view_audit" },
        ["assistant_secretary:" + Intro] = new() { "view", "create", "edit", "upload_assets", "submit" },
        ["servant:" + Intro] = new() { "view" },
    };

    private readonly IContentDbContext _db; private readonly IAccessService _a;
    private List<PermissionGrant>? _grants;
    public ContentAccess(IContentDbContext db, IAccessService a) { _db = db; _a = a; }

    public async Task<bool> CanAsync(string module, string action, Guid familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (s.IsAdmin) return true;
        if (s.IsStudent || !s.FamilyIds.Contains(familyId)) return false;
        var uid = _a.UserId; var now = DateTime.UtcNow;
        var grants = _grants ??= await _db.PermissionGrants.Where(g => g.UserId == uid && (g.ExpiresAt == null || g.ExpiresAt > now)).ToListAsync(ct);
        bool Deny(string key) => grants.Any(g => g.Key == key && !g.Allow && (g.FamilyId == null || g.FamilyId == familyId));
        if (Deny(module + ".view") || Deny(module + "." + action) || Deny(module + ".*")) return false;
        if (grants.Any(g => g.Allow && (g.Key == module + "." + action || g.Key == module + ".*") && (g.FamilyId == null || g.FamilyId == familyId))) return true;
        return Defaults.TryGetValue(s.Role + ":" + module, out var set) && set.Contains(action);
    }

    public async Task RequireAsync(string module, string action, Guid familyId, CancellationToken ct)
    {
        if (!await CanAsync(module, action, familyId, ct)) throw ApiException.Forbidden($"Missing permission '{module}.{action}'.");
    }
}

/// <summary>Africa/Cairo day boundaries (tz database), used for scheduling slots.</summary>
public static class CairoClock
{
    private static readonly TimeZoneInfo Tz = Find();
    private static TimeZoneInfo Find() { try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); } catch { return TimeZoneInfo.CreateCustomTimeZone("cairo", TimeSpan.FromHours(2), "Cairo", "Cairo"); } }
    public static DateTime StartOfDayUtc(DateTime utc) { var w = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(utc, DateTimeKind.Utc), Tz).Date; return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Tz); }
    public static DateTime StartOfNextDayUtc(DateTime utc) { var w = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(utc, DateTimeKind.Utc), Tz).Date.AddDays(1); return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Tz); }
}

/// <summary>Shared reads/writes for the content features: approval policy, audit trail, review notes.</summary>
public sealed class ContentStore
{
    private static readonly TimeSpan CacheTtl = TimeSpan.FromMinutes(2);
    private readonly IContentDbContext _db; private readonly IAccessService _a; private readonly IMemoryCache _cache;
    public ContentStore(IContentDbContext db, IAccessService a, IMemoryCache cache) { _db = db; _a = a; _cache = cache; }

    private static string CacheKey(Guid familyId, string key) => $"content:{familyId:N}:{key}";

    /// <summary>Drops a cached content setting after a write outside <see cref="SetSettingAsync"/>.</summary>
    public void Invalidate(Guid familyId, string key) => _cache.Remove(CacheKey(familyId, key));

    private async Task<string?> RawAsync(Guid familyId, string key, CancellationToken ct)
    {
        var cacheKey = CacheKey(familyId, key);
        if (_cache.TryGetValue<string>(cacheKey, out var cached)) return cached;
        var row = await _db.ContentSettings.AsNoTracking().FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == key, ct);
        var raw = row?.Json ?? "";
        _cache.Set(cacheKey, raw, CacheTtl);
        return raw;
    }

    public async Task<ApprovalPolicy> PolicyAsync(Guid familyId, CancellationToken ct)
    {
        var raw = await RawAsync(familyId, "policy", ct);
        if (string.IsNullOrWhiteSpace(raw)) return new(false, Array.Empty<string>());
        var o = JsonNode.Parse(raw) as JsonObject;
        return new(o?["required"]?.GetValue<bool>() ?? false, (o?["chain"] as JsonArray)?.Select(x => x?.GetValue<string>() ?? "").Where(x => x != "").ToArray() ?? Array.Empty<string>());
    }

    public async Task<JsonObject> SettingAsync(Guid familyId, string key, CancellationToken ct)
    {
        var raw = await RawAsync(familyId, key, ct);
        return string.IsNullOrWhiteSpace(raw) ? new JsonObject() : (JsonNode.Parse(raw) as JsonObject ?? new JsonObject());
    }

    public async Task SetSettingAsync(Guid familyId, string key, JsonObject value, CancellationToken ct)
    {
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == key, ct);
        if (row == null) { row = new ContentSetting { FamilyId = familyId, Key = key, CreatedBy = _a.UserId }; _db.ContentSettings.Add(row); }
        var json = value.ToJsonString();
        row.Json = json; row.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct);
        _cache.Set(CacheKey(familyId, key), json, CacheTtl);
    }

    public Task LogAsync(string kind, string contentId, Guid familyId, string action, string? from = null, string? to = null, string detail = "")
    {
        _db.ContentAudits.Add(new ContentAuditRec { Kind = kind, ContentId = contentId, FamilyId = familyId, ActorId = _a.UserId, Action = action, From = from, To = to, Detail = detail.Length > 500 ? detail[..500] : detail, CreatedBy = _a.UserId });
        return Task.CompletedTask; // persisted with the caller's SaveChanges (same transaction as the change)
    }
}
