using System.Collections.Concurrent;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Features;

namespace Saleeb.Application.Modules.Wheel;

internal sealed record WheelCfg(Guid FamilyId, bool Enabled, bool RegEnabled, int RegPerDay, string Reset, bool PtsEnabled, int PtsCost, int PtsMaxPerDay, bool PtsRegular, int LowStock, JsonObject Raw, bool HotEnabled = true, int HotPerDay = 1, bool PtsHot = true)
{
    /// <summary>The same config seen through one mode: a Hot Campaign uses the family's hot limits and its own price per extra spin.</summary>
    public WheelCfg For(WheelCtx c) => c.Mode == "hot" ? this with { RegEnabled = HotEnabled, RegPerDay = HotPerDay, PtsRegular = PtsHot, PtsCost = c.Hot?.ExtraSpinCost ?? PtsCost } : this;
}

internal sealed record WheelAllow(int FreeTotal, int FreeLeft, int ExtraLeft, DateTime? NextFreeAt, int BoughtInWindow)
{
    public int Total => FreeLeft + ExtraLeft;
    public bool CanSpin => Total > 0;
}

internal sealed record WheelCtx(LuckyWheelDoc? Doc, JsonObject Wheel, Guid FamilyId, string Mode = "regular", HotAccess? Hot = null)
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

/// <summary>Shared guards, wheel/prize JSON rules and family config handling for the Wheel module.</summary>
public sealed class WheelSupport
{
    private const string P = "lucky_wheel.";
    private static readonly ConcurrentDictionary<Guid, SemaphoreSlim> Locks = new();
    private static readonly TimeZoneInfo Cairo = FindCairo();

    private readonly IWheelDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;
    private readonly HotCampaignOperations _hot;

    public WheelSupport(IWheelDbContext db, IAccessService a, IClock clock, HotCampaignOperations hot)
    {
        _db = db;
        _a = a;
        _clock = clock;
        _hot = hot;
    }

    public IWheelDbContext Db => _db;
    public IAccessService Access => _a;
    public IClock Clock => _clock;

    private static TimeZoneInfo FindCairo()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); }
        catch { return TimeZoneInfo.CreateCustomTimeZone("cairo", TimeSpan.FromHours(2), "Cairo", "Cairo"); }
    }

    // ------------------------------------------------------------------ json helpers
    internal static JsonObject Obj(string json) { try { return JsonNode.Parse(json) as JsonObject ?? new JsonObject(); } catch (JsonException) { return new JsonObject(); } }
    internal static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    internal static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    internal static double D(JsonNode? n, double d) => n is JsonValue v ? (v.TryGetValue<double>(out var x) ? x : v.TryGetValue<int>(out var i) ? i : d) : d;
    internal static int? I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var x) ? (int)x : null) : null;
    internal static string Iso(DateTime d) => DateTime.SpecifyKind(d, DateTimeKind.Utc).ToString("O");
    internal static DateTime CairoWall(DateTime utc) => TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(utc, DateTimeKind.Utc), Cairo);
    internal static DateTime StartOfCairoDayUtc(DateTime utc) { var w = CairoWall(utc).Date; return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Cairo); }
    internal static DateTime StartOfNextCairoDayUtc(DateTime utc) { var w = CairoWall(utc).Date.AddDays(1); return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Cairo); }
    internal static DateTime? Day(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) && DateTime.TryParse(s, null, System.Globalization.DateTimeStyles.None, out var d) ? d.Date : null;

    internal async Task Perm(string action, Guid familyId, CancellationToken ct)
    {
        if (!await _a.CanPermitAsync(P + action, familyId, ct)) throw ApiException.Forbidden($"Missing permission '{P}{action}'.");
    }
    internal Task<bool> Can(string action, Guid familyId, CancellationToken ct) => _a.CanPermitAsync(P + action, familyId, ct);

    internal async Task<Guid?> GradeOfUser(Guid userId, CancellationToken ct) =>
        await (from ga in _db.GroupAssignments where ga.UserId == userId && ga.To == null join g in _db.Groups on ga.GroupId equals g.Id select (Guid?)g.StageId).FirstOrDefaultAsync(ct);

    internal async Task Audit(Guid familyId, string action, string target = "", string detail = "")
    {
        _db.WheelAudits.Add(new WheelAuditRec { ActorId = _a.UserId, FamilyId = familyId, Action = action, Target = target, Detail = detail, CreatedBy = _a.UserId });
        await _db.SaveChangesAsync();
    }

    internal static JsonObject WheelJson(LuckyWheelDoc d)
    {
        var o = Obj(d.Json);
        o["id"] = d.Id.ToString();
        o["familyId"] = d.FamilyId.ToString();
        o["published"] = d.Published;
        o["archived"] = d.Archived;
        return o;
    }
    internal static JsonArray Prizes(JsonObject w) => w["prizes"] as JsonArray ?? new JsonArray();
    internal static bool IsLive(JsonObject w, bool published, bool archived) => B(w["enabled"], true) && published && !archived;

    // prize rules (port of WheelPrize)
    private static bool InStock(JsonObject p) { var q = I(p["quantity"]); return q == null || q > 0; }
    private static bool Expired(JsonObject p, DateTime nowWall) { var e = Day(p["expiresAt"]); return e != null && nowWall > e.Value.AddDays(1); }
    private static bool Winnable(JsonObject p, DateTime nowWall) { var w = D(p["weight"], 1); return B(p["enabled"], true) && w > 0 && double.IsFinite(w) && InStock(p) && !Expired(p, nowWall); }
    internal static bool TryAgain(JsonObject p) => S(p["category"]) == "none";
    internal static bool AutoCredit(JsonObject p) => S(p["category"]) is "points" or "stafro";
    internal static List<JsonObject> Segments(JsonObject w) => Prizes(w).OfType<JsonObject>().Where(p => B(p["enabled"], true)).ToList();

    internal static (JsonObject prize, int index, bool fallback)? Draw(JsonObject w, DateTime nowWall)
    {
        var seg = Segments(w);
        var cand = Enumerable.Range(0, seg.Count).Where(i => Winnable(seg[i], nowWall)).ToList();
        if (cand.Count == 0) { var i = seg.FindIndex(TryAgain); return i < 0 ? null : (seg[i], i, true); }
        var total = cand.Sum(i => D(seg[i]["weight"], 1));
        var r = Random.Shared.NextDouble() * total;
        foreach (var i in cand) { r -= D(seg[i]["weight"], 1); if (r < 0) return (seg[i], i, false); }
        var last = cand[^1];
        return (seg[last], last, false);
    }

    internal sealed record Elig(bool Ok, string? Reason, JsonObject? Args, DateTime? NextAt, int? Remaining);

    /// <summary>Audience + dates + minimum points + prizes. The per-day limits are the FAMILY's (see allowance), so the wheel's own spin limits are ignored (same as the app's "relaxed" wheel).</summary>
    internal static Elig Eligible(JsonObject w, bool published, bool archived, Guid userId, Guid? gradeId, Guid familyId, int points, DateTime nowUtc, bool featureOn)
    {
        var now = CairoWall(nowUtc);
        var today = now.Date;
        if (!featureOn || !IsLive(w, published, archived)) return new(false, "wheel.err.disabled", null, null, null);
        var start = Day(w["start"]);
        var end = Day(w["end"]);
        if (start != null && today < start) return new(false, "wheel.err.notStarted", new JsonObject { ["date"] = start.Value.ToString("yyyy-MM-dd") }, null, null);
        if (end != null && today > end) return new(false, "wheel.err.ended", null, null, null);
        var r = w["rules"] as JsonObject ?? new JsonObject();
        var users = (r["userIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new();
        var grades = (r["gradeIds"] as JsonArray)?.Select(x => S(x)).ToList() ?? new();
        if (users.Count > 0 && !users.Contains(userId.ToString())) return new(false, "wheel.err.user", null, null, null);
        if (grades.Count > 0 && (gradeId == null || !grades.Contains(gradeId.ToString()!))) return new(false, "wheel.err.grade", null, null, null);
        var min = I(r["minPoints"]) ?? 0;
        if (points < min) return new(false, "wheel.err.minPoints", new JsonObject { ["n"] = min }, null, null);
        if (!Prizes(w).OfType<JsonObject>().Any(p => B(p["enabled"], true) && (Winnable(p, now) || TryAgain(p)))) return new(false, "wheel.err.noPrizes", null, null, null);
        return new(true, null, null, null, null);
    }

    // ------------------------------------------------------------------ family config
    internal async Task<WheelCfg> LoadCfg(Guid familyId, CancellationToken ct)
    {
        var row = await _db.FamilyWheelCfgs.FirstOrDefaultAsync(c => c.FamilyId == familyId, ct);
        var o = row == null ? new JsonObject() : Obj(row.Json);
        var reg = o["regular"] as JsonObject ?? new JsonObject();
        var pts = o["points"] as JsonObject ?? new JsonObject();
        var raw = new JsonObject
        {
            ["familyId"] = familyId.ToString(),
            ["enabled"] = B(o["enabled"], true),
            ["regular"] = new JsonObject { ["enabled"] = B(reg["enabled"], true), ["freePerDay"] = Math.Clamp(I(reg["freePerDay"]) ?? 1, 0, 1000) },
            ["hot"] = new JsonObject { ["enabled"] = B((o["hot"] as JsonObject)?["enabled"], true), ["freePerDay"] = Math.Clamp(I((o["hot"] as JsonObject)?["freePerDay"]) ?? 1, 0, 1000) },
            ["reset"] = S(o["reset"]) == "rolling24h" ? "rolling24h" : "calendarDay",
            ["points"] = new JsonObject { ["enabled"] = B(pts["enabled"], false), ["pointsPerSpin"] = Math.Clamp(I(pts["pointsPerSpin"]) ?? 10, 1, 1000000), ["maxExtraPerDay"] = Math.Clamp(I(pts["maxExtraPerDay"]) ?? 3, 0, 1000), ["allowRegular"] = B(pts["allowRegular"], true), ["allowHot"] = B(pts["allowHot"], true) },
            ["lowStockThreshold"] = Math.Clamp(I(o["lowStockThreshold"]) ?? 3, 0, 100000),
            ["titleAr"] = S(o["titleAr"]),
            ["titleEn"] = S(o["titleEn"]),
        };
        var p2 = (JsonObject)raw["points"]!;
        var r2 = (JsonObject)raw["regular"]!;
        var h2 = (JsonObject)raw["hot"]!;
        return new WheelCfg(familyId, B(raw["enabled"], true), B(r2["enabled"], true), I(r2["freePerDay"]) ?? 1, S(raw["reset"]), B(p2["enabled"], false), I(p2["pointsPerSpin"]) ?? 10, I(p2["maxExtraPerDay"]) ?? 3, B(p2["allowRegular"], true), I(raw["lowStockThreshold"]) ?? 3, raw, B(h2["enabled"], true), I(h2["freePerDay"]) ?? 1, B(p2["allowHot"], true));
    }

    internal static WheelCfg ParseCfg(Guid familyId, JsonObject body)
    {
        var o = body;
        var reg = o["regular"] as JsonObject ?? new JsonObject();
        var pts = o["points"] as JsonObject ?? new JsonObject();
        var hot = o["hot"] as JsonObject ?? new JsonObject();
        var raw = new JsonObject
        {
            ["familyId"] = familyId.ToString(),
            ["enabled"] = B(o["enabled"], true),
            ["regular"] = new JsonObject { ["enabled"] = B(reg["enabled"], true), ["freePerDay"] = Math.Clamp(I(reg["freePerDay"]) ?? 1, 0, 1000) },
            ["hot"] = new JsonObject { ["enabled"] = B(hot["enabled"], true), ["freePerDay"] = Math.Clamp(I(hot["freePerDay"]) ?? 1, 0, 1000) },
            ["reset"] = S(o["reset"]) == "rolling24h" ? "rolling24h" : "calendarDay",
            ["points"] = new JsonObject { ["enabled"] = B(pts["enabled"], false), ["pointsPerSpin"] = Math.Clamp(I(pts["pointsPerSpin"]) ?? 10, 1, 1000000), ["maxExtraPerDay"] = Math.Clamp(I(pts["maxExtraPerDay"]) ?? 3, 0, 1000), ["allowRegular"] = B(pts["allowRegular"], true), ["allowHot"] = B(pts["allowHot"], true) },
            ["lowStockThreshold"] = Math.Clamp(I(o["lowStockThreshold"]) ?? 3, 0, 100000),
            ["titleAr"] = S(o["titleAr"]),
            ["titleEn"] = S(o["titleEn"]),
        };
        var p2 = (JsonObject)raw["points"]!;
        var r2 = (JsonObject)raw["regular"]!;
        var h2 = (JsonObject)raw["hot"]!;
        return new WheelCfg(familyId, B(raw["enabled"], true), B(r2["enabled"], true), I(r2["freePerDay"]) ?? 1, S(raw["reset"]), B(p2["enabled"], false), I(p2["pointsPerSpin"]) ?? 10, I(p2["maxExtraPerDay"]) ?? 3, B(p2["allowRegular"], true), I(raw["lowStockThreshold"]) ?? 3, raw, B(h2["enabled"], true), I(h2["freePerDay"]) ?? 1, B(p2["allowHot"], true));
    }

    internal static DateTime WindowStart(string reset, DateTime nowUtc) => reset == "calendarDay" ? StartOfCairoDayUtc(nowUtc) : nowUtc.AddHours(-24);

    internal static WheelAllow Allowance(WheelCfg cfg, IEnumerable<DateTime> freeTimes, IEnumerable<DateTime> purchaseTimes, int unusedExtras, DateTime now)
    {
        var start = WindowStart(cfg.Reset, now);
        var used = freeTimes.Where(t => t >= start && t <= now).OrderBy(t => t).ToList();
        int left = Math.Max(0, cfg.RegPerDay - used.Count);
        DateTime? next = null;
        if (cfg.RegPerDay <= 0) left = 0;
        else if (left == 0) next = cfg.Reset == "calendarDay" ? StartOfNextCairoDayUtc(now) : used[used.Count - cfg.RegPerDay].AddHours(24);
        return new(cfg.RegPerDay, left, Math.Max(0, unusedExtras), next, purchaseTimes.Count(t => t >= start && t <= now));
    }

    internal static string? PurchaseBlock(WheelCfg cfg, int balance, int bought)
    {
        if (!(cfg.PtsEnabled && cfg.PtsRegular)) return "lw.err.pointsOff";
        if (cfg.PtsCost <= 0) return "lw.err.badCost";
        if (bought >= cfg.PtsMaxPerDay) return "lw.err.extraCap";
        if (balance < cfg.PtsCost) return "lw.err.noPoints";
        return null;
    }

    internal async Task<bool> FeatureOn(CancellationToken ct)
    {
        var s = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct);
        return s == null || B(Obj(s.Json)["enabled"], true);
    }

    // json builders
    internal static JsonObject SpinJson(WheelSpinRec s) => new()
    {
        ["id"] = s.Id.ToString(),
        ["wheelId"] = (s.CampaignId == null ? "" : "hot:") + s.WheelId,
        ["userId"] = s.UserId.ToString(),
        ["prizeId"] = s.PrizeId,
        ["prizeNameAr"] = s.PrizeNameAr,
        ["prizeNameEn"] = s.PrizeNameEn,
        ["category"] = s.Category,
        ["value"] = s.Value,
        ["at"] = Iso(s.At),
        ["gradeId"] = s.GradeId?.ToString(),
        ["familyId"] = s.FamilyId.ToString(),
        ["collected"] = s.Collected,
        ["key"] = s.IdemKey,
        ["campaignId"] = s.CampaignId?.ToString(),
        ["spinType"] = s.SpinType,
    };
    internal static JsonObject ExtraJson(WheelExtraSpinRec e) => new()
    {
        ["id"] = e.Id.ToString(),
        ["key"] = e.IdemKey,
        ["userId"] = e.UserId.ToString(),
        ["familyId"] = e.FamilyId.ToString(),
        ["wheelId"] = (e.CampaignId == null ? "" : "hot:") + e.WheelId,
        ["campaignId"] = e.CampaignId?.ToString(),
        ["mode"] = e.CampaignId == null ? "regular" : "hot",
        ["points"] = e.Points,
        ["spins"] = 1,
        ["at"] = Iso(e.At),
        ["status"] = e.Status,
        ["usedBySpinId"] = e.UsedBySpinId?.ToString(),
    };
    internal static string RedStatus(PrizeRedemptionRec r, DateTime now) => (r.Status is "pending" or "approved") && r.ExpiresAt != null && now >= r.ExpiresAt ? "expired" : r.Status;
    internal static JsonObject RedJson(PrizeRedemptionRec r, DateTime now) => new()
    {
        ["id"] = r.Id.ToString(),
        ["spinId"] = r.SpinId.ToString(),
        ["userId"] = r.UserId.ToString(),
        ["familyId"] = r.FamilyId.ToString(),
        ["wheelId"] = (r.CampaignId == null ? "" : "hot:") + r.WheelId,
        ["campaignId"] = r.CampaignId?.ToString(),
        ["prizeId"] = r.PrizeId,
        ["prizeNameAr"] = r.PrizeNameAr,
        ["prizeNameEn"] = r.PrizeNameEn,
        ["createdAt"] = Iso(r.CreatedAt),
        ["status"] = RedStatus(r, now),
        ["updatedAt"] = r.StatusAt == null ? null : Iso(r.StatusAt.Value),
        ["updatedBy"] = r.StatusBy?.ToString(),
        ["note"] = r.Note,
        ["expiresAt"] = r.ExpiresAt == null ? null : Iso(r.ExpiresAt.Value),
    };

    internal static bool TryWheelKey(string id, out Guid guid, out bool hot)
    {
        hot = id.StartsWith("hot:", StringComparison.Ordinal);
        return Guid.TryParse(hot ? id[4..] : id, out guid);
    }

    internal async Task<WheelCtx> Context(string wheelId, CancellationToken ct)
    {
        if (!TryWheelKey(wheelId, out var key, out var isHot)) throw ApiException.NotFound("Wheel");
        if (isHot)
        {
            var mineSpins = await _db.WheelSpins.Where(x => x.CampaignId == key && x.UserId == _a.UserId).ToListAsync(ct);
            var acc = await _hot.AccessAsync(key, mineSpins, ct);
            return new WheelCtx(null, acc.Wheel, acc.Item.FamilyId, "hot", acc);
        }
        var d = await _db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == key, ct) ?? throw ApiException.NotFound("Wheel");
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) { if (!s.FamilyIds.Contains(d.FamilyId)) throw ApiException.NotFound("Wheel"); }
        else if (!await Can("view", d.FamilyId, ct)) throw ApiException.Forbidden();
        return new WheelCtx(d, WheelJson(d), d.FamilyId);
    }

    internal async Task<WheelAllow> AllowanceOf(WheelCtx c, WheelCfg cfg, Guid userId, DateTime now, CancellationToken ct)
    {
        var free = await _db.WheelSpins.Where(x => x.WheelId == c.Key && x.UserId == userId && x.SpinType == "free").Select(x => x.At).ToListAsync(ct);
        var ex = await _db.WheelExtraSpins.Where(x => x.WheelId == c.Key && x.UserId == userId).Select(x => new { x.At, x.Status }).ToListAsync(ct);
        return Allowance(cfg, free, ex.Select(x => x.At), ex.Count(x => x.Status == "granted"), now);
    }

    internal async Task<List<Guid>> ViewableFamilies(string action, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var ids = s.IsAdmin ? await _db.Families.Select(f => f.Id).ToListAsync(ct) : s.FamilyIds.ToList();
        var ok = new List<Guid>();
        foreach (var f in ids) if (await Can(action, f, ct)) ok.Add(f);
        return ok;
    }

    internal static SemaphoreSlim LockOf(Guid user) => Locks.GetOrAdd(user, _ => new SemaphoreSlim(1, 1));

    internal static string DecrementStock(string json, string prizeId)
    {
        var j = Obj(json);
        foreach (var p in Prizes(j).OfType<JsonObject>()) if (S(p["id"]) == prizeId) p["quantity"] = Math.Max(0, (I(p["quantity"]) ?? 0) - 1);
        return j.ToJsonString();
    }

    internal static JsonObject Outcome(WheelSpinRec s, JsonObject prize, int index, int? remaining, bool fallback) => new()
    {
        ["spin"] = SpinJson(s),
        ["prize"] = JsonNode.Parse(prize.ToJsonString()),
        ["segmentIndex"] = index,
        ["remaining"] = remaining,
        ["fallback"] = fallback,
    };

    internal static string Canon(JsonNode? n) => n == null ? "null" : n.ToJsonString();

    /// <summary>The granular actions a save needs, found by comparing with what is stored (same rules the app used).</summary>
    internal static HashSet<string> Needed(JsonObject? old, JsonObject w)
    {
        var need = new HashSet<string>();
        if (old == null) { need.Add("manage_settings"); if (Prizes(w).Count > 0) need.Add("add_prize"); return need; }
        var o = Prizes(old).OfType<JsonObject>().ToDictionary(p => S(p["id"]));
        var n = Prizes(w).OfType<JsonObject>().ToDictionary(p => S(p["id"]), p => p);
        if (n.Keys.Any(k => !o.ContainsKey(k))) need.Add("add_prize");
        if (o.Keys.Any(k => !n.ContainsKey(k))) need.Add("delete_prize");
        foreach (var k in n.Keys.Where(o.ContainsKey))
        {
            if (Canon(o[k]["weight"]) != Canon(n[k]["weight"])) need.Add("edit_probabilities");
            if (Canon(o[k]["quantity"]) != Canon(n[k]["quantity"])) need.Add("manage_inventory");
            var a = (JsonObject)JsonNode.Parse(o[k].ToJsonString())!;
            var b = (JsonObject)JsonNode.Parse(n[k].ToJsonString())!;
            foreach (var x in new[] { "weight", "quantity" }) { a.Remove(x); b.Remove(x); }
            if (a.ToJsonString() != b.ToJsonString()) need.Add("edit_prize");
        }
        if (Canon(old["style"]) + Canon(old["seasonSkins"]) != Canon(w["style"]) + Canon(w["seasonSkins"])) need.Add("manage_appearance");
        string Rest(JsonObject x)
        {
            var c = (JsonObject)JsonNode.Parse(x.ToJsonString())!;
            foreach (var k in new[] { "prizes", "style", "seasonSkins", "id", "familyId", "archived" }) c.Remove(k);
            return c.ToJsonString();
        }
        if (Rest(old) != Rest(w)) need.Add("manage_settings");
        return need;
    }
}
