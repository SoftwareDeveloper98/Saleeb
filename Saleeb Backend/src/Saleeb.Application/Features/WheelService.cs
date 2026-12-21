using System.Collections.Concurrent;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IWheelService
{
    Task<JsonObject> Settings(CancellationToken ct);
    Task<JsonObject> SaveSettings(JsonObject body, CancellationToken ct);
    Task<JsonArray> AllWheels(CancellationToken ct);
    Task<JsonArray> FamilyWheels(Guid familyId, CancellationToken ct);
    Task<JsonArray> LiveWheels(CancellationToken ct);
    Task<JsonObject> Status(string wheelId, CancellationToken ct);
    Task<JsonObject> Spin(string wheelId, string key, CancellationToken ct);
    Task<JsonObject> BuyExtra(string wheelId, string key, CancellationToken ct);
    Task<ApiResult> Collect(Guid spinId, CancellationToken ct);
    Task<JsonObject> SaveWheel(Guid id, JsonObject body, CancellationToken ct);
    Task<ApiResult> Archive(Guid id, bool archived, CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
    Task<JsonArray> History(WheelHistoryQuery q, CancellationToken ct);
    Task<JsonArray> MyHistory(CancellationToken ct);
    Task<JsonObject> Config(Guid familyId, CancellationToken ct);
    Task<ApiResult> SaveConfig(Guid familyId, JsonObject body, CancellationToken ct);
    Task<JsonArray> Redemptions(Guid familyId, CancellationToken ct);
    Task<ApiResult> SetRedemption(Guid id, string status, string? note, CancellationToken ct);
    Task<JsonObject> Stats(Guid familyId, CancellationToken ct);
    Task<JsonArray> Audit(Guid familyId, CancellationToken ct);
    Task<JsonArray> PointsTransactions(Guid familyId, CancellationToken ct);
}

public sealed class WheelHistoryQuery { public DateTime? From { get; set; } public DateTime? To { get; set; } public string? PrizeId { get; set; } public Guid? UserId { get; set; } public Guid? GradeId { get; set; } public Guid? FamilyId { get; set; } public Guid? WheelId { get; set; } }

/// <summary>
/// The lucky wheel with every decision made on the server: eligibility, free/extra allowance, the weighted draw,
/// prize stock, points credit/charge and redemptions. The app only renders what this returns.
/// </summary>
public sealed class WheelService : ServiceBase, IWheelService
{
    private const string P = "lucky_wheel.";
    private static readonly string[] PrizeCategories = { "points", "stafro", "reward", "voucher", "coupon", "badge", "achievement", "gift", "custom", "none" };
    private static readonly ConcurrentDictionary<Guid, SemaphoreSlim> Locks = new();
    private static readonly TimeZoneInfo Cairo = FindCairo();
    private static TimeZoneInfo FindCairo() { try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); } catch { return TimeZoneInfo.CreateCustomTimeZone("cairo", TimeSpan.FromHours(2), "Cairo", "Cairo"); } }

    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IClock _clock; private readonly IPointsService _points; private readonly INotifier _notify; private readonly IHotCampaignService _hot;
    public WheelService(IAppDbContext db, IAccessService a, IClock c, IPointsService p, INotifier n, IHotCampaignService hot) { _db = db; _a = a; _clock = c; _points = p; _notify = n; _hot = hot; }

    // ------------------------------------------------------------------ helpers
    private static JsonObject Obj(string json) { try { return JsonNode.Parse(json) as JsonObject ?? new JsonObject(); } catch (JsonException) { return new JsonObject(); } }
    private static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    private static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    private static double D(JsonNode? n, double d) => n is JsonValue v ? (v.TryGetValue<double>(out var x) ? x : v.TryGetValue<int>(out var i) ? i : d) : d;
    private static int? I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var x) ? (int)x : null) : null;
    private static string Iso(DateTime d) => DateTime.SpecifyKind(d, DateTimeKind.Utc).ToString("O");
    private static DateTime CairoWall(DateTime utc) => TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(utc, DateTimeKind.Utc), Cairo);
    private static DateTime StartOfCairoDayUtc(DateTime utc) { var w = CairoWall(utc).Date; return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Cairo); }
    private static DateTime StartOfNextCairoDayUtc(DateTime utc) { var w = CairoWall(utc).Date.AddDays(1); return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Cairo); }
    private static DateTime? Day(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) && DateTime.TryParse(s, null, System.Globalization.DateTimeStyles.None, out var d) ? d.Date : null;

    private async Task Perm(string action, Guid familyId, CancellationToken ct)
    {
        if (!await _a.CanPermitAsync(P + action, familyId, ct)) throw ApiException.Forbidden($"Missing permission '{P}{action}'.");
    }
    private Task<bool> Can(string action, Guid familyId, CancellationToken ct) => _a.CanPermitAsync(P + action, familyId, ct);

    private async Task<Guid?> FamilyOfUser(Guid userId, CancellationToken ct) => await _db.FamilyMembers.Where(m => m.UserId == userId).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
    private async Task<Guid?> GradeOfUser(Guid userId, CancellationToken ct) => await (from ga in _db.GroupAssignments where ga.UserId == userId && ga.To == null join g in _db.Groups on ga.GroupId equals g.Id select (Guid?)g.StageId).FirstOrDefaultAsync(ct);

    private async Task Audit(Guid familyId, string action, string target = "", string detail = "") { _db.WheelAudits.Add(new WheelAuditRec { ActorId = _a.UserId, FamilyId = familyId, Action = action, Target = target, Detail = detail, CreatedBy = _a.UserId }); await _db.SaveChangesAsync(); }

    private static JsonObject WheelJson(LuckyWheelDoc d)
    {
        var o = Obj(d.Json); o["id"] = d.Id.ToString(); o["familyId"] = d.FamilyId.ToString(); o["published"] = d.Published; o["archived"] = d.Archived; return o;
    }
    private static JsonArray Prizes(JsonObject w) => w["prizes"] as JsonArray ?? new JsonArray();
    private static bool IsLive(JsonObject w, bool published, bool archived) => B(w["enabled"], true) && published && !archived;

    // prize rules (port of WheelPrize)
    private static bool InStock(JsonObject p) { var q = I(p["quantity"]); return q == null || q > 0; }
    private static bool Expired(JsonObject p, DateTime nowWall) { var e = Day(p["expiresAt"]); return e != null && nowWall > e.Value.AddDays(1); }
    private static bool Winnable(JsonObject p, DateTime nowWall) { var w = D(p["weight"], 1); return B(p["enabled"], true) && w > 0 && double.IsFinite(w) && InStock(p) && !Expired(p, nowWall); }
    private static bool TryAgain(JsonObject p) => S(p["category"]) == "none";
    private static bool AutoCredit(JsonObject p) => S(p["category"]) is "points" or "stafro";
    private static List<JsonObject> Segments(JsonObject w) => Prizes(w).OfType<JsonObject>().Where(p => B(p["enabled"], true)).ToList();

    // ------------------------------------------------------------------ engine
    internal static (List<string> errors, List<string> warnings, double total, Dictionary<string, double> percent) Validate(JsonObject w)
    {
        var errors = new List<string>(); var warnings = new List<string>(); double total = 0; var bad = false;
        var enabled = Segments(w);
        foreach (var p in enabled) { var x = D(p["weight"], 1); if (!double.IsFinite(x)) { errors.Add("wheel.v.nonFinite"); bad = true; } else if (x < 0) { errors.Add("wheel.v.negative"); bad = true; } else total += x; }
        if (enabled.Count == 0) errors.Add("wheel.v.noneEnabled"); else if (!bad && total <= 0) errors.Add("wheel.v.totalZero");
        if (enabled.Count == 1) warnings.Add("wheel.v.onePrize");
        if (enabled.Count > 0 && !enabled.Any(TryAgain)) warnings.Add("wheel.v.noFallback");
        if (enabled.Any(p => D(p["weight"], 1) == 0)) warnings.Add("wheel.v.zeroWeight");
        if (enabled.Any(p => !TryAgain(p) && I(p["quantity"]) == 0)) warnings.Add("wheel.v.soldOut");
        var live = enabled.Where(p => D(p["weight"], 1) > 0 && double.IsFinite(D(p["weight"], 1))).ToList(); var lt = live.Sum(p => D(p["weight"], 1));
        var percent = enabled.ToDictionary(p => S(p["id"]), p => lt > 0 && D(p["weight"], 1) > 0 && double.IsFinite(D(p["weight"], 1)) ? D(p["weight"], 1) / lt * 100 : 0);
        return (errors.Distinct().ToList(), warnings, total, percent);
    }

    private static (JsonObject prize, int index, bool fallback)? Draw(JsonObject w, DateTime nowWall)
    {
        var seg = Segments(w);
        var cand = Enumerable.Range(0, seg.Count).Where(i => Winnable(seg[i], nowWall)).ToList();
        if (cand.Count == 0) { var i = seg.FindIndex(TryAgain); return i < 0 ? null : (seg[i], i, true); }
        var total = cand.Sum(i => D(seg[i]["weight"], 1)); var r = Random.Shared.NextDouble() * total;
        foreach (var i in cand) { r -= D(seg[i]["weight"], 1); if (r < 0) return (seg[i], i, false); }
        var last = cand[^1]; return (seg[last], last, false);
    }

    private sealed record Elig(bool Ok, string? Reason, JsonObject? Args, DateTime? NextAt, int? Remaining);

    /// <summary>Audience + dates + minimum points + prizes. The per-day limits are the FAMILY's (see allowance), so the wheel's own spin limits are ignored (same as the app's "relaxed" wheel).</summary>
    private static Elig Eligible(JsonObject w, bool published, bool archived, Guid userId, Guid? gradeId, Guid familyId, int points, DateTime nowUtc, bool featureOn)
    {
        var now = CairoWall(nowUtc); var today = now.Date;
        if (!featureOn || !IsLive(w, published, archived)) return new(false, "wheel.err.disabled", null, null, null);
        var start = Day(w["start"]); var end = Day(w["end"]);
        if (start != null && today < start) return new(false, "wheel.err.notStarted", new JsonObject { ["date"] = start.Value.ToString("yyyy-MM-dd") }, null, null);
        if (end != null && today > end) return new(false, "wheel.err.ended", null, null, null);
        var r = w["rules"] as JsonObject ?? new JsonObject();
        var users = (r["userIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new(); var grades = (r["gradeIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new();
        if (users.Count > 0 && !users.Contains(userId.ToString())) return new(false, "wheel.err.user", null, null, null);
        if (grades.Count > 0 && (gradeId == null || !grades.Contains(gradeId.ToString()!))) return new(false, "wheel.err.grade", null, null, null);
        var min = I(r["minPoints"]) ?? 0;
        if (points < min) return new(false, "wheel.err.minPoints", new JsonObject { ["n"] = min }, null, null);
        if (!Prizes(w).OfType<JsonObject>().Any(p => B(p["enabled"], true) && (Winnable(p, now) || TryAgain(p)))) return new(false, "wheel.err.noPrizes", null, null, null);
        return new(true, null, null, null, null);
    }

    // family config
    private sealed record Cfg(Guid FamilyId, bool Enabled, bool RegEnabled, int RegPerDay, string Reset, bool PtsEnabled, int PtsCost, int PtsMaxPerDay, bool PtsRegular, int LowStock, JsonObject Raw, bool HotEnabled = true, int HotPerDay = 1, bool PtsHot = true)
    {
        /// <summary>The same config seen through one mode: a Hot Campaign uses the family's hot limits and its own price per extra spin.</summary>
        public Cfg For(Ctx c) => c.Mode == "hot" ? this with { RegEnabled = HotEnabled, RegPerDay = HotPerDay, PtsRegular = PtsHot, PtsCost = c.Hot?.ExtraSpinCost ?? PtsCost } : this;
    }
    private async Task<Cfg> LoadCfg(Guid familyId, CancellationToken ct)
    {
        var row = await _db.FamilyWheelCfgs.FirstOrDefaultAsync(c => c.FamilyId == familyId, ct);
        var o = row == null ? new JsonObject() : Obj(row.Json);
        var reg = o["regular"] as JsonObject ?? new JsonObject(); var pts = o["points"] as JsonObject ?? new JsonObject();
        var raw = new JsonObject
        {
            ["familyId"] = familyId.ToString(), ["enabled"] = B(o["enabled"], true),
            ["regular"] = new JsonObject { ["enabled"] = B(reg["enabled"], true), ["freePerDay"] = Math.Clamp(I(reg["freePerDay"]) ?? 1, 0, 1000) },
            ["hot"] = new JsonObject { ["enabled"] = B((o["hot"] as JsonObject)?["enabled"], true), ["freePerDay"] = Math.Clamp(I((o["hot"] as JsonObject)?["freePerDay"]) ?? 1, 0, 1000) },
            ["reset"] = S(o["reset"]) == "rolling24h" ? "rolling24h" : "calendarDay",
            ["points"] = new JsonObject { ["enabled"] = B(pts["enabled"], false), ["pointsPerSpin"] = Math.Clamp(I(pts["pointsPerSpin"]) ?? 10, 1, 1000000), ["maxExtraPerDay"] = Math.Clamp(I(pts["maxExtraPerDay"]) ?? 3, 0, 1000), ["allowRegular"] = B(pts["allowRegular"], true), ["allowHot"] = B(pts["allowHot"], true) },
            ["lowStockThreshold"] = Math.Clamp(I(o["lowStockThreshold"]) ?? 3, 0, 100000), ["titleAr"] = S(o["titleAr"]), ["titleEn"] = S(o["titleEn"]),
        };
        var p2 = (JsonObject)raw["points"]!; var r2 = (JsonObject)raw["regular"]!;
        var h2 = (JsonObject)raw["hot"]!;
        return new Cfg(familyId, B(raw["enabled"], true), B(r2["enabled"], true), I(r2["freePerDay"]) ?? 1, S(raw["reset"]), B(p2["enabled"], false), I(p2["pointsPerSpin"]) ?? 10, I(p2["maxExtraPerDay"]) ?? 3, B(p2["allowRegular"], true), I(raw["lowStockThreshold"]) ?? 3, raw, B(h2["enabled"], true), I(h2["freePerDay"]) ?? 1, B(p2["allowHot"], true));
    }

    private static DateTime WindowStart(string reset, DateTime nowUtc) => reset == "calendarDay" ? StartOfCairoDayUtc(nowUtc) : nowUtc.AddHours(-24);

    private sealed record Allow(int FreeTotal, int FreeLeft, int ExtraLeft, DateTime? NextFreeAt, int BoughtInWindow) { public int Total => FreeLeft + ExtraLeft; public bool CanSpin => Total > 0; }
    private static Allow Allowance(Cfg cfg, IEnumerable<DateTime> freeTimes, IEnumerable<DateTime> purchaseTimes, int unusedExtras, DateTime now)
    {
        var start = WindowStart(cfg.Reset, now);
        var used = freeTimes.Where(t => t >= start && t <= now).OrderBy(t => t).ToList();
        int left = Math.Max(0, cfg.RegPerDay - used.Count); DateTime? next = null;
        if (cfg.RegPerDay <= 0) left = 0;
        else if (left == 0) next = cfg.Reset == "calendarDay" ? StartOfNextCairoDayUtc(now) : used[used.Count - cfg.RegPerDay].AddHours(24);
        return new(cfg.RegPerDay, left, Math.Max(0, unusedExtras), next, purchaseTimes.Count(t => t >= start && t <= now));
    }
    private static string? PurchaseBlock(Cfg cfg, int balance, int bought)
    {
        if (!(cfg.PtsEnabled && cfg.PtsRegular)) return "lw.err.pointsOff";
        if (cfg.PtsCost <= 0) return "lw.err.badCost";
        if (bought >= cfg.PtsMaxPerDay) return "lw.err.extraCap";
        if (balance < cfg.PtsCost) return "lw.err.noPoints";
        return null;
    }

    private async Task<bool> FeatureOn(CancellationToken ct) { var s = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct); return s == null || B(Obj(s.Json)["enabled"], true); }

    // json builders
    private static JsonObject SpinJson(WheelSpinRec s) => new() { ["id"] = s.Id.ToString(), ["wheelId"] = (s.CampaignId == null ? "" : "hot:") + s.WheelId, ["userId"] = s.UserId.ToString(), ["prizeId"] = s.PrizeId, ["prizeNameAr"] = s.PrizeNameAr, ["prizeNameEn"] = s.PrizeNameEn, ["category"] = s.Category, ["value"] = s.Value, ["at"] = Iso(s.At), ["gradeId"] = s.GradeId?.ToString(), ["familyId"] = s.FamilyId.ToString(), ["collected"] = s.Collected, ["key"] = s.IdemKey, ["campaignId"] = s.CampaignId?.ToString(), ["spinType"] = s.SpinType };
    private static JsonObject ExtraJson(WheelExtraSpinRec e) => new() { ["id"] = e.Id.ToString(), ["key"] = e.IdemKey, ["userId"] = e.UserId.ToString(), ["familyId"] = e.FamilyId.ToString(), ["wheelId"] = (e.CampaignId == null ? "" : "hot:") + e.WheelId, ["campaignId"] = e.CampaignId?.ToString(), ["mode"] = e.CampaignId == null ? "regular" : "hot", ["points"] = e.Points, ["spins"] = 1, ["at"] = Iso(e.At), ["status"] = e.Status, ["usedBySpinId"] = e.UsedBySpinId?.ToString() };
    private static string RedStatus(PrizeRedemptionRec r, DateTime now) => (r.Status is "pending" or "approved") && r.ExpiresAt != null && now >= r.ExpiresAt ? "expired" : r.Status;
    private static JsonObject RedJson(PrizeRedemptionRec r, DateTime now) => new() { ["id"] = r.Id.ToString(), ["spinId"] = r.SpinId.ToString(), ["userId"] = r.UserId.ToString(), ["familyId"] = r.FamilyId.ToString(), ["wheelId"] = (r.CampaignId == null ? "" : "hot:") + r.WheelId, ["campaignId"] = r.CampaignId?.ToString(), ["prizeId"] = r.PrizeId, ["prizeNameAr"] = r.PrizeNameAr, ["prizeNameEn"] = r.PrizeNameEn, ["createdAt"] = Iso(r.CreatedAt), ["status"] = RedStatus(r, now), ["updatedAt"] = r.StatusAt == null ? null : Iso(r.StatusAt.Value), ["updatedBy"] = r.StatusBy?.ToString(), ["note"] = r.Note, ["expiresAt"] = r.ExpiresAt == null ? null : Iso(r.ExpiresAt.Value) };

    // ------------------------------------------------------------------ settings
    public async Task<JsonObject> Settings(CancellationToken ct) { var s = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct); var o = s == null ? new JsonObject() : Obj(s.Json); return new JsonObject { ["enabled"] = B(o["enabled"], true), ["skinOverrideSeasonId"] = o["skinOverrideSeasonId"]?.GetValue<string>() }; }
    public async Task<JsonObject> SaveSettings(JsonObject body, CancellationToken ct)
    {
        if ((await _a.ScopeAsync(ct)).IsAdmin == false) throw ApiException.Forbidden("Only the admin changes the global wheel switch.");
        var s = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct);
        if (s == null) { s = new AppSetting { Key = "wheel.settings", CreatedBy = _a.UserId }; _db.AppSettings.Add(s); }
        s.Json = new JsonObject { ["enabled"] = B(body["enabled"], true), ["skinOverrideSeasonId"] = body["skinOverrideSeasonId"]?.GetValue<string>() }.ToJsonString(); s.UpdatedBy = _a.UserId;
        await _db.SaveChangesAsync(ct); return await Settings(ct);
    }

    // ------------------------------------------------------------------ listing
    private async Task<List<Guid>> ViewableFamilies(string action, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var ids = s.IsAdmin ? await _db.Families.Select(f => f.Id).ToListAsync(ct) : s.FamilyIds.ToList();
        var ok = new List<Guid>(); foreach (var f in ids) if (await Can(action, f, ct)) ok.Add(f);
        return ok;
    }

    public async Task<JsonArray> AllWheels(CancellationToken ct)
    {
        if ((await _a.ScopeAsync(ct)).IsStudent) throw ApiException.Forbidden();
        var fams = await ViewableFamilies("view", ct);
        var list = await _db.LuckyWheels.Where(w => fams.Contains(w.FamilyId)).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        return new JsonArray(list.Select(w => (JsonNode)WheelJson(w)).ToArray());
    }

    public async Task<JsonArray> FamilyWheels(Guid familyId, CancellationToken ct)
    {
        await Perm("view", familyId, ct);
        var list = await _db.LuckyWheels.Where(w => w.FamilyId == familyId).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        return new JsonArray(list.Select(w => (JsonNode)WheelJson(w)).ToArray());
    }

    public async Task<JsonArray> LiveWheels(CancellationToken ct)
    {
        var res = new JsonArray(); if (!await FeatureOn(ct)) return res;
        var s = await _a.ScopeAsync(ct);
        var fams = s.IsStudent ? s.FamilyIds.ToList() : await ViewableFamilies("view", ct);
        var now = _clock.UtcNow; var today = CairoWall(now).Date;
        var list = await _db.LuckyWheels.Where(w => fams.Contains(w.FamilyId) && w.Published && !w.Archived).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        foreach (var w in list)
        {
            var j = WheelJson(w); if (!IsLive(j, w.Published, w.Archived)) continue;
            var c = await LoadCfg(w.FamilyId, ct); if (!c.Enabled || !c.RegEnabled) continue;
            var end = Day(j["end"]); if (end != null && today > end) continue;
            res.Add(j);
        }
        return res;
    }

    // ------------------------------------------------------------------ status / spin
    private sealed record Ctx(LuckyWheelDoc? Doc, JsonObject Wheel, Guid FamilyId, string Mode = "regular", HotAccess? Hot = null)
    {
        /// <summary>The id spins are stored under: the wheel's id, or the campaign's id for a Hot Campaign.</summary>
        public Guid Key => Doc?.Id ?? Hot!.Item.Id;
        public bool Published => Doc?.Published ?? true;
        public bool Archived => Doc?.Archived ?? false;
        public Guid? CampaignId => Hot?.Item.Id;
        public string? Deny => Hot?.DenyKey;
        /// <summary>Why buying/spinning is closed for the whole campaign (cooldown and max-wins only stop spinning, not buying).</summary>
        public string? HardDeny => Deny is "hot.err.cooldown" or "hot.err.maxWins" or "hot.err.maxSpins" ? null : Deny;
    }

    private static bool TryWheelKey(string id, out Guid guid, out bool hot)
    {
        hot = id.StartsWith("hot:", StringComparison.Ordinal); return Guid.TryParse(hot ? id[4..] : id, out guid);
    }

    private async Task<Ctx> Context(string wheelId, CancellationToken ct)
    {
        if (!TryWheelKey(wheelId, out var key, out var isHot)) throw ApiException.NotFound("Wheel");
        if (isHot)
        {
            var mineSpins = await _db.WheelSpins.Where(x => x.CampaignId == key && x.UserId == _a.UserId).ToListAsync(ct);
            var acc = await _hot.AccessAsync(key, mineSpins, ct);
            return new Ctx(null, acc.Wheel, acc.Item.FamilyId, "hot", acc);
        }
        var wheelGuid = key; wheelId = key.ToString();
        {
        var d = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == wheelGuid, ct) ?? throw ApiException.NotFound("Wheel");
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) { if (!s.FamilyIds.Contains(d.FamilyId)) throw ApiException.NotFound("Wheel"); }
        else if (!await Can("view", d.FamilyId, ct)) throw ApiException.Forbidden();
        return new Ctx(d, WheelJson(d), d.FamilyId);
        }
    }

    private async Task<Allow> AllowanceOf(Ctx c, Cfg cfg, Guid userId, DateTime now, CancellationToken ct)
    {
        var free = await _db.WheelSpins.Where(x => x.WheelId == c.Key && x.UserId == userId && x.SpinType == "free").Select(x => x.At).ToListAsync(ct);
        var ex = await _db.WheelExtraSpins.Where(x => x.WheelId == c.Key && x.UserId == userId).Select(x => new { x.At, x.Status }).ToListAsync(ct);
        return Allowance(cfg, free, ex.Select(x => x.At), ex.Count(x => x.Status == "granted"), now);
    }

    public async Task<JsonObject> Status(string wheelId, CancellationToken ct)
    {
        var c = await Context(wheelId, ct); var me = _a.UserId; var s = await _a.ScopeAsync(ct); var now = _clock.UtcNow;
        var cfg = (await LoadCfg(c.FamilyId, ct)).For(c); var balance = await _points.BalanceAsync(me, c.FamilyId, ct);
        var mine = await _db.WheelSpins.Where(x => x.WheelId == c.Key && x.UserId == me).OrderByDescending(x => x.At).ToListAsync(ct);
        var report = Validate(c.Wheel);
        Elig e; Allow? al = null;
        if (!s.IsStudent) e = new(false, "wheel.err.studentsOnly", null, null, null);
        else if (c.Deny != null) e = new(false, c.Deny, null, null, null);
        else if (!cfg.Enabled || !cfg.RegEnabled) e = new(false, "lw.err.familyOff", null, null, null);
        else
        {
            var b = Eligible(c.Wheel, c.Published, c.Archived, me, await GradeOfUser(me, ct), c.FamilyId, balance, now, await FeatureOn(ct));
            al = await AllowanceOf(c, cfg, me, now, ct);
            e = !b.Ok ? b : al.CanSpin ? new(true, null, null, null, al.Total) : new(false, "wheel.err.limitDay", null, al.NextFreeAt, null);
        }
        if (s.IsStudent && al == null) al = await AllowanceOf(c, cfg, me, now, ct);
        var block = !s.IsStudent || al == null ? null : c.HardDeny ?? PurchaseBlock(cfg, balance, al.BoughtInWindow);
        return new JsonObject
        {
            ["wheel"] = c.Wheel, ["mode"] = c.Mode, ["campaignId"] = c.CampaignId?.ToString(), ["campaignEnd"] = c.Hot?.WindowEnd == null ? null : Iso(c.Hot.WindowEnd.Value),
            ["eligibility"] = new JsonObject { ["ok"] = e.Ok, ["reasonKey"] = e.Reason, ["args"] = e.Args, ["remaining"] = e.Remaining, ["nextAt"] = e.NextAt == null ? null : Iso(e.NextAt.Value) },
            ["history"] = new JsonArray(mine.Select(x => (JsonNode)SpinJson(x)).ToArray()),
            ["report"] = new JsonObject { ["total"] = report.total, ["percent"] = new JsonObject(report.percent.Select(kv => KeyValuePair.Create(kv.Key, (JsonNode?)kv.Value))), ["errors"] = new JsonArray(report.errors.Select(x => (JsonNode)x).ToArray()), ["warnings"] = new JsonArray(report.warnings.Select(x => (JsonNode)x).ToArray()) },
            ["config"] = cfg.Raw,
            ["allowance"] = al == null ? null : new JsonObject { ["freeTotal"] = al.FreeTotal, ["freeLeft"] = al.FreeLeft, ["extraLeft"] = al.ExtraLeft, ["nextFreeAt"] = al.NextFreeAt == null ? null : Iso(al.NextFreeAt.Value), ["extraBoughtInWindow"] = al.BoughtInWindow },
            ["extraCost"] = cfg.PtsCost, ["balance"] = balance, ["buyBlock"] = block,
        };
    }

    private static SemaphoreSlim LockOf(Guid user) => Locks.GetOrAdd(user, _ => new SemaphoreSlim(1, 1));

    public async Task<JsonObject> Spin(string wheelId, string key, CancellationToken ct)
    {
        var me = _a.UserId; var sc = await _a.ScopeAsync(ct);
        if (!sc.IsStudent) throw ApiException.Validation("wheel", "wheel.err.studentsOnly");
        if (string.IsNullOrWhiteSpace(key) || key.Length > 100) throw ApiException.Validation("key", "lw.err.badKey");
        var gate = LockOf(me); await gate.WaitAsync(ct);
        try
        {
            for (var attempt = 0; ; attempt++)
            {
                try { return await SpinOnce(wheelId, key, ct); }
                catch (DbUpdateConcurrencyException) when (attempt < 4) { foreach (var e in _db.ChangeTracker.Entries().ToList()) e.State = EntityState.Detached; }
            }
        }
        finally { gate.Release(); }
    }

    private async Task<JsonObject> SpinOnce(string wheelId, string key, CancellationToken ct)
    {
        var strategy = _db.Database.CreateExecutionStrategy();
        JsonObject? result = null;
        Guid? notifyUser = null; string? notifyAr = null, notifyEn = null;
        await strategy.ExecuteAsync(async () =>
        {
            _db.ChangeTracker.Clear();
            notifyUser = null; notifyAr = null; notifyEn = null;
            var me = _a.UserId; var c = await Context(wheelId, ct); var now = _clock.UtcNow;
            // idempotency: a repeated key returns the FIRST outcome
            var prior = await _db.WheelSpins.FirstOrDefaultAsync(x => x.UserId == me && x.IdemKey == key, ct);
            if (prior != null && prior.WheelId == c.Key)
            {
                var seg0 = Segments(c.Wheel); var i0 = seg0.FindIndex(p => S(p["id"]) == prior.PrizeId);
                if (i0 >= 0) { result = Outcome(prior, seg0[i0], i0, null, false); return; }
            }
            if (c.Deny != null) throw ApiException.Validation("wheel", c.Deny);
            var cfg = (await LoadCfg(c.FamilyId, ct)).For(c);
            if (!cfg.Enabled || !cfg.RegEnabled) throw ApiException.Validation("wheel", "lw.err.familyOff");
            var balance = await _points.BalanceAsync(me, c.FamilyId, ct); var grade = await GradeOfUser(me, ct);
            var el = Eligible(c.Wheel, c.Published, c.Archived, me, grade, c.FamilyId, balance, now, await FeatureOn(ct));
            if (!el.Ok) throw ApiException.Validation("wheel", el.Reason!);
            var al = await AllowanceOf(c, cfg, me, now, ct);
            if (!al.CanSpin) throw ApiException.Validation("wheel", "wheel.err.limitDay");
            if (Validate(c.Wheel).errors.Count > 0) throw ApiException.Validation("wheel", "wheel.err.misconfigured");
            var draw = Draw(c.Wheel, CairoWall(now)) ?? throw ApiException.Validation("wheel", "wheel.err.noPrizes");
            var prize = draw.prize; var prizeId = S(prize["id"]);

            await using var tx = await _db.Database.BeginTransactionAsync(ct);
            // stock: decrement inside the same transaction; a concurrent change makes SaveChanges fail on the version and the draw is retried
            var q = I(prize["quantity"]);
            if (q != null && !TryAgain(prize))
            {
                // regular wheel: its own stock. Hot campaign: its own prizes, or the shared stock of the base wheel
                if (c.Doc != null) { c.Doc.Json = DecrementStock(c.Doc.Json, prizeId); c.Doc.Version++; }
                else if (c.Hot!.OwnPrizes)
                {
                    var o = Obj(c.Hot.Item.Json); var pr = o["prizes"] as JsonObject;
                    if (pr?["prizes"] is JsonArray arr) foreach (var p in arr.OfType<JsonObject>()) if (S(p["id"]) == prizeId) p["quantity"] = Math.Max(0, (I(p["quantity"]) ?? 0) - 1);
                    c.Hot.Item.Json = o.ToJsonString(); c.Hot.Item.Version++;
                }
                else if (c.Hot!.BaseWheelId != null)
                {
                    var bd = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == c.Hot.BaseWheelId, ct);
                    if (bd != null) { bd.Json = DecrementStock(bd.Json, prizeId); bd.Version++; }
                }
            }
            var useFree = al.FreeLeft > 0;
            var spin = new WheelSpinRec { WheelId = c.Key, UserId = me, FamilyId = c.FamilyId, GradeId = grade, PrizeId = prizeId, PrizeNameAr = S(prize["nameAr"]), PrizeNameEn = S(prize["nameEn"]), Category = S(prize["category"], "custom"), Value = I(prize["value"]) ?? 0, At = now, Collected = AutoCredit(prize), IdemKey = key, SpinType = useFree ? "free" : "points", CampaignId = c.CampaignId, CreatedBy = me };
            if (!useFree)
            {
                var extra = await _db.WheelExtraSpins.Where(x => x.UserId == me && x.WheelId == c.Key && x.Status == "granted").OrderBy(x => x.At).FirstOrDefaultAsync(ct) ?? throw ApiException.Validation("wheel", "wheel.err.limitDay");
                extra.Status = "used"; extra.UsedBySpinId = spin.Id;
            }
            _db.WheelSpins.Add(spin);
            if (AutoCredit(prize) && spin.Value > 0) await _points.AwardAsync(c.FamilyId, me, spin.Value, S(c.Wheel["nameAr"]), "wheel", spin.Id, null, ct, S(c.Wheel["nameEn"]).Length > 0 ? S(c.Wheel["nameEn"]) : S(c.Wheel["nameAr"]));
            PrizeRedemptionRec? red = null;
            if (!AutoCredit(prize) && !TryAgain(prize))
            {
                var exp = Day(prize["expiresAt"]);
                red = new PrizeRedemptionRec { SpinId = spin.Id, UserId = me, FamilyId = c.FamilyId, WheelId = c.Key, CampaignId = c.CampaignId, PrizeId = prizeId, PrizeNameAr = spin.PrizeNameAr, PrizeNameEn = spin.PrizeNameEn, ExpiresAt = exp == null ? null : DateTime.SpecifyKind(exp.Value.AddDays(1), DateTimeKind.Utc), CreatedBy = me };
                _db.PrizeRedemptions.Add(red);
            }
            await _db.SaveChangesAsync(ct);
            await tx.CommitAsync(ct);
            if (red != null) { notifyUser = me; notifyAr = $"ربحت {spin.PrizeNameAr}"; notifyEn = $"You won {spin.PrizeNameEn}"; }
            var after = Allowance(cfg, (await _db.WheelSpins.Where(x => x.WheelId == c.Key && x.UserId == me && x.SpinType == "free").Select(x => x.At).ToListAsync(ct)), Array.Empty<DateTime>(), Math.Max(0, al.ExtraLeft - (useFree ? 0 : 1)), now);
            result = Outcome(spin, prize, draw.index, after.Total, draw.fallback);
        });
        if (notifyUser != null) await _notify.SendAsync(notifyUser.Value, notifyAr!, notifyAr!, "announcement", ct, "/shared/spin", notifyEn!, notifyEn!);
        return result!;
    }

    private static string DecrementStock(string json, string prizeId)
    {
        var j = Obj(json);
        foreach (var p in Prizes(j).OfType<JsonObject>()) if (S(p["id"]) == prizeId) p["quantity"] = Math.Max(0, (I(p["quantity"]) ?? 0) - 1);
        return j.ToJsonString();
    }

    private static JsonObject Outcome(WheelSpinRec s, JsonObject prize, int index, int? remaining, bool fallback) => new() { ["spin"] = SpinJson(s), ["prize"] = JsonNode.Parse(prize.ToJsonString()), ["segmentIndex"] = index, ["remaining"] = remaining, ["fallback"] = fallback };

    public async Task<JsonObject> BuyExtra(string wheelId, string key, CancellationToken ct)
    {
        var me = _a.UserId; if (!(await _a.ScopeAsync(ct)).IsStudent) throw ApiException.Validation("wheel", "wheel.err.studentsOnly");
        if (string.IsNullOrWhiteSpace(key) || key.Length > 100) throw ApiException.Validation("key", "lw.err.badKey");
        var gate = LockOf(me); await gate.WaitAsync(ct);
        try
        {
            WheelExtraSpinRec? grant = null;
            var strategy = _db.Database.CreateExecutionStrategy();
            await strategy.ExecuteAsync(async () =>
            {
                _db.ChangeTracker.Clear();
                grant = null;
                var prior = await _db.WheelExtraSpins.FirstOrDefaultAsync(x => x.UserId == me && x.IdemKey == key, ct);
                if (prior != null) { grant = prior; return; }
                var c = await Context(wheelId, ct); var cfg = (await LoadCfg(c.FamilyId, ct)).For(c); var now = _clock.UtcNow;
                if (!cfg.Enabled || !cfg.RegEnabled) throw ApiException.Validation("wheel", "lw.err.familyOff");
                if (c.HardDeny != null) throw ApiException.Validation("wheel", c.HardDeny); // an ended / not started campaign sells nothing
                var al = await AllowanceOf(c, cfg, me, now, ct); var balance = await _points.BalanceAsync(me, c.FamilyId, ct);
                var block = PurchaseBlock(cfg, balance, al.BoughtInWindow); if (block != null) throw ApiException.Validation("wheel", block);
                await using var tx = await _db.Database.BeginTransactionAsync(ct);
                grant = new WheelExtraSpinRec { UserId = me, FamilyId = c.FamilyId, WheelId = c.Key, CampaignId = c.CampaignId, IdemKey = key, Points = cfg.PtsCost, At = now, CreatedBy = me };
                _db.WheelExtraSpins.Add(grant);
                await _points.AwardAsync(c.FamilyId, me, -cfg.PtsCost, S(c.Wheel["nameAr"]), "wheel_extra", grant.Id, null, ct, S(c.Wheel["nameEn"]).Length > 0 ? S(c.Wheel["nameEn"]) : S(c.Wheel["nameAr"]));
                await _db.SaveChangesAsync(ct); await tx.CommitAsync(ct);
            });
            return ExtraJson(grant!);
        }
        finally { gate.Release(); }
    }

    public async Task<ApiResult> Collect(Guid spinId, CancellationToken ct)
    {
        var s = await _db.WheelSpins.FirstOrDefaultAsync(x => x.Id == spinId && x.UserId == _a.UserId, ct) ?? throw ApiException.NotFound("Spin");
        s.Collected = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    // ------------------------------------------------------------------ wheel editing
    private static string Canon(JsonNode? n) => n == null ? "null" : n.ToJsonString();
    /// <summary>The granular actions a save needs, found by comparing with what is stored (same rules the app used).</summary>
    private static HashSet<string> Needed(JsonObject? old, JsonObject w)
    {
        var need = new HashSet<string>();
        if (old == null) { need.Add("manage_settings"); if (Prizes(w).Count > 0) need.Add("add_prize"); return need; }
        var o = Prizes(old).OfType<JsonObject>().ToDictionary(p => S(p["id"])); var n = Prizes(w).OfType<JsonObject>().ToDictionary(p => S(p["id"]), p => p);
        if (n.Keys.Any(k => !o.ContainsKey(k))) need.Add("add_prize");
        if (o.Keys.Any(k => !n.ContainsKey(k))) need.Add("delete_prize");
        foreach (var k in n.Keys.Where(o.ContainsKey))
        {
            if (Canon(o[k]["weight"]) != Canon(n[k]["weight"])) need.Add("edit_probabilities");
            if (Canon(o[k]["quantity"]) != Canon(n[k]["quantity"])) need.Add("manage_inventory");
            var a = (JsonObject)JsonNode.Parse(o[k].ToJsonString())!; var b = (JsonObject)JsonNode.Parse(n[k].ToJsonString())!;
            foreach (var x in new[] { "weight", "quantity" }) { a.Remove(x); b.Remove(x); }
            if (a.ToJsonString() != b.ToJsonString()) need.Add("edit_prize");
        }
        if (Canon(old["style"]) + Canon(old["seasonSkins"]) != Canon(w["style"]) + Canon(w["seasonSkins"])) need.Add("manage_appearance");
        string Rest(JsonObject x) { var c = (JsonObject)JsonNode.Parse(x.ToJsonString())!; foreach (var k in new[] { "prizes", "style", "seasonSkins", "id", "familyId", "archived" }) c.Remove(k); return c.ToJsonString(); }
        if (Rest(old) != Rest(w)) need.Add("manage_settings");
        return need;
    }

    public async Task<JsonObject> SaveWheel(Guid id, JsonObject body, CancellationToken ct)
    {
        if (!Guid.TryParse(S(body["familyId"]), out var familyId)) throw ApiException.Validation("familyId", "lw.v.family");
        if (!await _db.Families.AnyAsync(f => f.Id == familyId, ct)) throw ApiException.Validation("familyId", "lw.v.family");
        var d = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct);
        if (d != null && d.FamilyId != familyId) throw ApiException.Validation("familyId", "lw.v.familyLocked");
        var oldJson = d == null ? null : WheelJson(d);
        var published = B(body["published"], false);
        foreach (var need in Needed(oldJson, body)) await Perm(need, familyId, ct);
        if (string.IsNullOrWhiteSpace(S(body["nameAr"]) + S(body["nameEn"]))) throw ApiException.Validation("nameAr", "seasons.needName");
        var s = Day(body["start"]); var e = Day(body["end"]); if (s != null && e != null && e < s) throw ApiException.Validation("end", "seasons.endBeforeStart");
        var prizes = Prizes(body).OfType<JsonObject>().ToList();
        if (prizes.Any(p => (I(p["quantity"]) ?? 0) < 0)) throw ApiException.Validation("prizes", "lw.v.stock");
        if (prizes.Any(p => !PrizeCategories.Contains(S(p["category"], "custom")))) throw ApiException.Validation("prizes", "lw.v.category");
        if (prizes.Select(p => S(p["id"])).Distinct().Count() != prizes.Count || prizes.Any(p => S(p["id"]).Length == 0)) throw ApiException.Validation("prizes", "lw.v.prizeIds");
        if (published && Validate(body).errors.Count > 0) throw ApiException.Validation("prizes", "wheel.err.misconfigured");
        var stored = (JsonObject)JsonNode.Parse(body.ToJsonString())!; foreach (var k in new[] { "id", "familyId", "published", "archived" }) stored.Remove(k);
        if (stored.ToJsonString().Length > 256 * 1024) throw ApiException.Validation("wheel", "Wheel definition is too large.");
        if (d == null) { d = new LuckyWheelDoc { Id = id, FamilyId = familyId, CreatedBy = _a.UserId }; _db.LuckyWheels.Add(d); }
        d.Json = stored.ToJsonString(); d.Published = published && !(oldJson != null && B(oldJson["archived"], false)); d.UpdatedBy = _a.UserId; d.Version++;
        await _db.SaveChangesAsync(ct);
        await Audit(familyId, oldJson == null ? "wheel.create" : "wheel.update", id.ToString());
        return WheelJson(d);
    }

    public async Task<ApiResult> Archive(Guid id, bool archived, CancellationToken ct)
    {
        var d = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct) ?? throw ApiException.NotFound("Wheel");
        await Perm("manage_settings", d.FamilyId, ct);
        d.Archived = archived; if (archived) d.Published = false; d.Version++; await _db.SaveChangesAsync(ct);
        await Audit(d.FamilyId, archived ? "wheel.archive" : "wheel.restore", id.ToString()); return NoContent();
    }

    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var d = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct) ?? throw ApiException.NotFound("Wheel");
        await Perm("manage_settings", d.FamilyId, ct);
        if (await _db.WheelSpins.AnyAsync(s => s.WheelId == id, ct)) throw ApiException.Validation("wheel", "wheel.err.hasSpins");
        d.IsDeleted = true; await _db.SaveChangesAsync(ct); await Audit(d.FamilyId, "wheel.delete", id.ToString()); return NoContent();
    }

    // ------------------------------------------------------------------ history / analytics
    public async Task<JsonArray> History(WheelHistoryQuery q, CancellationToken ct)
    {
        var sc = await _a.ScopeAsync(ct); if (sc.IsStudent) throw ApiException.Forbidden();
        var fams = await ViewableFamilies("view_history", ct); if (fams.Count == 0) throw ApiException.Forbidden();
        if (q.FamilyId != null && !fams.Contains(q.FamilyId.Value)) throw ApiException.Forbidden();
        var x = _db.WheelSpins.Where(s => fams.Contains(s.FamilyId));
        if (q.FamilyId != null) x = x.Where(s => s.FamilyId == q.FamilyId);
        if (q.WheelId != null) x = x.Where(s => s.WheelId == q.WheelId); if (q.UserId != null) x = x.Where(s => s.UserId == q.UserId); if (q.GradeId != null) x = x.Where(s => s.GradeId == q.GradeId);
        if (!string.IsNullOrEmpty(q.PrizeId)) x = x.Where(s => s.PrizeId == q.PrizeId);
        if (q.From != null) x = x.Where(s => s.At >= StartOfCairoDayUtc(q.From.Value.ToUniversalTime()));
        if (q.To != null) x = x.Where(s => s.At < StartOfNextCairoDayUtc(q.To.Value.ToUniversalTime()));
        var list = await x.OrderByDescending(s => s.At).Take(2000).ToListAsync(ct);
        return new JsonArray(list.Select(s => (JsonNode)SpinJson(s)).ToArray());
    }

    public async Task<JsonArray> MyHistory(CancellationToken ct)
    {
        var me = _a.UserId; var now = _clock.UtcNow;
        var spins = await _db.WheelSpins.Where(s => s.UserId == me).OrderByDescending(s => s.At).Take(500).ToListAsync(ct);
        var wheelIds = spins.Select(s => s.WheelId).Distinct().ToList(); var wheels = await _db.LuckyWheels.Where(w => wheelIds.Contains(w.Id)).ToDictionaryAsync(w => w.Id, ct);
        var ids = spins.Select(s => s.Id).ToList(); var reds = await _db.PrizeRedemptions.Where(r => ids.Contains(r.SpinId)).ToDictionaryAsync(r => r.SpinId, ct);
        var campIds = spins.Where(s => s.CampaignId != null).Select(s => s.CampaignId!.Value).Distinct().ToList();
        var camps = (await _db.ContentItems.Where(x => x.Kind == "hotCampaign" && campIds.Contains(x.Id)).ToListAsync(ct)).ToDictionary(x => x.Id, HotCampaignService.Json);
        var res = new JsonArray();
        foreach (var s in spins)
        {
            var w = wheels.TryGetValue(s.WheelId, out var d) ? WheelJson(d) : null;
            var camp = s.CampaignId != null && camps.TryGetValue(s.CampaignId.Value, out var cj) ? cj : null;
            res.Add(new JsonObject { ["spin"] = SpinJson(s), ["wheelNameAr"] = w == null ? (camp == null ? s.WheelId.ToString() : S(camp["nameAr"])) : S(w["nameAr"]), ["wheelNameEn"] = w == null ? (camp == null ? s.WheelId.ToString() : S(camp["nameEn"])) : S(w["nameEn"]), ["campaignNameAr"] = camp == null ? null : S(camp["nameAr"]), ["campaignNameEn"] = camp == null ? null : S(camp["nameEn"]), ["redemption"] = reds.TryGetValue(s.Id, out var r) ? RedJson(r, now) : null });
        }
        return res;
    }

    // ------------------------------------------------------------------ family config
    public async Task<JsonObject> Config(Guid familyId, CancellationToken ct) { await Perm("view", familyId, ct); return (await LoadCfg(familyId, ct)).Raw; }

    public async Task<ApiResult> SaveConfig(Guid familyId, JsonObject body, CancellationToken ct)
    {
        if (!await _db.Families.AnyAsync(f => f.Id == familyId, ct)) throw ApiException.Validation("familyId", "lw.v.family");
        body["familyId"] = familyId.ToString();
        var next = await ParseCfg(familyId, body); var old = await LoadCfg(familyId, ct);
        if ((I((next.Raw["regular"] as JsonObject)?["freePerDay"]) ?? 0) < 0 || (I((next.Raw["hot"] as JsonObject)?["freePerDay"]) ?? 0) < 0) throw ApiException.Validation("regular", "lw.v.limit");
        var need = new HashSet<string>();
        string Lim(Cfg c) => Canon(c.Raw["regular"]) + Canon(c.Raw["hot"]) + Canon(c.Raw["reset"]);
        if (Lim(old) != Lim(next)) need.Add("manage_daily_limits");
        if (Canon(old.Raw["points"]) != Canon(next.Raw["points"])) need.Add("manage_points_spins");
        if (old.Enabled != next.Enabled || old.LowStock != next.LowStock || S(old.Raw["titleAr"]) != S(next.Raw["titleAr"]) || S(old.Raw["titleEn"]) != S(next.Raw["titleEn"])) need.Add("manage_settings");
        foreach (var n in need) await Perm(n, familyId, ct);
        if (need.Count == 0) return NoContent();
        var row = await _db.FamilyWheelCfgs.FirstOrDefaultAsync(c => c.FamilyId == familyId, ct);
        if (row == null) { row = new FamilyWheelCfg { FamilyId = familyId, CreatedBy = _a.UserId }; _db.FamilyWheelCfgs.Add(row); }
        row.Json = next.Raw.ToJsonString(); row.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct);
        await Audit(familyId, "config.update", detail: string.Join(',', need)); return NoContent();
    }

    private async Task<Cfg> ParseCfg(Guid familyId, JsonObject body)
    {
        // reuse LoadCfg's normalisation by round-tripping through a temporary row-less parse
        var o = body; var reg = o["regular"] as JsonObject ?? new(); var pts = o["points"] as JsonObject ?? new(); var hot = o["hot"] as JsonObject ?? new();
        var raw = new JsonObject
        {
            ["familyId"] = familyId.ToString(), ["enabled"] = B(o["enabled"], true),
            ["regular"] = new JsonObject { ["enabled"] = B(reg["enabled"], true), ["freePerDay"] = Math.Clamp(I(reg["freePerDay"]) ?? 1, 0, 1000) },
            ["hot"] = new JsonObject { ["enabled"] = B(hot["enabled"], true), ["freePerDay"] = Math.Clamp(I(hot["freePerDay"]) ?? 1, 0, 1000) },
            ["reset"] = S(o["reset"]) == "rolling24h" ? "rolling24h" : "calendarDay",
            ["points"] = new JsonObject { ["enabled"] = B(pts["enabled"], false), ["pointsPerSpin"] = Math.Clamp(I(pts["pointsPerSpin"]) ?? 10, 1, 1000000), ["maxExtraPerDay"] = Math.Clamp(I(pts["maxExtraPerDay"]) ?? 3, 0, 1000), ["allowRegular"] = B(pts["allowRegular"], true), ["allowHot"] = B(pts["allowHot"], true) },
            ["lowStockThreshold"] = Math.Clamp(I(o["lowStockThreshold"]) ?? 3, 0, 100000), ["titleAr"] = S(o["titleAr"]), ["titleEn"] = S(o["titleEn"]),
        };
        var p2 = (JsonObject)raw["points"]!; var r2 = (JsonObject)raw["regular"]!;
        return await Task.FromResult(new Cfg(familyId, B(raw["enabled"], true), B(r2["enabled"], true), I(r2["freePerDay"]) ?? 1, S(raw["reset"]), B(p2["enabled"], false), I(p2["pointsPerSpin"]) ?? 10, I(p2["maxExtraPerDay"]) ?? 3, B(p2["allowRegular"], true), I(raw["lowStockThreshold"]) ?? 3, raw));
    }

    // ------------------------------------------------------------------ redemptions / stats / audit
    public async Task<JsonArray> Redemptions(Guid familyId, CancellationToken ct)
    {
        if (!await Can("manage_redemptions", familyId, ct)) await Perm("view_history", familyId, ct);
        var now = _clock.UtcNow; var list = await _db.PrizeRedemptions.Where(r => r.FamilyId == familyId).OrderByDescending(r => r.CreatedAt).ToListAsync(ct);
        return new JsonArray(list.Select(r => (JsonNode)RedJson(r, now)).ToArray());
    }

    private static readonly Dictionary<string, string[]> Flow = new() { ["pending"] = new[] { "approved", "rejected", "expired" }, ["approved"] = new[] { "redeemed", "rejected", "expired" } };
    public async Task<ApiResult> SetRedemption(Guid id, string status, string? note, CancellationToken ct)
    {
        var r = await _db.PrizeRedemptions.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Redemption");
        await Perm("manage_redemptions", r.FamilyId, ct);
        var now = _clock.UtcNow; var cur = RedStatus(r, now);
        if (!Flow.TryGetValue(cur, out var nexts) || !nexts.Contains(status)) throw ApiException.Validation("status", "lw.err.redeemFlow");
        r.Status = status; r.StatusBy = _a.UserId; r.StatusAt = now; if (note != null) r.Note = note.Length > 500 ? note[..500] : note;
        await _db.SaveChangesAsync(ct); await Audit(r.FamilyId, "redemption." + status, r.Id.ToString());
        if (status == "approved") await _notify.SendAsync(r.UserId, "جائزتك جاهزة للاستلام", "جائزتك جاهزة للاستلام", "announcement", ct, "/shared/spin", "Your prize is ready", "Your prize is ready");
        return NoContent();
    }

    public async Task<JsonObject> Stats(Guid familyId, CancellationToken ct)
    {
        await Perm("view_analytics", familyId, ct); var now = _clock.UtcNow; var cfg = await LoadCfg(familyId, ct);
        var spins = await _db.WheelSpins.Where(s => s.FamilyId == familyId).Select(s => new { s.PrizeId, s.UserId, s.SpinType, s.CampaignId }).ToListAsync(ct);
        var byPrize = spins.GroupBy(s => s.PrizeId).ToDictionary(g => g.Key, g => g.Count());
        var reds = (await _db.PrizeRedemptions.Where(r => r.FamilyId == familyId).ToListAsync(ct)).GroupBy(r => RedStatus(r, now)).ToDictionary(g => g.Key, g => g.Count());
        var inventory = new JsonObject(); var low = new JsonObject();
        foreach (var w in await _db.LuckyWheels.Where(w => w.FamilyId == familyId).ToListAsync(ct))
            foreach (var p in Segments(WheelJson(w))) { var q = I(p["quantity"]); if (q == null || TryAgain(p)) continue; var k = $"{w.Id}/{S(p["id"])}"; inventory[k] = q; if (q <= cfg.LowStock) low[k] = q; }
        var spent = await _db.WheelExtraSpins.Where(e => e.FamilyId == familyId).SumAsync(e => (int?)e.Points, ct) ?? 0;
        return new JsonObject { ["familyId"] = familyId.ToString(), ["totalSpins"] = spins.Count, ["uniqueParticipants"] = spins.Select(s => s.UserId).Distinct().Count(), ["freeSpins"] = spins.Count(s => s.SpinType != "points"), ["pointsSpins"] = spins.Count(s => s.SpinType == "points"), ["pointsSpent"] = spent,
            ["byPrize"] = new JsonObject(byPrize.Select(kv => KeyValuePair.Create(kv.Key, (JsonNode?)kv.Value))), ["byCampaign"] = new JsonObject(spins.Where(x => x.CampaignId != null).GroupBy(x => x.CampaignId!.Value.ToString()).Select(g => KeyValuePair.Create(g.Key, (JsonNode?)g.Count()))), ["redemptions"] = new JsonObject(reds.Select(kv => KeyValuePair.Create(kv.Key, (JsonNode?)kv.Value))), ["lowStock"] = low, ["inventory"] = inventory };
    }

    public async Task<JsonArray> Audit(Guid familyId, CancellationToken ct)
    {
        await Perm("view_history", familyId, ct);
        var list = await _db.WheelAudits.Where(a => a.FamilyId == familyId).OrderByDescending(a => a.CreatedAt).Take(500).ToListAsync(ct);
        return new JsonArray(list.Select(a => (JsonNode)new JsonObject { ["id"] = a.Id.ToString(), ["at"] = Iso(a.CreatedAt), ["actorId"] = a.ActorId.ToString(), ["familyId"] = a.FamilyId.ToString(), ["action"] = a.Action, ["target"] = a.Target, ["detail"] = a.Detail }).ToArray());
    }

    public async Task<JsonArray> PointsTransactions(Guid familyId, CancellationToken ct)
    {
        await Perm("view_history", familyId, ct);
        var list = await _db.WheelExtraSpins.Where(e => e.FamilyId == familyId).OrderByDescending(e => e.At).Take(1000).ToListAsync(ct);
        return new JsonArray(list.Select(e => (JsonNode)ExtraJson(e)).ToArray());
    }
}
