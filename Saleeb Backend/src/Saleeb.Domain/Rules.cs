namespace Saleeb.Domain;

// Pure business rules: no database, no framework.

public enum RankPeriod { Week, Month, All }
public readonly record struct PeriodRange(DateTime? From, DateTime? To);

public static class RankingEngine
{
    /// <summary>Week starts on <paramref name="weekStartDay"/> (default Saturday as in the Egyptian week); month = calendar month (UTC).</summary>
    public static PeriodRange Range(RankPeriod p, DateTime nowUtc, DayOfWeek weekStartDay = DayOfWeek.Saturday)
    {
        switch (p)
        {
            case RankPeriod.Week:
                var diff = ((int)nowUtc.DayOfWeek - (int)weekStartDay + 7) % 7;
                var start = nowUtc.Date.AddDays(-diff);
                return new PeriodRange(start, start.AddDays(7));
            case RankPeriod.Month:
                var m = new DateTime(nowUtc.Year, nowUtc.Month, 1, 0, 0, 0, DateTimeKind.Utc);
                return new PeriodRange(m, m.AddMonths(1));
            default: return new PeriodRange(null, null);
        }
    }
}


// ---------------------------------------------------------------- price quote (offers)
public static class PriceCalculator
{
    /// <summary>Best active offer wins. Result is rounded up so a discount never produces 0 for a positive price.</summary>
    public static int UnitPrice(int basePrice, IEnumerable<ShopOffer> offers, DateTime nowUtc)
    {
        var best = offers.Where(o => o.Published && !o.IsDeleted && o.StartsAt <= nowUtc && nowUtc < o.EndsAt).Select(o => o.DiscountPercent).DefaultIfEmpty(0).Max();
        if (best <= 0) return basePrice;
        var p = (int)Math.Ceiling(basePrice * (100 - best) / 100.0);
        return basePrice > 0 ? Math.Max(1, p) : 0;
    }
}

/// <summary>Stored attendance record statuses shared with the API/Flutter contract.</summary>
public static class AttendanceStatuses
{
    public const string Present = "present";
    public const string Late = "late";
    public const string Absent = "absent";
    public const string Excused = "excused";
    public static readonly string[] All = [Present, Late, Absent, Excused];
    public static bool IsValid(string? status) => status is Present or Late or Absent or Excused;
}

/// <summary>Stored attendance session statuses.</summary>
public static class AttendanceSessionStatuses
{
    public const string Open = "open";
    public const string Closed = "closed";
}

/// <summary>Attendance status from the scan time vs the session start and the family policy.</summary>
public static class AttendanceRules
{
    public static string StatusFor(DateTime sessionStartUtc, DateTime scanUtc, int lateAfterMinutes) => scanUtc > sessionStartUtc.AddMinutes(lateAfterMinutes) ? AttendanceStatuses.Late : AttendanceStatuses.Present;
    public static int PointsFor(string status, AttendancePolicy p) => status == AttendanceStatuses.Present ? p.PointsForPresent : status == AttendanceStatuses.Late ? p.PointsForLate : 0;
}

/// <summary>
/// Shop order life-cycle: pending → approved → ready → completed; pending/approved/ready may also end as rejected, cancelled or expired;
/// pending → completed directly and completed → refunded stay valid. Every ending that is not "completed" gives the money back and restocks.
/// </summary>
public static class OrderRules
{
    private static readonly Dictionary<string, string[]> Next = new()
    {
        ["pending"] = new[] { "approved", "completed", "rejected", "cancelled", "expired" },
        ["approved"] = new[] { "ready", "completed", "rejected", "cancelled", "expired" },
        ["ready"] = new[] { "completed", "cancelled", "expired" },
        ["completed"] = new[] { "refunded" },
    };
    public static bool CanTransition(string from, string to) => Next.TryGetValue(from, out var n) && n.Contains(to);
    public static bool ReturnsMoneyAndStock(string newStatus) => newStatus is "cancelled" or "refunded" or "rejected" or "expired";
    public static bool IsOpen(string status) => status is "pending" or "approved" or "ready";
}

/// <summary>The price a student pays for a product given every offer of the family (the best applicable one wins).</summary>
public static class OfferPricing
{
    public static bool Applies(ShopOffer o, ShopProduct p) => o.ProductId != null ? o.ProductId == p.Id : o.CategoryId != null && o.CategoryId == p.CategoryId;
    public static bool IsLive(ShopOffer o, DateTime nowUtc) => !o.IsDeleted && o.Published && o.Stored is "active" or "scheduled" && o.StartsAt <= nowUtc && nowUtc < o.EndsAt && (o.Limit == null || o.Sold < o.Limit);
    public static bool GradeOk(ShopOffer o, Guid? gradeId)
    {
        if (string.IsNullOrWhiteSpace(o.GradeIdsJson)) return true;
        var ids = System.Text.Json.JsonSerializer.Deserialize<List<string>>(o.GradeIdsJson) ?? new();
        return ids.Count == 0 || (gradeId != null && ids.Contains(gradeId.Value.ToString(), StringComparer.OrdinalIgnoreCase));
    }
    public static int PriceWith(ShopOffer o, int basePrice)
    {
        if (basePrice <= 0) return 0;
        if (o.DiscountedPrice != null) return Math.Clamp(o.DiscountedPrice.Value, 1, basePrice);
        return Math.Clamp((int)Math.Ceiling(basePrice * (100 - Math.Clamp(o.DiscountPercent, 0, 99)) / 100.0), 1, basePrice);
    }
    /// <summary>The cheapest live, applicable offer for this student, or null. [unitsWanted] keeps a limited offer from overselling; [boughtByUser] enforces maxPerUser.</summary>
    public static (int Price, ShopOffer? Offer) Best(ShopProduct p, IEnumerable<ShopOffer> offers, DateTime nowUtc, Guid? gradeId, int unitsWanted = 1, Func<Guid, int>? boughtByUser = null)
    {
        var best = (Price: p.Price, Offer: (ShopOffer?)null);
        foreach (var o in offers)
        {
            if (!Applies(o, p) || !IsLive(o, nowUtc) || !GradeOk(o, gradeId)) continue;
            if (o.Limit != null && o.Sold + unitsWanted > o.Limit) continue;
            if (o.MaxPerUser != null && boughtByUser != null && boughtByUser(o.Id) + unitsWanted > o.MaxPerUser) continue;
            var price = PriceWith(o, p.Price);
            if (price < best.Price) best = (price, o);
        }
        return best;
    }
}

/// <summary>Competition / challenge life-cycle helpers.</summary>
public static class ScheduleRules
{
    /// <summary>Stored status plus the dates → what clients should show: draft/cancelled stay as they are; otherwise scheduled → active → ended by time.</summary>
    public static string EffectiveStatus(string status, DateTime startsAt, DateTime endsAt, DateTime nowUtc) =>
        status is "draft" or "cancelled" or "paused" or "archived" or "ended" ? status : nowUtc < startsAt ? "scheduled" : nowUtc >= endsAt ? "ended" : "active";
    /// <summary>Competition action → stored status (publish → active, end → ended, anything else → cancelled).</summary>
    public static string CompetitionStatusFor(string op) => op switch { "publish" or "resume" => "active", "end" => "ended", "pause" => "paused", "archive" => "archived", "draft" => "draft", _ => "cancelled" };
    /// <summary>Challenge action → stored status (publish → active, anything else → cancelled).</summary>
    public static string ChallengeStatusFor(string op) => op switch { "publish" or "resume" => "active", "end" => "ended", "pause" => "paused", "archive" => "archived", "draft" => "draft", _ => "cancelled" };
}
