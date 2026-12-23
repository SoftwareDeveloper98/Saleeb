using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using static Saleeb.Application.Features.HotEngine;

namespace Saleeb.Application.Features;

public interface IHotCampaignService
{
    Task<JsonObject> Floating(CancellationToken ct);
    Task<JsonObject> ViewFor(Guid id, CancellationToken ct);
    Task<ApiResult> Track(Guid id, string ev, CancellationToken ct);
    Task<JsonArray> List(Guid? familyId, CancellationToken ct);
    Task<JsonArray> BaseWheels(Guid familyId, CancellationToken ct);
    Task<JsonObject> Save(Guid id, JsonObject body, CancellationToken ct);
    Task<ApiResult> SetLifecycle(Guid id, string lifecycle, CancellationToken ct);
    Task<ApiResult> SetEnabled(Guid id, bool enabled, CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
    Task<JsonObject> Analytics(Guid id, CancellationToken ct);
    /// <summary>What the wheel needs to judge a spin on campaign <paramref name="id"/> for the caller (student) - or a failure.</summary>
    Task<HotAccess> AccessAsync(Guid id, IReadOnlyList<WheelSpinRec> mine, CancellationToken ct);
}

/// <summary>Result of <see cref="IHotCampaignService.AccessAsync"/>: the campaign, its effective wheel and why the caller may not spin now (if so).</summary>
public sealed record HotAccess(ContentItem Item, JsonObject Campaign, JsonObject Wheel, DateTime? WindowEnd, string? DenyKey, bool OwnPrizes, Guid? BaseWheelId, int? ExtraSpinCost);

public sealed class HotCampaignService : ServiceBase, IHotCampaignService
{
    internal const string Kind = "hotCampaign";
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IClock _clock;
    public HotCampaignService(IAppDbContext db, IAccessService a, IClock c) { _db = db; _a = a; _clock = c; }

    private DateTime Now => DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);
    private Task<bool> Can(string action, Guid fam, CancellationToken ct) => _a.CanPermitAsync("lucky_wheel." + action, fam, ct);
    private async Task Need(string action, Guid fam, CancellationToken ct) { if (!await Can(action, fam, ct)) throw ApiException.Forbidden($"Missing permission 'lucky_wheel.{action}'."); }

    internal static JsonObject Json(ContentItem i) { var o = JsonNode.Parse(i.Json) as JsonObject ?? new JsonObject(); o["id"] = i.Id.ToString(); o["familyId"] = i.FamilyId.ToString(); return o; }

    private async Task<ContentItem> Find(Guid id, CancellationToken ct) => await _db.ContentItems.FirstOrDefaultAsync(x => x.Id == id && x.Kind == Kind, ct) ?? throw ApiException.NotFound("Hot campaign");

    private async Task<bool> HotOn(Guid fam, CancellationToken ct)
    {
        var r = await _db.FamilyWheelCfgs.FirstOrDefaultAsync(c => c.FamilyId == fam, ct); if (r == null) return true;
        var o = JsonNode.Parse(r.Json) as JsonObject; return B(o?["enabled"], true) && B((o?["hot"] as JsonObject)?["enabled"], true);
    }

    private async Task<Guid?> GradeOf(Guid userId, CancellationToken ct) => await (from ga in _db.GroupAssignments where ga.UserId == userId && ga.To == null join g in _db.Groups on ga.GroupId equals g.Id select (Guid?)g.StageId).FirstOrDefaultAsync(ct);
    private async Task<bool> InAudience(JsonObject c, Guid fam, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (!s.IsStudent || !s.FamilyIds.Contains(fam)) return false; // a campaign belongs to ONE family
        return Includes(c, _a.UserId.ToString(), (await GradeOf(_a.UserId, ct))?.ToString());
    }

    // ---------------------------------------------------------------- students
    private async Task<List<View>> StudentViews(CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var res = new List<View>(); if (!s.IsStudent) return res;
        var now = Now; var grade = (await GradeOf(_a.UserId, ct))?.ToString(); var on = new Dictionary<Guid, bool>();
        foreach (var i in await _db.ContentItems.Where(x => x.Kind == Kind && s.FamilyIds.Contains(x.FamilyId)).ToListAsync(ct))
        {
            var c = Json(i); if (!Includes(c, _a.UserId.ToString(), grade)) continue;
            if (!on.TryGetValue(i.FamilyId, out var h)) on[i.FamilyId] = h = await HotOn(i.FamilyId, ct);
            if (!h) continue; // hidden when the family switched its wheel or hot mode off
            res.Add(MakeView(c, now));
        }
        return res;
    }

    public async Task<JsonObject> Floating(CancellationToken ct)
    {
        var now = Now; var views = await StudentViews(ct); DateTime? next = null; View? lingering = null;
        void Consider(DateTime? t) { if (t != null && t > now && (next == null || t < next)) next = t; }
        foreach (var v in views)
        {
            Consider(NextBoundary(v.Campaign, now)); var until = LingerUntil(v.Campaign, now);
            if (until != null) { Consider(until); if (lingering == null || until > LingerUntil(lingering.Campaign, now)) lingering = v; }
        }
        var active = Best(views);
        return new JsonObject { ["active"] = active?.ToJson(), ["teaser"] = active == null ? Teaser(views)?.ToJson() : null, ["lingering"] = active == null ? lingering?.ToJson() : null, ["nextChange"] = next == null ? null : Iso(next.Value) };
    }

    public async Task<JsonObject> ViewFor(Guid id, CancellationToken ct)
    {
        var i = await Find(id, ct); var c = Json(i); var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) { await Need("view", i.FamilyId, ct); return MakeView(c, Now).ToJson(); }
        var v = MakeView(c, Now);
        // drafts / archived / other people's campaigns are invisible to students
        if (!await InAudience(c, i.FamilyId, ct) || v.Phase is "draft" or "archived") throw ApiException.NotFound("Hot campaign");
        return v.ToJson();
    }

    public async Task<ApiResult> Track(Guid id, string ev, CancellationToken ct)
    {
        if (ev is not ("impression" or "click" or "visit")) throw ApiException.Validation("event", "hot.err.event");
        var s = await _a.ScopeAsync(ct); if (!s.IsStudent) return NoContent(); // manager previews do not count
        var i = await Find(id, ct); if (!await InAudience(Json(i), i.FamilyId, ct)) throw ApiException.NotFound("Hot campaign");
        var since = Now.AddSeconds(-10);
        if (await _db.HotEvents.AnyAsync(e => e.CampaignId == id && e.UserId == _a.UserId && e.Event == ev && e.At > since, ct)) return NoContent(); // ignore bursts
        _db.HotEvents.Add(new HotEventRec { CampaignId = id, UserId = _a.UserId, Event = ev, At = Now, CreatedBy = _a.UserId });
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    // ---------------------------------------------------------------- wheel gateway
    public async Task<HotAccess> AccessAsync(Guid id, IReadOnlyList<WheelSpinRec> mine, CancellationToken ct)
    {
        var i = await Find(id, ct); var c = Json(i); var now = Now; var s = await _a.ScopeAsync(ct);
        var baseId = Guid.TryParse(S(Pr(c)["baseWheelId"]), out var bg) ? bg : (Guid?)null;
        var baseDoc = baseId == null ? null : await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == baseId, ct);
        var baseJson = baseDoc == null ? null : (JsonNode.Parse(baseDoc.Json) as JsonObject);
        if (baseJson != null) { baseJson["id"] = baseDoc!.Id.ToString(); baseJson["familyId"] = baseDoc.FamilyId.ToString(); }
        var own = S(Pr(c)["source"]) == "campaign";
        var wheel = EffectiveWheel(c, baseJson);
        var manager = !s.IsStudent && await Can("view", i.FamilyId, ct);
        if (!s.IsStudent && !manager) throw ApiException.Forbidden();
        var v = MakeView(c, now); var window = v.Window ?? LastEnded(c, now);
        string? deny = null;
        if (manager) deny = "wheel.err.studentsOnly";
        else if (v.Phase is "draft" or "archived" || !await InAudience(c, i.FamilyId, ct)) throw ApiException.NotFound("Hot campaign");
        else if (v.Phase == "scheduled") deny = "hot.err.notStarted";
        else if (v.Phase == "ended") deny = "hot.err.expired";
        else if (v.Phase != "active") deny = "hot.err.notActive";
        else if (baseJson == null && !own) deny = "wheel.err.misconfigured";
        if (deny == null)
        {
            var el = c["eligibility"] as JsonObject ?? new JsonObject(); var cd = I(el["cooldownMinutes"]) ?? 0;
            if (cd > 0 && mine.Count > 0 && now < mine.Max(x => x.At).AddMinutes(cd)) deny = "hot.err.cooldown";
            if (deny == null && v.Window is { } vw)
            {
                var allowed = (I(el["spinsPerRun"]) ?? 1) + (I(el["extraSpins"]) ?? 0); // spins per run of the campaign
                if (mine.Count(x => x.At >= vw.Start) >= allowed) deny = "hot.err.maxSpins";
            }
            var maxWins = I(el["maxWinsPerUser"]);
            if (deny == null && maxWins != null && mine.Count(x => x.Category != "none") >= maxWins) deny = "hot.err.maxWins";
        }
        return new HotAccess(i, c, wheel, window?.End, deny, own, own ? null : baseId, I(c["extraSpinCost"]));
    }
    private static JsonObject Pr(JsonObject c) => c["prizes"] as JsonObject ?? new JsonObject();

    // ---------------------------------------------------------------- management
    public async Task<JsonArray> List(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (s.IsStudent) throw ApiException.Forbidden();
        if (familyId != null) await Need("view", familyId.Value, ct);
        var fams = familyId != null ? new List<Guid> { familyId.Value } : s.IsAdmin ? await _db.Families.Select(f => f.Id).ToListAsync(ct) : s.FamilyIds.ToList();
        var now = Now; var res = new JsonArray();
        foreach (var f in fams)
        {
            if (!await Can("view", f, ct)) continue;
            foreach (var i in (await _db.ContentItems.Where(x => x.Kind == Kind && x.FamilyId == f).ToListAsync(ct)).OrderBy(x => x.Id)) res.Add(MakeView(Json(i), now).ToJson());
        }
        return res;
    }

    public async Task<JsonArray> BaseWheels(Guid familyId, CancellationToken ct)
    {
        await Need("view", familyId, ct);
        var l = await _db.LuckyWheels.Where(w => w.FamilyId == familyId && !w.Archived).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        return new JsonArray(l.Select(w => { var o = JsonNode.Parse(w.Json) as JsonObject ?? new JsonObject(); o["id"] = w.Id.ToString(); o["familyId"] = w.FamilyId.ToString(); o["published"] = w.Published; o["archived"] = w.Archived; return (JsonNode)o; }).ToArray());
    }

    private static string Sig(JsonObject c, string k) => c[k]?.ToJsonString() ?? "null";
    /// <summary>The granular actions a save needs, found by comparing with what is stored. Creating never implies publishing.</summary>
    private static HashSet<string> Needed(JsonObject? old, JsonObject c)
    {
        if (old == null) { var n = new HashSet<string> { "create_campaign" }; if (S(c["lifecycle"]) == "published") n.Add("publish_campaign"); return n; }
        var need = new HashSet<string>();
        if (Sig(old, "schedule") != Sig(c, "schedule")) need.Add("schedule_campaign");
        foreach (var k in new[] { "audience", "eligibility", "notifications", "extraSpinCost" }) if (Sig(old, k) != Sig(c, k)) need.Add("edit_campaign");
        if (Sig(old, "prizes") != Sig(c, "prizes")) need.Add("edit_prize");
        if (Sig(old, "appearance") != Sig(c, "appearance")) need.Add("manage_appearance");
        var special = new HashSet<string> { "schedule", "audience", "eligibility", "prizes", "appearance", "notifications", "lifecycle", "extraSpinCost", "id", "familyId" };
        string Rest(JsonObject o) => string.Join("|", o.Where(kv => !special.Contains(kv.Key)).OrderBy(kv => kv.Key).Select(kv => kv.Key + "=" + kv.Value?.ToJsonString()));
        if (Rest(old) != Rest(c)) need.Add("edit_campaign");
        if (S(old["lifecycle"]) != S(c["lifecycle"])) need.Add(LifecycleAction(S(old["lifecycle"]), S(c["lifecycle"])));
        return need;
    }
    private static string LifecycleAction(string from, string to) => to switch { "paused" or "published" => "publish_campaign", "archived" => "edit_campaign", _ => from == "archived" ? "publish_campaign" : "edit_campaign" };

    private async Task<(bool? baseValid, Guid? baseFamily, JsonObject? baseJson)> BaseOf(JsonObject c, CancellationToken ct)
    {
        if (!Guid.TryParse(S(Pr(c)["baseWheelId"]), out var id)) return (null, null, null);
        var d = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct); if (d == null) return (null, null, null);
        var j = JsonNode.Parse(d.Json) as JsonObject ?? new JsonObject(); j["id"] = d.Id.ToString(); j["familyId"] = d.FamilyId.ToString();
        return (WheelService.Validate(j).errors.Count == 0, d.FamilyId, j);
    }

    private async Task<List<string>> ValidateAll(JsonObject c, CancellationToken ct)
    {
        var (bv, bf, bj) = await BaseOf(c, ct);
        var own = S(Pr(c)["source"]) == "campaign";
        var ownValid = own && ((Pr(c)["prizes"] as JsonArray)?.Count ?? 0) > 0 && WheelService.Validate(EffectiveWheel(c, bj)).errors.Count == 0;
        return Validate(c, bf, bv, ownValid);
    }

    private async Task<string?> ConflictAsync(JsonObject c, CancellationToken ct)
    {
        if (!Guid.TryParse(S(c["familyId"]), out var fam)) return null; var now = Now;
        foreach (var o in await _db.ContentItems.Where(x => x.Kind == Kind && x.FamilyId == fam).ToListAsync(ct)) { var oj = Json(o); if (S(oj["lifecycle"]) == "published" && B(oj["enabled"], true) && Conflicts(c, oj, now)) return "hot.v.conflict"; }
        return null;
    }

    public async Task<JsonObject> Save(Guid id, JsonObject body, CancellationToken ct)
    {
        if (!Guid.TryParse(S(body["familyId"]), out var fam) || !await _db.Families.AnyAsync(f => f.Id == fam, ct)) throw ApiException.Validation("familyId", "lw.v.family");
        var item = await _db.ContentItems.FirstOrDefaultAsync(x => x.Id == id && x.Kind == Kind, ct);
        if (item != null && item.FamilyId != fam) throw ApiException.Validation("familyId", "lw.v.familyLocked");
        var c = (JsonObject)JsonNode.Parse(body.ToJsonString())!; c["id"] = id.ToString(); c["familyId"] = fam.ToString();
        if (c["audience"] is JsonObject au) au["familyIds"] = new JsonArray(); // the audience lives inside the family
        var old = item == null ? null : Json(item);
        foreach (var n in Needed(old, c)) await Need(n, fam, ct);
        if (item == null && S(c["lifecycle"]) is not ("draft" or "published")) c["lifecycle"] = "draft";
        var errors = await ValidateAll(c, ct); if (errors.Count > 0) throw ApiException.Validation("campaign", errors[0]);
        var stages = (c["audience"]?["gradeIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new();
        if (stages.Any(g => !Guid.TryParse(g, out var sg) || !_db.Stages.Any(st => st.Id == sg))) throw ApiException.Validation("audience", "hot.v.audience");
        if (S(c["lifecycle"]) == "published") { var cf = await ConflictAsync(c, ct); if (cf != null) throw ApiException.Validation("campaign", cf); }
        var doc = (JsonObject)JsonNode.Parse(c.ToJsonString())!; doc.Remove("id"); doc.Remove("familyId"); doc.Remove("demo");
        if (doc.ToJsonString().Length > 256 * 1024) throw ApiException.Validation("campaign", "hot.err.tooLarge");
        if (item == null) { item = new ContentItem { Id = id, Kind = Kind, FamilyId = fam, CreatedBy = _a.UserId }; _db.ContentItems.Add(item); }
        item.Json = doc.ToJsonString(); item.UpdatedBy = _a.UserId; item.Version++;
        await _db.SaveChangesAsync(ct); return Json(item);
    }

    public async Task<ApiResult> SetLifecycle(Guid id, string lifecycle, CancellationToken ct)
    {
        if (lifecycle is not ("draft" or "published" or "paused" or "archived")) throw ApiException.Validation("lifecycle", "hot.err.lifecycle");
        var i = await Find(id, ct); var c = Json(i); await Need(LifecycleAction(S(c["lifecycle"]), lifecycle), i.FamilyId, ct);
        if (lifecycle == "published")
        {
            var errors = await ValidateAll(c, ct); if (errors.Count > 0) throw ApiException.Validation("campaign", errors[0]);
            var cf = await ConflictAsync(c, ct); if (cf != null) throw ApiException.Validation("campaign", cf);
        }
        Patch(i, o => o["lifecycle"] = lifecycle); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> SetEnabled(Guid id, bool enabled, CancellationToken ct)
    {
        var i = await Find(id, ct); await Need("publish_campaign", i.FamilyId, ct);
        Patch(i, o => o["enabled"] = enabled); await _db.SaveChangesAsync(ct); return NoContent();
    }

    private void Patch(ContentItem i, Action<JsonObject> f) { var o = JsonNode.Parse(i.Json) as JsonObject ?? new JsonObject(); f(o); i.Json = o.ToJsonString(); i.UpdatedBy = _a.UserId; i.Version++; }

    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var i = await Find(id, ct); await Need("delete_campaign", i.FamilyId, ct);
        if (await _db.WheelSpins.AnyAsync(s => s.CampaignId == id, ct)) throw ApiException.Validation("campaign", "hot.err.hasSpins");
        i.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonObject> Analytics(Guid id, CancellationToken ct)
    {
        var i = await Find(id, ct); await Need("view_analytics", i.FamilyId, ct);
        var ev = await _db.HotEvents.Where(e => e.CampaignId == id).Select(e => new { e.Event, e.UserId }).ToListAsync(ct);
        var spins = await _db.WheelSpins.Where(s => s.CampaignId == id).Select(s => new { s.UserId, s.Category, s.PrizeNameAr, s.PrizeNameEn }).ToListAsync(ct);
        var byPrize = new JsonObject(); foreach (var g in spins.GroupBy(s => s.PrizeNameEn.Length > 0 ? s.PrizeNameEn : s.PrizeNameAr)) byPrize[g.Key] = g.Count();
        return new JsonObject { ["impressions"] = ev.Count(e => e.Event == "impression"), ["clicks"] = ev.Count(e => e.Event == "click"), ["visits"] = ev.Count(e => e.Event == "visit"), ["uniqueViewers"] = ev.Where(e => e.Event == "impression").Select(e => e.UserId).Distinct().Count(),
            ["spins"] = spins.Count, ["wins"] = spins.Count(s => s.Category != "none"), ["uniqueSpinners"] = spins.Select(s => s.UserId).Distinct().Count(), ["byPrize"] = byPrize };
    }
}

/// <summary>Sends the notifications that are due (and were not sent before). Runs as a background job; no user context.</summary>
public sealed class HotNotificationDispatcher
{
    private static readonly TimeSpan Grace = TimeSpan.FromMinutes(10); // a due notification older than this is skipped (the server was down)
    private readonly IAppDbContext _db; private readonly IClock _clock; private readonly INotifier _notify;
    public HotNotificationDispatcher(IAppDbContext db, IClock c, INotifier n) { _db = db; _clock = c; _notify = n; }

    public async Task<int> DispatchDueAsync(CancellationToken ct)
    {
        var now = DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc); var created = 0;
        foreach (var item in await _db.ContentItems.Where(x => x.Kind == HotCampaignService.Kind).ToListAsync(ct))
        {
            var c = HotCampaignService.Json(item);
            if (S(c["lifecycle"]) != "published" || !B(c["enabled"], true) || RecPaused(c)) continue;
            var active = (c["notifications"] as JsonArray)?.OfType<JsonObject>().Where(n => B(n["enabled"], true)).ToList() ?? new(); if (active.Count == 0) continue;
            var lookback = RunLength(c) + TimeSpan.FromDays(1); List<Guid>? audience = null;
            foreach (var w in Windows(c, now - lookback, now.AddDays(1)))
                foreach (var n in active)
                {
                    var due = S(n["event"]) switch { "beforeStart" => w.Start.AddMinutes(-(I(n["offsetMinutes"]) ?? 0)), "beforeEnd" => w.End.AddMinutes(-(I(n["offsetMinutes"]) ?? 0)), "end" => w.End, _ => w.Start };
                    if (due > now || now - due > Grace) continue;
                    var key = $"{Iso(w.Start)}|{S(n["id"])}";
                    if (await _db.HotSent.AnyAsync(x => x.CampaignId == item.Id && x.Key == key, ct)) continue;
                    _db.HotSent.Add(new HotSentRec { CampaignId = item.Id, Key = key }); await _db.SaveChangesAsync(ct);
                    audience ??= await Audience(item, c, ct);
                    var title = S(n["titleAr"]).Length > 0 ? S(n["titleAr"]) : S(n["titleEn"]); var body = S(n["bodyAr"]).Length > 0 ? S(n["bodyAr"]) : S(n["bodyEn"]);
                    var titleEn = S(n["titleEn"]).Length > 0 ? S(n["titleEn"]) : title; var bodyEn = S(n["bodyEn"]).Length > 0 ? S(n["bodyEn"]) : body;
                    await _notify.SendManyAsync(audience.Select(u => new NotificationMessage(u, title, body, "announcement", $"/shared/spin?hot={item.Id}", titleEn, bodyEn)), ct);
                    created += audience.Count;
                }
        }
        return created;
    }

    /// <summary>Only active students of the campaign's own family who match its audience.</summary>
    private async Task<List<Guid>> Audience(ContentItem item, JsonObject c, CancellationToken ct)
    {
        var students = await (from m in _db.FamilyMembers where m.FamilyId == item.FamilyId join u in _db.Users on m.UserId equals u.Id where u.Role == Roles.Student && u.Status == "active" select u.Id).ToListAsync(ct);
        var grades = await (from ga in _db.GroupAssignments where ga.To == null && students.Contains(ga.UserId) join g in _db.Groups on ga.GroupId equals g.Id select new { ga.UserId, g.StageId }).ToListAsync(ct);
        return students.Where(u => Includes(c, u.ToString(), grades.FirstOrDefault(g => g.UserId == u)?.StageId.ToString())).ToList();
    }
}
