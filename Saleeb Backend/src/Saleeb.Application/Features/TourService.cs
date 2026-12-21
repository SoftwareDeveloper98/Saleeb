using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface ITourService
{
    Task<JsonObject> Published(Guid? familyId, CancellationToken ct);
    Task<JsonObject> Draft(Guid familyId, CancellationToken ct);
    Task<ApiResult> SaveDraft(Guid familyId, JsonObject config, CancellationToken ct);
    Task<JsonObject> Workflow(Guid familyId, CancellationToken ct);
    Task<ApiResult> Submit(Guid familyId, CancellationToken ct);
    Task<ApiResult> Review(Guid familyId, string decision, string? comment, CancellationToken ct);
    Task<ApiResult> Publish(Guid familyId, DateTime? at, List<string>? reshow, CancellationToken ct);
    Task<JsonObject> Schedule(Guid familyId, CancellationToken ct);
    Task<ApiResult> CancelSchedule(Guid familyId, CancellationToken ct);
    Task<ApiResult> Unpublish(Guid familyId, CancellationToken ct);
    Task<ApiResult> Discard(Guid familyId, CancellationToken ct);
    Task<ApiResult> Reset(Guid familyId, CancellationToken ct);
    Task<ApiResult> Copy(Guid from, Guid to, CancellationToken ct);
    Task<JsonObject> Stats(Guid familyId, CancellationToken ct);
    Task<JsonObject> Summary(Guid familyId, CancellationToken ct);
    Task<JsonArray> Groups(Guid familyId, CancellationToken ct);
    Task<JsonObject> Pending(string? route, string? seasonId, string[] exclude, CancellationToken ct);
    Task<ApiResult> Mark(string campaignId, string what, CancellationToken ct);
    Task<JsonArray> Replayable(CancellationToken ct);
    Task<JsonObject> Plan(string campaignId, string? seasonId, Guid? familyId, CancellationToken ct);
}

/// <summary>The In-App Introduction: one tour config per family with draft / review / publish / schedule, and per-user progress. Which campaign a user sees is decided here.</summary>
public sealed class TourService : ServiceBase, ITourService
{
    private const string Kind = "introduction"; private const int MaxCampaigns = 30, MaxSlides = 12;
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IClock _clock; private readonly ContentAccess _acc; private readonly ContentStore _store;
    public TourService(IAppDbContext db, IAccessService a, IClock c, ContentAccess acc, ContentStore store) { _db = db; _a = a; _clock = c; _acc = acc; _store = store; }

    private DateTime Now => DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);
    private static string S(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : "";
    private static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    private static int I(JsonNode? n, int d) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var x) ? (int)x : d) : d;
    private static DateTime? Dt(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) && DateTime.TryParse(s, null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var d) ? DateTime.SpecifyKind(d, DateTimeKind.Utc) : null;
    private static string Iso(DateTime d) => DateTime.SpecifyKind(d, DateTimeKind.Utc).ToString("O");
    private static JsonObject Clone(JsonObject o) => (JsonObject)JsonNode.Parse(o.ToJsonString())!;
    private static JsonObject Empty() => new() { ["kind"] = "internal_in_app", ["seasonalEnabled"] = true, ["forcedSeasonId"] = null, ["campaigns"] = new JsonArray() };
    private static List<JsonObject> Campaigns(JsonObject c) => (c["campaigns"] as JsonArray)?.OfType<JsonObject>().ToList() ?? new();
    private static JsonObject Norm(JsonObject c) { var o = Clone(c); o["kind"] = "internal_in_app"; o["campaigns"] ??= new JsonArray(); o["seasonalEnabled"] = B(o["seasonalEnabled"], true); return o; }

    private async Task EnsureFamily(Guid id, CancellationToken ct) { if (!await _db.Families.AnyAsync(f => f.Id == id, ct)) throw ApiException.NotFound("Family"); }
    private async Task<bool> IsAdmin(CancellationToken ct) => (await _a.ScopeAsync(ct)).IsAdmin;
    private Task Need(string action, Guid fam, CancellationToken ct) => _acc.RequireAsync(ContentAccess.Intro, action, fam, ct);
    private async Task<Guid?> OwnFamily(CancellationToken ct) { var s = await _a.ScopeAsync(ct); return s.FamilyIds.Count > 0 ? s.FamilyIds.First() : null; }

    // ---- stored documents (ContentSetting rows)
    private async Task<JsonObject?> Doc(Guid fam, string key, CancellationToken ct) { var r = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == fam && c.Key == key, ct); return r == null ? null : JsonNode.Parse(r.Json) as JsonObject; }
    private async Task SetDoc(Guid fam, string key, JsonObject? v, CancellationToken ct)
    {
        var r = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == fam && c.Key == key, ct);
        if (v == null) { if (r != null) r.IsDeleted = true; return; }
        if (r == null) { r = new ContentSetting { FamilyId = fam, Key = key, CreatedBy = _a.UserId }; _db.ContentSettings.Add(r); }
        r.Json = v.ToJsonString(); r.UpdatedBy = _a.UserId;
    }

    private sealed record Wf(string Status, int Step, Guid? SubmittedBy, JsonArray Notes);
    private async Task<Wf> LoadWf(Guid fam, CancellationToken ct)
    {
        var o = await Doc(fam, "tour.workflow", ct);
        return o == null ? new("draft", 0, null, new JsonArray()) : new(S(o["status"]) is { Length: > 0 } s ? s : "draft", I(o["step"], 0), Guid.TryParse(S(o["submittedBy"]), out var g) ? g : null, o["notes"] as JsonArray ?? new JsonArray());
    }
    private Task SaveWf(Guid fam, Wf w, CancellationToken ct) => SetDoc(fam, "tour.workflow", new JsonObject { ["status"] = w.Status, ["step"] = w.Step, ["submittedBy"] = w.SubmittedBy?.ToString(), ["notes"] = JsonNode.Parse(w.Notes.ToJsonString()) }, ct);
    private static JsonObject WfJson(Wf w) => new() { ["status"] = w.Status, ["step"] = w.Step, ["submittedBy"] = w.SubmittedBy?.ToString(), ["notes"] = JsonNode.Parse(w.Notes.ToJsonString()) };

    /// <summary>Promotes a due scheduled config to published (no background job needed).</summary>
    private async Task Settle(Guid fam, CancellationToken ct)
    {
        var sc = await Doc(fam, "tour.scheduled", ct); if (sc == null) return;
        var at = Dt(sc["at"]); if (at == null || at > Now) return;
        await SetDoc(fam, "tour.published", sc["config"] as JsonObject, ct); await SetDoc(fam, "tour.scheduled", null, ct);
        var w = await LoadWf(fam, ct); if (w.Status == "scheduled") await SaveWf(fam, w with { Status = "published" }, ct);
        await _store.LogAsync(Kind, "intro", fam, "intro_scheduled_live", null, "published");
        await _db.SaveChangesAsync(ct);
    }
    private async Task<JsonObject> PublishedOf(Guid fam, CancellationToken ct) { await Settle(fam, ct); return Norm(await Doc(fam, "tour.published", ct) ?? await Doc(fam, "tour.default", ct) ?? Empty()); }
    private async Task<JsonObject> DraftOf(Guid fam, CancellationToken ct) => Norm(await Doc(fam, "tour.draft", ct) ?? await PublishedOf(fam, ct));

    private async Task<HashSet<string>> GroupsOf(Guid userId, string role, Guid fam, CancellationToken ct)
    {
        if (role is Roles.Secretary or Roles.Admin) return (await _db.Groups.Where(g => g.FamilyId == fam).Select(g => g.Id).ToListAsync(ct)).Select(g => g.ToString()).ToHashSet();
        var now = Now;
        return (await _db.GroupAssignments.Where(a => a.UserId == userId && (a.To == null || a.To > now)).Select(a => a.GroupId).ToListAsync(ct)).Select(g => g.ToString()).ToHashSet();
    }

    // ---- validation / permissions
    private static string? Validate(JsonObject c)
    {
        var cs = Campaigns(c); if (cs.Count > MaxCampaigns) return "tour.err.tooMany";
        if (cs.Select(k => S(k["id"])).Distinct().Count() != cs.Count || cs.Any(k => S(k["id"]).Length == 0 || S(k["id"]).Length > 100)) return "tour.err.ids";
        foreach (var k in cs)
        {
            var slides = (k["slides"] as JsonArray)?.OfType<JsonObject>().ToList() ?? new();
            if (slides.Count > MaxSlides) return "tour.err.tooManySlides";
            var s = Dt(k["startsAt"]); var e = Dt(k["endsAt"]); if (s != null && e != null && e < s) return "tour.err.dates";
            if (S(k["trigger"]) == "featureOpen" && S(k["featureRoute"]).Length == 0) return "tour.err.featureRoute";
            var allSlides = slides.Concat(((k["seasonal"] as JsonObject)?.Select(x => x.Value as JsonObject).Where(x => x != null).SelectMany(x => (x!["slides"] as JsonArray)?.OfType<JsonObject>() ?? Enumerable.Empty<JsonObject>())) ?? Enumerable.Empty<JsonObject>());
            if (allSlides.Any(x => S(x["actionRoute"]).Length > 200)) return "tour.err.route";
            if (!B(k["enabled"], true)) continue;
            if (slides.Count == 0) return "tour.err.noSlides";
            if (slides.Any(x => S(x["titleAr"]).Trim().Length == 0 && S(x["titleEn"]).Trim().Length == 0)) return "tour.err.slideTitle";
        }
        return null;
    }

    private static string Sig(JsonObject k, params string[] f) => string.Join("|", f.Select(x => k[x]?.ToJsonString() ?? "null"));
    private static HashSet<string> Needed(JsonObject old, JsonObject now)
    {
        var need = new HashSet<string>(); var a = Campaigns(old).ToDictionary(k => S(k["id"])); var b = Campaigns(now);
        if (b.Any(k => !a.ContainsKey(S(k["id"])))) need.Add("create");
        if (a.Keys.Any(id => !b.Any(k => S(k["id"]) == id))) need.Add("delete");
        foreach (var c in b)
        {
            if (!a.TryGetValue(S(c["id"]), out var o)) continue;
            string Imgs(JsonObject x) => string.Join("|", ((x["slides"] as JsonArray)?.OfType<JsonObject>() ?? Enumerable.Empty<JsonObject>()).Select(s => S(s["id"]) + ":" + S(s["image"])).Concat(((x["seasonal"] as JsonObject)?.Select(e => e.Key + (e.Value?["slides"]?.ToJsonString() ?? "")) ?? Enumerable.Empty<string>())));
            if (Imgs(o) != Imgs(c)) need.Add("upload_assets");
            if (Sig(o, "startsAt", "endsAt", "frequency", "intervalDays", "priority", "trigger", "featureRoute") != Sig(c, "startsAt", "endsAt", "frequency", "intervalDays", "priority", "trigger", "featureRoute")) need.Add("schedule");
            if (Sig(o, "roles", "groupIds", "userIds") != Sig(c, "roles", "groupIds", "userIds")) need.Add("target_audience");
            if (Sig(o, "seasonal") != Sig(c, "seasonal")) need.Add("manage_seasonal_content");
        }
        if (Sig(old, "seasonalEnabled", "forcedSeasonId") != Sig(now, "seasonalEnabled", "forcedSeasonId")) need.Add("manage_seasonal_content");
        return need;
    }

    // ---- management
    public async Task<JsonObject> Published(Guid? familyId, CancellationToken ct)
    {
        var admin = await IsAdmin(ct); var fam = admin ? (familyId ?? await OwnFamily(ct)) : await OwnFamily(ct);
        if (fam == null) return Empty(); await EnsureFamily(fam.Value, ct);
        return await PublishedOf(fam.Value, ct);
    }

    public async Task<JsonObject> Draft(Guid familyId, CancellationToken ct)
    {
        await EnsureFamily(familyId, ct); await Need("view", familyId, ct);
        var pub = await PublishedOf(familyId, ct); var d = await DraftOf(familyId, ct);
        return new JsonObject { ["config"] = d, ["hasChanges"] = d.ToJsonString() != pub.ToJsonString() };
    }

    public async Task<ApiResult> SaveDraft(Guid familyId, JsonObject config, CancellationToken ct)
    {
        await EnsureFamily(familyId, ct); await Need("view", familyId, ct);
        var before = await DraftOf(familyId, ct); var now = Norm(config);
        var need = Needed(before, now);
        if (need.Count == 0 && before.ToJsonString() != now.ToJsonString()) await Need("edit", familyId, ct);
        foreach (var n in need) await Need(n, familyId, ct);
        var s = await _a.ScopeAsync(ct); var famGroups = (await _db.Groups.Where(g => g.FamilyId == familyId).Select(g => g.Id).ToListAsync(ct)).Select(g => g.ToString()).ToHashSet();
        var own = s.Role is Roles.AssistantSecretary or Roles.Servant ? await GroupsOf(s.UserId, s.Role, familyId, ct) : null;
        var oldById = Campaigns(before).ToDictionary(k => S(k["id"]));
        foreach (var c in Campaigns(now))
        {
            oldById.TryGetValue(S(c["id"]), out var o); var oldG = (o?["groupIds"] as JsonArray)?.Select(x => S(x)).ToHashSet() ?? new();
            foreach (var g in ((c["groupIds"] as JsonArray)?.Select(x => S(x)) ?? Enumerable.Empty<string>()).Where(g => !oldG.Contains(g)))
            {
                if (!famGroups.Contains(g)) throw ApiException.Validation("config", "tour.err.group");
                if (own != null && !own.Contains(g)) throw ApiException.Forbidden();
            }
        }
        if (Campaigns(now).Count > MaxCampaigns) throw ApiException.Validation("config", "tour.err.tooMany");
        if (now.ToJsonString().Length > 512 * 1024) throw ApiException.Validation("config", "tour.err.tooLarge");
        await SetDoc(familyId, "tour.draft", now, ct);
        var w = await LoadWf(familyId, ct);
        if (w.Status is not ("draft" or "scheduled")) await SaveWf(familyId, new("draft", 0, null, w.Notes), ct);
        await _store.LogAsync(Kind, "intro", familyId, "intro_edit", w.Status, "draft");
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonObject> Workflow(Guid familyId, CancellationToken ct) { await Need("view", familyId, ct); await Settle(familyId, ct); return WfJson(await LoadWf(familyId, ct)); }

    private async Task<ApiResult> Move(Guid fam, WorkflowAction act, string need, string? decision, string? comment, string log, CancellationToken ct)
    {
        await EnsureFamily(fam, ct); await Need(need, fam, ct);
        var admin = await IsAdmin(ct); var w = await LoadWf(fam, ct); var policy = await _store.PolicyAsync(fam, ct);
        if (decision != null && !admin && w.SubmittedBy == _a.UserId) throw ApiException.Validation("tour", "content.err.ownSubmission");
        var wanted = policy.RoleAt(w.Step);
        var r = ContentWorkflow.Apply(w.Status, act, policy, w.Step, admin, true, wanted == null || wanted == _a.Role);
        if (!r.Ok) throw ApiException.Validation("tour", r.ErrorKey!);
        var notes = w.Notes;
        if (decision != null) { notes = JsonNode.Parse(w.Notes.ToJsonString())!.AsArray(); var t = (comment ?? "").Trim(); notes.Add(new JsonObject { ["byId"] = _a.UserId.ToString(), ["at"] = Iso(Now), ["decision"] = decision, ["text"] = t.Length > 1000 ? t[..1000] : t }); }
        await SaveWf(fam, new(r.Status!, act == WorkflowAction.Submit ? 0 : r.Step, act == WorkflowAction.Submit ? _a.UserId : w.SubmittedBy, notes), ct);
        await _store.LogAsync(Kind, "intro", fam, log, w.Status, r.Status);
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public Task<ApiResult> Submit(Guid fam, CancellationToken ct) => Move(fam, WorkflowAction.Submit, "submit", null, null, "intro_submit", ct);
    public Task<ApiResult> Review(Guid fam, string decision, string? comment, CancellationToken ct) => decision switch
    {
        "approve" => Move(fam, WorkflowAction.Approve, "review", decision, comment, "intro_review_approve", ct),
        "reject" => Move(fam, WorkflowAction.Reject, "review", decision, comment, "intro_review_reject", ct),
        "requestChanges" => Move(fam, WorkflowAction.RequestChanges, "review", decision, comment, "intro_review_requestChanges", ct),
        _ => throw ApiException.Validation("decision", "content.err.transition"),
    };

    public async Task<ApiResult> Publish(Guid fam, DateTime? at, List<string>? reshow, CancellationToken ct)
    {
        await EnsureFamily(fam, ct); await Need("publish", fam, ct); await Settle(fam, ct);
        var now = Now; var later = at != null && at.Value.ToUniversalTime() > now; var admin = await IsAdmin(ct);
        var w = await LoadWf(fam, ct); var policy = await _store.PolicyAsync(fam, ct); var hasDraft = await Doc(fam, "tour.draft", ct) != null;
        var r = ContentWorkflow.Apply(hasDraft ? w.Status : "approved", WorkflowAction.Publish, policy, w.Step, admin, !later, true);
        if (!r.Ok) throw ApiException.Validation("tour", r.ErrorKey!);
        if (!hasDraft) return NoContent();
        var c = await DraftOf(fam, ct); var bad = Validate(c); if (bad != null) throw ApiException.Validation("tour", bad);
        if (reshow is { Count: > 0 }) foreach (var k in Campaigns(c)) if (reshow.Contains(S(k["id"]))) k["revision"] = I(k["revision"], 1) + 1; // only the picked campaigns are shown again
        await SetDoc(fam, "tour.draft", c, ct);
        if (later) await SetDoc(fam, "tour.scheduled", new JsonObject { ["at"] = Iso(at!.Value.ToUniversalTime()), ["config"] = c, ["by"] = _a.UserId.ToString() }, ct);
        else { await SetDoc(fam, "tour.published", c, ct); await SetDoc(fam, "tour.scheduled", null, ct); }
        await SaveWf(fam, w with { Status = r.Status! }, ct);
        await _store.LogAsync(Kind, "intro", fam, later ? "intro_schedule" : "intro_publish", w.Status, r.Status, reshow is { Count: > 0 } ? $"reshow {reshow.Count}" : "");
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonObject> Schedule(Guid fam, CancellationToken ct)
    {
        await Need("view", fam, ct); await Settle(fam, ct); var sc = await Doc(fam, "tour.scheduled", ct);
        return new JsonObject { ["at"] = sc?["at"]?.DeepClone() };
    }

    public async Task<ApiResult> CancelSchedule(Guid fam, CancellationToken ct)
    {
        await Need("publish", fam, ct); await SetDoc(fam, "tour.scheduled", null, ct);
        var w = await LoadWf(fam, ct); if (w.Status == "scheduled") await SaveWf(fam, w with { Status = "approved" }, ct);
        await _store.LogAsync(Kind, "intro", fam, "intro_unschedule"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> Unpublish(Guid fam, CancellationToken ct)
    {
        await EnsureFamily(fam, ct); await Need("publish", fam, ct);
        await SetDoc(fam, "tour.published", Empty(), ct); await SetDoc(fam, "tour.scheduled", null, ct); // empty = show nothing, not "fall back to the default"
        var w = await LoadWf(fam, ct); await SaveWf(fam, new("draft", 0, w.SubmittedBy, w.Notes), ct);
        await _store.LogAsync(Kind, "intro", fam, "intro_unpublish", w.Status, "draft"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> Discard(Guid fam, CancellationToken ct)
    {
        await EnsureFamily(fam, ct); await Need("edit", fam, ct);
        await SetDoc(fam, "tour.draft", await PublishedOf(fam, ct), ct); var w = await LoadWf(fam, ct); await SaveWf(fam, new("draft", 0, null, w.Notes), ct);
        await _store.LogAsync(Kind, "intro", fam, "intro_discard"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> Reset(Guid fam, CancellationToken ct)
    {
        await EnsureFamily(fam, ct); await Need("edit", fam, ct);
        await SetDoc(fam, "tour.draft", Norm(await Doc(fam, "tour.default", ct) ?? Empty()), ct); var w = await LoadWf(fam, ct); await SaveWf(fam, new("draft", 0, null, w.Notes), ct);
        await _store.LogAsync(Kind, "intro", fam, "intro_reset"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> Copy(Guid from, Guid to, CancellationToken ct)
    {
        if (!await IsAdmin(ct)) throw ApiException.Forbidden();
        if (from == to || !await _db.Families.AnyAsync(f => f.Id == from, ct) || !await _db.Families.AnyAsync(f => f.Id == to, ct)) throw ApiException.Validation("tour", "tour.err.copyTarget");
        var src = await PublishedOf(from, ct); var copy = Clone(src);
        foreach (var k in Campaigns(copy)) { k["groupIds"] = new JsonArray(); k["userIds"] = new JsonArray(); k["revision"] = 1; } // group targeting is family-specific
        await SetDoc(to, "tour.draft", copy, ct); var w = await LoadWf(to, ct); await SaveWf(to, new("draft", 0, null, w.Notes), ct);
        await _store.LogAsync(Kind, "intro", to, "intro_copy", detail: $"from {from}"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonObject> Stats(Guid fam, CancellationToken ct)
    {
        await Need("view", fam, ct);
        var rows = await _db.TourProgress.Where(p => p.FamilyId == fam).ToListAsync(ct); var o = new JsonObject();
        foreach (var g in rows.GroupBy(p => p.CampaignId)) o[g.Key] = new JsonObject { ["shown"] = g.Sum(p => p.ShownCount), ["completed"] = g.Count(p => p.CompletedAt != null), ["skipped"] = g.Count(p => p.SkippedAt != null) };
        return o;
    }

    public async Task<JsonObject> Summary(Guid fam, CancellationToken ct)
    {
        await Need("view", fam, ct); var pub = await PublishedOf(fam, ct); var active = Campaigns(pub).Where(k => B(k["enabled"], true)).ToList();
        var w = await LoadWf(fam, ct); var sc = await Doc(fam, "tour.scheduled", ct);
        return new JsonObject { ["activePages"] = active.Sum(k => (k["slides"] as JsonArray)?.Count ?? 0), ["activeCampaigns"] = active.Count, ["totalCampaigns"] = Campaigns(pub).Count, ["status"] = w.Status, ["scheduledAt"] = sc?["at"]?.DeepClone() };
    }

    public async Task<JsonArray> Groups(Guid fam, CancellationToken ct)
    {
        await Need("target_audience", fam, ct); var s = await _a.ScopeAsync(ct);
        var own = s.Role is Roles.AssistantSecretary or Roles.Servant ? await GroupsOf(s.UserId, s.Role, fam, ct) : null;
        var gs = await _db.Groups.Where(g => g.FamilyId == fam).OrderBy(g => g.Name).ToListAsync(ct);
        return new JsonArray(gs.Where(g => own == null || own.Contains(g.Id.ToString())).Select(g => (JsonNode)new JsonObject { ["id"] = g.Id.ToString(), ["name"] = g.Name }).ToArray());
    }

    // ---- end users
    private static bool RouteMatches(JsonObject c, string? route)
    {
        var t = S(c["trigger"]); if (route == null) return t is "" or "afterLogin" or "newFeature";
        var f = S(c["featureRoute"]); return t == "featureOpen" && f.Length > 0 && (route == f || route.StartsWith(f + "/"));
    }
    private static bool IsActive(JsonObject c, DateTime now) { var s = Dt(c["startsAt"]); var e = Dt(c["endsAt"]); return B(c["enabled"], true) && (s == null || now >= s) && (e == null || now <= e); }
    private static bool Targets(JsonObject c, string role, Guid userId, HashSet<string> groups)
    {
        var roles = (c["roles"] as JsonArray)?.Select(x => S(x)).ToList() ?? new(); var gs = (c["groupIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new(); var us = (c["userIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new();
        return (roles.Count == 0 && gs.Count == 0 && us.Count == 0) || roles.Contains(role) || gs.Any(groups.Contains) || us.Contains(userId.ToString());
    }
    private static JsonArray SlidesFor(JsonObject c, string? season, bool seasonalOn)
    {
        if (seasonalOn && season != null && (c["seasonal"] as JsonObject)?[season] is JsonObject s && B(s["enabled"], true) && s["slides"] is JsonArray sl && sl.Count > 0) return sl;
        return c["slides"] as JsonArray ?? new JsonArray();
    }
    private static bool FrequencyAllows(JsonObject c, TourProgressRec? p, DateTime now, bool shownThisRun)
    {
        p ??= new TourProgressRec();
        if (p.Revision < I(c["revision"], 1) && p.ShownCount > 0) return true; // admin asked to show it again
        return S(c["frequency"]) switch
        {
            "interval" => p.LastShownAt == null || now - p.LastShownAt >= TimeSpan.FromDays(Math.Clamp(I(c["intervalDays"], 7), 1, 365)),
            "everyLogin" => !shownThisRun,
            _ => p.ShownCount == 0,
        };
    }

    private JsonObject PlanJson(JsonObject c, JsonObject cfg, string? seasonId, bool forceSeasonOverride = true)
    {
        var on = B(cfg["seasonalEnabled"], true); var season = on ? (S(cfg["forcedSeasonId"]) is { Length: > 0 } f ? f : seasonId) : null;
        return new JsonObject { ["campaign"] = c.DeepClone(), ["slides"] = SlidesFor(c, season, on).DeepClone(), ["seasonId"] = season };
    }

    public async Task<JsonObject> Pending(string? route, string? seasonId, string[] exclude, CancellationToken ct)
    {
        var fam = await OwnFamily(ct); var none = new JsonObject { ["plan"] = null }; if (fam == null) return none;
        var me = _a.UserId; var cfg = await PublishedOf(fam.Value, ct); var now = Now;
        var prog = await _db.TourProgress.Where(p => p.UserId == me && p.FamilyId == fam).ToDictionaryAsync(p => p.CampaignId, ct);
        var groups = await GroupsOf(me, _a.Role, fam.Value, ct); var on = B(cfg["seasonalEnabled"], true);
        var season = on ? (S(cfg["forcedSeasonId"]) is { Length: > 0 } f ? f : seasonId) : null;
        var eligible = Campaigns(cfg).Select((c, i) => (c, i)).Where(x => IsActive(x.c, now) && Targets(x.c, _a.Role, me, groups) && RouteMatches(x.c, route) && SlidesFor(x.c, season, on).Count > 0 && FrequencyAllows(x.c, prog.GetValueOrDefault(S(x.c["id"])), now, exclude.Contains(S(x.c["id"])))).ToList();
        if (eligible.Count == 0) return none;
        var best = eligible.OrderByDescending(x => I(x.c["priority"], 0)).ThenBy(x => x.i).First().c; // stable: list order breaks ties
        return new JsonObject { ["plan"] = PlanJson(best, cfg, seasonId) };
    }

    public async Task<ApiResult> Mark(string campaignId, string what, CancellationToken ct)
    {
        var fam = await OwnFamily(ct) ?? throw ApiException.NotFound("Campaign"); var me = _a.UserId; var now = Now;
        var c = Campaigns(await PublishedOf(fam, ct)).FirstOrDefault(k => S(k["id"]) == campaignId) ?? throw ApiException.NotFound("Campaign");
        var p = await _db.TourProgress.FirstOrDefaultAsync(x => x.UserId == me && x.FamilyId == fam && x.CampaignId == campaignId, ct);
        if (p == null) { p = new TourProgressRec { UserId = me, FamilyId = fam, CampaignId = campaignId, CreatedBy = me }; _db.TourProgress.Add(p); }
        switch (what)
        {
            case "shown": p.ShownCount++; p.LastShownAt = now; p.Revision = I(c["revision"], 1); break;
            case "completed": if (p.ShownCount == 0) p.ShownCount = 1; p.LastShownAt ??= now; p.CompletedAt = now; break;
            case "skipped": if (p.ShownCount == 0) p.ShownCount = 1; p.LastShownAt ??= now; p.SkippedAt = now; break;
            default: throw ApiException.Validation("what", "tour.err.mark");
        }
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonArray> Replayable(CancellationToken ct)
    {
        var fam = await OwnFamily(ct); var res = new JsonArray(); if (fam == null) return res;
        var me = _a.UserId; var cfg = await PublishedOf(fam.Value, ct); var now = Now; var groups = await GroupsOf(me, _a.Role, fam.Value, ct);
        var seen = await _db.TourProgress.Where(p => p.UserId == me && p.FamilyId == fam && p.ShownCount > 0).Select(p => p.CampaignId).ToListAsync(ct);
        foreach (var c in Campaigns(cfg)) if (B(c["canReplay"], true) && IsActive(c, now) && Targets(c, _a.Role, me, groups) && seen.Contains(S(c["id"])) && (c["slides"] as JsonArray)?.Count > 0) res.Add(c.DeepClone());
        return res;
    }

    public async Task<JsonObject> Plan(string campaignId, string? seasonId, Guid? familyId, CancellationToken ct)
    {
        var admin = await IsAdmin(ct); var fam = admin ? (familyId ?? await OwnFamily(ct)) : await OwnFamily(ct);
        if (fam == null) return new JsonObject { ["plan"] = null };
        // Staff who may view the module see the draft; everyone else replays the published one.
        var cfg = await _acc.CanAsync(ContentAccess.Intro, "view", fam.Value, ct) ? await DraftOf(fam.Value, ct) : await PublishedOf(fam.Value, ct);
        var c = Campaigns(cfg).FirstOrDefault(k => S(k["id"]) == campaignId);
        return new JsonObject { ["plan"] = c == null ? null : PlanJson(c, cfg, seasonId) };
    }
}
