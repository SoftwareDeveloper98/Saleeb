using System.Text.Json.Nodes;

namespace Saleeb.Application.Features;

/// <summary>One run of a campaign: [Start, End) in UTC.</summary>
public readonly record struct HotWindow(DateTime Start, DateTime End)
{
    public bool Contains(DateTime now) => now >= Start && now < End;
    public bool Overlaps(HotWindow o) => Start < o.End && o.Start < End;
}

/// <summary>Pure scheduling / state rules of Hot Campaigns (port of the app's HotCampaignEngine). No I/O and no clock: every function takes <c>now</c>.</summary>
public static class HotEngine
{
    private const int SearchDays = 400;
    public static readonly TimeSpan MaxDuration = TimeSpan.FromDays(30);
    public static readonly TimeSpan NormalLinger = TimeSpan.FromMinutes(30);

    // ---- json helpers (the campaign document keeps the app's exact shape)
    public static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    public static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    public static int? I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var x) ? (int)x : null) : null;
    public static DateTime? Dt(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) && DateTime.TryParse(s, null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var d) ? DateTime.SpecifyKind(d, DateTimeKind.Utc) : null;
    public static string Iso(DateTime d) => DateTime.SpecifyKind(d, DateTimeKind.Utc).ToString("O");
    private static List<string> Ls(JsonNode? n) => (n as JsonArray)?.Select(x => S(x)).ToList() ?? new();
    private static JsonObject O(JsonNode? n) => n as JsonObject ?? new JsonObject();

    public static TimeSpan DurationOf(JsonNode? d) { var o = O(d); var v = I(o["value"]) ?? 0; return S(o["unit"]) == "hours" ? TimeSpan.FromHours(v) : TimeSpan.FromMinutes(v); }
    public static bool DurationValid(JsonNode? d) { var v = I(O(d)["value"]) ?? 0; return v > 0 && DurationOf(d) <= MaxDuration; }
    public static bool IsRecurring(JsonObject c) => S(O(O(c["schedule"])["recurrence"])["kind"], "none") != "none";
    public static bool RecPaused(JsonObject c) => B(O(O(c["schedule"])["recurrence"])["paused"], false);

    public static TimeSpan RunLength(JsonObject c)
    {
        var s = O(c["schedule"]);
        if (IsRecurring(c) || B(s["useDuration"], true)) return DurationOf(s["duration"]);
        var st = Dt(s["startAt"]); var en = Dt(s["endAt"]);
        return st != null && en != null ? en.Value - st.Value : DurationOf(s["duration"]);
    }

    private static TimeZoneInfo Zone(string? id)
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById(id == "UTC" ? "UTC" : "Africa/Cairo"); } catch { return TimeZoneInfo.Utc; }
    }

    /// <summary>The instant of a wall time in the zone. A repeated wall time resolves to its first occurrence; a skipped one is read with the standard offset.</summary>
    private static DateTime ToUtc(TimeZoneInfo z, DateTime wall)
    {
        var w = DateTime.SpecifyKind(wall, DateTimeKind.Unspecified);
        if (z.IsInvalidTime(w)) return DateTime.SpecifyKind(w - z.BaseUtcOffset, DateTimeKind.Utc);
        if (z.IsAmbiguousTime(w)) return DateTime.SpecifyKind(w - z.GetAmbiguousTimeOffsets(w).Max(), DateTimeKind.Utc);
        return TimeZoneInfo.ConvertTimeToUtc(w, z);
    }

    public static (int h, int m)? ParseTime(string t)
    {
        var p = t.Split(':'); if (p.Length != 2 || !int.TryParse(p[0], out var h) || !int.TryParse(p[1], out var m) || h < 0 || h > 23 || m < 0 || m > 59) return null; return (h, m);
    }

    private static string Ymd(DateTime d) => d.ToString("yyyy-MM-dd");
    private static int DartWeekday(DateTime d) => ((int)d.DayOfWeek + 6) % 7 + 1; // Monday = 1 ... Sunday = 7

    private static bool DayMatches(JsonObject r, DateTime day)
    {
        var key = Ymd(day);
        if (Ls(r["skipDates"]).Contains(key)) return false;
        var from = S(r["from"]); var to = S(r["to"]);
        if (from.Length > 0 && string.CompareOrdinal(key, from) < 0) return false;
        if (to.Length > 0 && string.CompareOrdinal(key, to) > 0) return false;
        return S(r["kind"], "none") switch
        {
            "daily" => true,
            "weekdays" => (r["weekdays"] as JsonArray)?.Any(x => I(x) == DartWeekday(day)) ?? false,
            "dates" => Ls(r["dates"]).Contains(key),
            _ => false,
        };
    }

    /// <summary>Every run whose [start, end) intersects [from, to), in order.</summary>
    public static List<HotWindow> Windows(JsonObject c, DateTime from, DateTime to)
    {
        var res = new List<HotWindow>(); var s = O(c["schedule"]); var len = RunLength(c);
        if (len <= TimeSpan.Zero) return res;
        var f = from.ToUniversalTime(); var t = to.ToUniversalTime();
        if (!IsRecurring(c))
        {
            var start = Dt(s["startAt"]); if (start == null) return res;
            var w = new HotWindow(start.Value, start.Value + len); if (w.End > f && w.Start < t) res.Add(w); return res;
        }
        var z = Zone(S(s["zone"]));
        var rec = O(s["recurrence"]);
        var times = Ls(rec["times"]).Select(ParseTime).Where(x => x != null).Select(x => x!.Value).OrderBy(x => x.h * 60 + x.m).ToList();
        if (times.Count == 0) return res;
        var back = TimeSpan.FromDays(Math.Floor(len.TotalDays) + 1);
        var day = TimeZoneInfo.ConvertTimeFromUtc(f - back, z).Date;
        var lastDay = TimeZoneInfo.ConvertTimeFromUtc(t, z).Date;
        while (day <= lastDay)
        {
            if (DayMatches(rec, day))
                foreach (var tm in times)
                {
                    var start = ToUtc(z, day.AddHours(tm.h).AddMinutes(tm.m)); var w = new HotWindow(start, start + len);
                    if (w.End > f && w.Start < t) res.Add(w);
                }
            day = day.AddDays(1);
        }
        return res.OrderBy(w => w.Start).ToList();
    }

    public static HotWindow? Current(JsonObject c, DateTime now)
    {
        var n = now.ToUniversalTime(); HotWindow? best = null;
        foreach (var w in Windows(c, n, n.AddSeconds(1))) if (w.Contains(n) && (best == null || w.Start > best.Value.Start)) best = w;
        return best;
    }

    public static HotWindow? Next(JsonObject c, DateTime now)
    {
        var n = now.ToUniversalTime();
        if (!IsRecurring(c)) { var st = Dt(O(c["schedule"])["startAt"]); if (st == null || st <= n) return null; return Windows(c, n, st.Value.AddSeconds(1)).Cast<HotWindow?>().FirstOrDefault(); }
        var from = n;
        for (var i = 0; i < 1 + SearchDays / 30; i++)
        {
            var to = from.AddDays(30);
            foreach (var w in Windows(c, from, to)) if (w.Start > n) return w;
            from = to;
        }
        return null;
    }

    public static HotWindow? LastEnded(JsonObject c, DateTime now, int lookbackDays = 60)
    {
        var n = now.ToUniversalTime(); HotWindow? best = null;
        foreach (var w in Windows(c, n.AddDays(-lookbackDays), n)) if (w.End <= n && (best == null || w.End > best.Value.End)) best = w;
        return best;
    }

    public static string Phase(JsonObject c, DateTime now)
    {
        var lc = S(c["lifecycle"], "draft");
        if (lc == "archived") return "archived";
        if (lc == "draft") return "draft";
        if (!B(c["enabled"], true)) return "disabled";
        if (lc == "paused" || RecPaused(c)) return "paused";
        if (Current(c, now) != null) return "active";
        if (Next(c, now) != null) return "scheduled";
        return "ended";
    }

    public sealed record View(JsonObject Campaign, string Phase, HotWindow? Window, DateTime ServerTime)
    {
        public bool IsActive => Phase == "active";
        public JsonObject ToJson() => new() { ["campaign"] = Campaign.DeepClone(), ["phase"] = Phase, ["window"] = Window == null ? null : new JsonObject { ["start"] = Iso(Window.Value.Start), ["end"] = Iso(Window.Value.End) }, ["serverTime"] = Iso(ServerTime) };
    }

    public static View MakeView(JsonObject c, DateTime now)
    {
        var p = Phase(c, now);
        var w = p switch { "active" => Current(c, now), "scheduled" or "paused" => Next(c, now), _ => null };
        return new View(c, p, w, now.ToUniversalTime());
    }

    public static DateTime? NextBoundary(JsonObject c, DateTime now) { var v = MakeView(c, now); return v.Phase switch { "active" => v.Window?.End, "scheduled" => v.Window?.Start, _ => null }; }

    /// <summary>Highest priority wins among the active ones; then the one that ends soonest; then lowest id.</summary>
    public static View? Best(IEnumerable<View> views)
    {
        var active = views.Where(v => v.IsActive && v.Window != null).ToList(); if (active.Count == 0) return null;
        return active.OrderByDescending(v => I(v.Campaign["priority"]) ?? 0).ThenBy(v => v.Window!.Value.End).ThenBy(v => S(v.Campaign["id"]), StringComparer.Ordinal).First();
    }

    public static DateTime? LingerUntil(JsonObject c, DateTime now)
    {
        if (S(O(c["appearance"])["endBehavior"]) != "normal" || S(c["lifecycle"]) != "published" || !B(c["enabled"], true)) return null;
        var last = LastEnded(c, now, 1); if (last == null || Current(c, now) != null) return null;
        var until = last.Value.End + NormalLinger; return until > now ? until : null;
    }

    public static View? Teaser(IEnumerable<View> views)
    {
        var l = views.Where(v => v.Phase == "scheduled" && v.Window != null && B(O(v.Campaign["appearance"])["showTeaser"], true)).ToList();
        return l.Count == 0 ? null : l.OrderBy(v => v.Window!.Value.Start).First();
    }

    /// <summary>Validation error keys (hot.v.*). Empty = valid. <paramref name="baseValid"/>: null = base wheel missing, else whether its weights are valid.</summary>
    public static List<string> Validate(JsonObject c, Guid? familyOfBase, bool? baseValid, bool ownPrizesValid)
    {
        var e = new List<string>(); var s = O(c["schedule"]); var rec = O(s["recurrence"]); var recurring = IsRecurring(c);
        var own = S(O(c["prizes"])["source"]) == "campaign";
        if (S(c["nameAr"]).Trim().Length == 0 && S(c["nameEn"]).Trim().Length == 0) e.Add("hot.v.name");
        if (S(c["familyId"]).Length == 0) e.Add("lw.v.family");
        if (!own && familyOfBase != null && Guid.TryParse(S(c["familyId"]), out var fam) && familyOfBase != fam) e.Add("lw.v.baseFamily");
        var z = S(s["zone"], "Africa/Cairo"); if (z is not ("Africa/Cairo" or "UTC")) e.Add("hot.v.zone");
        var needsDuration = recurring || B(s["useDuration"], true);
        if (needsDuration && !DurationValid(s["duration"])) e.Add("hot.v.duration");
        var startAt = Dt(s["startAt"]); var endAt = Dt(s["endAt"]);
        if (!recurring)
        {
            if (startAt == null) e.Add("hot.v.start");
            else if (!B(s["useDuration"], true))
            {
                if (endAt == null) e.Add("hot.v.endMissing");
                else if (endAt <= startAt) e.Add("hot.v.endBeforeStart");
                else if (endAt - startAt > MaxDuration) e.Add("hot.v.duration");
            }
        }
        else
        {
            var timesRaw = Ls(rec["times"]); var times = timesRaw.Select(ParseTime).ToList(); var kind = S(rec["kind"]);
            if (timesRaw.Count == 0) e.Add("hot.v.times");
            if (times.Any(t => t == null)) e.Add("hot.v.timeFormat");
            if (kind == "weekdays" && ((rec["weekdays"] as JsonArray)?.Count ?? 0) == 0) e.Add("hot.v.weekdays");
            if (kind == "dates" && Ls(rec["dates"]).Count == 0) e.Add("hot.v.dates");
            if (S(rec["from"]).Length > 0 && S(rec["to"]).Length > 0 && string.CompareOrdinal(S(rec["from"]), S(rec["to"])) > 0) e.Add("hot.v.recRange");
            if (DurationValid(s["duration"]) && times.Count > 0 && times.All(t => t != null))
            {
                var mins = times.Select(t => t!.Value.h * 60 + t.Value.m).OrderBy(x => x).ToList(); var run = (int)DurationOf(s["duration"]).TotalMinutes; var bad = false;
                for (var i = 1; i < mins.Count; i++) if (mins[i] - mins[i - 1] < run) bad = true;
                if (kind == "daily") { if (1440 - mins[^1] + mins[0] < run) bad = true; } else if (run > 1440) bad = true;
                if (bad) e.Add("hot.v.overlap");
            }
        }
        var el = O(c["eligibility"]); var spinsAllowed = (I(el["spinsPerRun"]) ?? 1) + (I(el["extraSpins"]) ?? 0);
        if (spinsAllowed < 1 || (I(el["spinsPerRun"]) ?? 1) < 0 || (I(el["extraSpins"]) ?? 0) < 0) e.Add("hot.v.spins");
        var maxWins = I(el["maxWinsPerUser"]);
        if ((I(el["minPoints"]) ?? 0) < 0 || (I(el["cooldownMinutes"]) ?? 0) < 0 || (maxWins != null && maxWins < 1)) e.Add("hot.v.limits");
        if (own) { if (!ownPrizesValid) e.Add("hot.v.prizes"); }
        else if (baseValid == null) e.Add("hot.v.baseWheel");
        else if (baseValid == false) e.Add("hot.v.prizes");
        if (S(O(c["appearance"])["badgeText"]).Length > 12) e.Add("hot.v.badge");
        foreach (var n in (c["notifications"] as JsonArray)?.OfType<JsonObject>() ?? Enumerable.Empty<JsonObject>())
        {
            if (!B(n["enabled"], true)) continue;
            if (S(n["titleAr"]).Trim().Length == 0 && S(n["titleEn"]).Trim().Length == 0) e.Add("hot.v.notifText");
            var ev = S(n["event"]); if ((ev is "beforeStart" or "beforeEnd") && (I(n["offsetMinutes"]) ?? 0) <= 0) e.Add("hot.v.notifOffset");
        }
        return e.Distinct().ToList();
    }

    public static bool Everyone(JsonObject c) { var a = O(c["audience"]); return Ls(a["gradeIds"]).Count == 0 && Ls(a["familyIds"]).Count == 0 && Ls(a["userIds"]).Count == 0; }
    public static bool Includes(JsonObject c, string userId, string? gradeId)
    {
        var a = O(c["audience"]); if (Ls(a["excludeUserIds"]).Contains(userId)) return false; if (Everyone(c)) return true;
        return Ls(a["userIds"]).Contains(userId) || (gradeId != null && Ls(a["gradeIds"]).Contains(gradeId));
    }

    /// <summary>Two campaigns of the SAME family with the same priority, overlapping audience and overlapping runs within the horizon conflict (the manager must set different priorities).</summary>
    public static bool Conflicts(JsonObject a, JsonObject b, DateTime now, int horizonDays = 14)
    {
        if (S(a["id"]) == S(b["id"]) || S(a["familyId"]) != S(b["familyId"]) || (I(a["priority"]) ?? 0) != (I(b["priority"]) ?? 0)) return false;
        if (!(Everyone(a) || Everyone(b) || Intersect(a, b))) return false;
        var end = now.AddDays(horizonDays); var wa = Windows(a, now, end);
        return Windows(b, now, end).Any(y => wa.Any(x => x.Overlaps(y)));
    }
    private static bool Intersect(JsonObject a, JsonObject b) { var x = O(a["audience"]); var y = O(b["audience"]); return Ls(x["gradeIds"]).Intersect(Ls(y["gradeIds"])).Any() || Ls(x["userIds"]).Intersect(Ls(y["userIds"])).Any(); }

    /// <summary>The wheel a campaign plays on, in the regular wheel's JSON shape (so the same draw/validation code runs).</summary>
    public static JsonObject EffectiveWheel(JsonObject c, JsonObject? baseWheel)
    {
        var el = O(c["eligibility"]); var own = S(O(c["prizes"])["source"]) == "campaign";
        string Pick(string a, string b) => S(c[a]).Length > 0 ? S(c[a]) : S(c[b]);
        var w = new JsonObject
        {
            ["id"] = "hot:" + S(c["id"]), ["familyId"] = S(c["familyId"]), ["nameAr"] = Pick("titleAr", "nameAr"), ["nameEn"] = Pick("titleEn", "nameEn"),
            ["descriptionAr"] = S(c["descriptionAr"]), ["descriptionEn"] = S(c["descriptionEn"]), ["enabled"] = true, ["published"] = true, ["archived"] = false,
            ["rules"] = new JsonObject { ["spinsPerStudent"] = (I(el["spinsPerRun"]) ?? 1) + (I(el["extraSpins"]) ?? 0), ["minPoints"] = I(el["minPoints"]) ?? 0 },
            ["style"] = baseWheel?["style"]?.DeepClone() ?? new JsonObject(), ["seasonSkins"] = baseWheel?["seasonSkins"]?.DeepClone() ?? new JsonObject(),
            ["prizes"] = own ? (O(c["prizes"])["prizes"] as JsonArray)?.DeepClone() ?? new JsonArray() : baseWheel?["prizes"]?.DeepClone() ?? new JsonArray(),
        };
        return w;
    }
}
