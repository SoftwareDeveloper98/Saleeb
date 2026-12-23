using System.Collections.Concurrent;
using System.Security.Cryptography;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;

namespace Saleeb.Application.Features;

/// <summary>Legacy engagement models the Flutter old engagement module still speaks (achievements, challenges, daily spin, offers, rewards, redemptions).</summary>
public sealed record LegacyAchievementDto(Guid Id, string Title, string Description, string Icon, int Stafro, bool Unlocked);

public sealed record LegacyChallengeDto(Guid Id, string Title, string Description, int RewardStafro, DateTime EndsAt, bool Joined, bool Completed);

public sealed record LegacyCompleteDto(int Points, bool Completed);

public sealed record LegacySpinStatusDto(List<int> Segments, bool CanSpin, DateTime? NextAt);

public sealed record LegacySpinResultDto(int SegmentIndex, int Points);

public sealed record LegacyOfferDto(Guid Id, string Title, ProductDto Reward, int DiscountPercent, DateTime EndsAt);

public sealed record LegacyRedemptionDto(Guid Id, ProductDto Reward, string Code, Guid StudentId);

public interface ILegacyEngagementService
{
    Task<List<LegacyAchievementDto>> Achievements(Guid? familyId, CancellationToken ct);
    Task<List<LegacyChallengeDto>> Challenges(Guid? familyId, CancellationToken ct);
    Task<ApiResult> JoinChallenge(Guid id, CancellationToken ct);
    Task<LegacyCompleteDto> CompleteChallenge(Guid id, CancellationToken ct);
    Task<LegacySpinStatusDto> SpinStatus(Guid? familyId, CancellationToken ct);
    Task<LegacySpinResultDto> Spin(Guid? familyId, CancellationToken ct);
    Task<List<LegacyOfferDto>> Offers(Guid? familyId, CancellationToken ct);
    Task<ProductDto> Reward(Guid? familyId, Guid id, CancellationToken ct);
    Task<List<LegacyRedemptionDto>> Redemptions(Guid? familyId, CancellationToken ct);
    Task<LegacyRedemptionDto> Redemption(Guid? familyId, Guid id, CancellationToken ct);
}

/// <summary>
/// Adapter over the current gamification and shop tables for the old
/// <c>api/v1/engagement/*</c> shape. A legacy challenge is joined/completed
/// directly (no review); the daily spin is once per Cairo day and credits
/// points; a redemption is a paid shop order with a deterministic coupon code.
/// </summary>
public sealed class LegacyEngagementService : ServiceBase, ILegacyEngagementService
{
    public static readonly int[] SpinSegments = [5, 10, 15, 20, 25, 50];

    private static readonly TimeZoneInfo Cairo = FindCairo();
    private static readonly ConcurrentDictionary<Guid, SemaphoreSlim> Locks = new();

    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;
    private readonly IPointsService _points;

    public LegacyEngagementService(IAppDbContext db, IAccessService a, IClock clock, IPointsService points) { _db = db; _a = a; _clock = clock; _points = points; }

    private async Task<string?> TitleEnAsync(Guid challengeId, CancellationToken ct)
    {
        var json = await _db.GamiExtras.Where(x => x.TargetId == challengeId).Select(x => x.Json).FirstOrDefaultAsync(ct);
        return json == null ? null : GamiCross.Str(GamiCross.Parse(json), "titleEn");
    }

    private static TimeZoneInfo FindCairo() { try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); } catch { return TimeZoneInfo.CreateCustomTimeZone("cairo", TimeSpan.FromHours(2), "Cairo", "Cairo"); } }
    private static DateTime CairoWall(DateTime utc) => TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(utc, DateTimeKind.Utc), Cairo);
    private static DateTime StartOfNextCairoDayUtc(DateTime utc) { var w = CairoWall(utc).Date.AddDays(1); return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(w, DateTimeKind.Unspecified), Cairo); }
    private static string DayKey(DateTime utc) => CairoWall(utc).ToString("yyyy-MM-dd");

    /// <summary>Resolves the family a legacy call applies to: the explicit query family (must be the caller's), else the caller's own, else for an admin the first family.</summary>
    private async Task<Guid> ResolveFamilyAsync(Guid? familyId, UserScope s, CancellationToken ct)
    {
        if (familyId.HasValue)
        {
            if (s.IsAdmin)
            {
                if (!await _db.Families.AnyAsync(f => f.Id == familyId.Value, ct)) throw ApiException.NotFound("Family");
                return familyId.Value;
            }
            if (!await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId.Value && m.UserId == s.UserId, ct)) throw ApiException.NotFound("Family");
            return familyId.Value;
        }
        var mine = await _db.FamilyMembers.Where(m => m.UserId == s.UserId).OrderBy(m => m.CreatedAt).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        if (mine.HasValue) return mine.Value;
        if (s.IsAdmin)
        {
            var first = await _db.Families.OrderBy(f => f.CreatedAt).Select(f => (Guid?)f.Id).FirstOrDefaultAsync(ct);
            if (first.HasValue) return first.Value;
        }
        throw ApiException.Validation("familyId", "The account does not belong to a family.");
    }

    private async Task<UserScope> StudentScopeAsync(CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("This action is for students only.");
        return s;
    }

    // ------------------------------------------------------------------ achievements
    public async Task<List<LegacyAchievementDto>> Achievements(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var fam = await ResolveFamilyAsync(familyId, s, ct); var me = s.UserId;
        return await _db.Achievements.Where(a => a.FamilyId == fam).OrderBy(a => a.PointsThreshold).ThenBy(a => a.CreatedAt)
            .Select(a => new LegacyAchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon ?? "", a.PointsThreshold, _db.StudentAchievements.Any(x => x.AchievementId == a.Id && x.StudentId == me))).ToListAsync(ct);
    }

    // ------------------------------------------------------------------ challenges
    public async Task<List<LegacyChallengeDto>> Challenges(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var fam = await ResolveFamilyAsync(familyId, s, ct); var me = s.UserId;
        var groups = s.GroupIds;
        var targets = _db.GamiTargets.Where(t => t.TargetId != Guid.Empty);
        var q = _db.Challenges.Where(c => c.FamilyId == fam && c.Status == "active");
        if (s.IsStudent)
            q = q.Where(c => ((!_db.GamiTargets.Any(t => t.TargetId == c.Id) && (c.GroupId == null || groups.Contains(c.GroupId.Value))) || _db.GamiTargets.Any(t => t.TargetId == c.Id && ((t.GroupId != null && groups.Contains(t.GroupId.Value)) || t.StudentId == me))));
        var rows = await q.OrderBy(c => c.EndsAt).ThenBy(c => c.CreatedAt).ToListAsync(ct);
        var ids = rows.Select(c => c.Id).ToList();
        var progress = await _db.LegacyChallengeProgresses.Where(p => p.StudentId == me && ids.Contains(p.ChallengeId)).ToDictionaryAsync(p => p.ChallengeId, ct);
        return rows.Select(c =>
        {
            progress.TryGetValue(c.Id, out var p);
            return new LegacyChallengeDto(c.Id, c.Title, c.Description ?? "", c.Points, c.EndsAt, p != null, p?.CompletedAt != null);
        }).ToList();
    }

    private async Task<(Challenge Challenge, UserScope Scope)> LoadActiveChallengeAsync(Guid id, CancellationToken ct)
    {
        var s = await StudentScopeAsync(ct);
        var c = await _db.Challenges.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Challenge");
        if (c.Status != "active") throw ApiException.NotFound("Challenge");
        if (!await _db.FamilyMembers.AnyAsync(m => m.FamilyId == c.FamilyId && m.UserId == s.UserId && m.RoleInFamily == Roles.Student, ct)) throw ApiException.NotFound("Challenge");
        var groups = s.GroupIds;
        var cid = c.Id;
        var targets = _db.GamiTargets.Where(t => t.TargetId == cid);
        var offered = await targets.AnyAsync(ct)
            ? await targets.AnyAsync(t => t.StudentId == s.UserId || (t.GroupId != null && groups.Contains(t.GroupId.Value)), ct)
            : c.GroupId == null || groups.Contains(c.GroupId.Value);
        if (!offered) throw ApiException.NotFound("Challenge");
        return (c, s);
    }

    public async Task<ApiResult> JoinChallenge(Guid id, CancellationToken ct)
    {
        var (c, s) = await LoadActiveChallengeAsync(id, ct);
        var now = _clock.UtcNow;
        if (now >= c.EndsAt) throw ApiException.Conflict("The challenge has ended.", "challenge_ended");
        if (await _db.LegacyChallengeProgresses.AnyAsync(p => p.ChallengeId == c.Id && p.StudentId == s.UserId, ct)) return NoContent();
        _db.LegacyChallengeProgresses.Add(new LegacyChallengeProgress { FamilyId = c.FamilyId, ChallengeId = c.Id, StudentId = s.UserId, JoinedAt = now, CreatedBy = s.UserId });
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateException) { _db.ChangeTracker.Clear(); /* joined concurrently: idempotent */ }
        return NoContent();
    }

    public async Task<LegacyCompleteDto> CompleteChallenge(Guid id, CancellationToken ct)
    {
        var (c, s) = await LoadActiveChallengeAsync(id, ct);
        var gate = Locks.GetOrAdd(s.UserId, _ => new SemaphoreSlim(1, 1));
        await gate.WaitAsync(ct);
        try
        {
            var strategy = _db.Database.CreateExecutionStrategy();
            LegacyCompleteDto? result = null;
            await strategy.ExecuteAsync(async () =>
            {
                _db.ChangeTracker.Clear();
                var now = _clock.UtcNow;
                var progress = await _db.LegacyChallengeProgresses.FirstOrDefaultAsync(p => p.ChallengeId == c.Id && p.StudentId == s.UserId, ct);
                if (progress == null) throw ApiException.Conflict("Join the challenge first.", "not_joined");
                if (progress.CompletedAt.HasValue) throw ApiException.Conflict("The challenge is already completed.", "already_completed");
                if (now >= c.EndsAt) throw ApiException.Conflict("The challenge has ended.", "challenge_ended");
                await using var tx = await _db.Database.BeginTransactionAsync(ct);
                progress.CompletedAt = now; progress.UpdatedBy = s.UserId;
                await _db.SaveChangesAsync(ct);
                if (c.Points > 0) await _points.AwardAsync(c.FamilyId, s.UserId, c.Points, $"Challenge: {c.Title}", "challenge", c.Id, null, ct, $"Challenge: {await TitleEnAsync(c.Id, ct) ?? c.Title}");
                await tx.CommitAsync(ct);
                result = new LegacyCompleteDto(c.Points, true);
            });
            return result!;
        }
        finally { gate.Release(); }
    }

    // ------------------------------------------------------------------ daily spin
    public async Task<LegacySpinStatusDto> SpinStatus(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) return new LegacySpinStatusDto([.. SpinSegments], false, null);
        var fam = await ResolveFamilyAsync(familyId, s, ct);
        var now = _clock.UtcNow; var key = DayKey(now);
        var spun = await _db.LegacySpins.AnyAsync(x => x.StudentId == s.UserId && x.DayKey == key, ct);
        return new LegacySpinStatusDto([.. SpinSegments], !spun, spun ? StartOfNextCairoDayUtc(now) : null);
    }

    public async Task<LegacySpinResultDto> Spin(Guid? familyId, CancellationToken ct)
    {
        var s = await StudentScopeAsync(ct);
        var fam = await ResolveFamilyAsync(familyId, s, ct);
        var gate = Locks.GetOrAdd(s.UserId, _ => new SemaphoreSlim(1, 1));
        await gate.WaitAsync(ct);
        try
        {
            var strategy = _db.Database.CreateExecutionStrategy();
            LegacySpinResultDto? result = null;
            await strategy.ExecuteAsync(async () =>
            {
                _db.ChangeTracker.Clear();
                var now = _clock.UtcNow; var key = DayKey(now);
                if (await _db.LegacySpins.AnyAsync(x => x.StudentId == s.UserId && x.DayKey == key, ct)) throw ApiException.Conflict("You already spun today.", "already_spun");
                var idx = RandomNumberGenerator.GetInt32(SpinSegments.Length);
                var points = SpinSegments[idx];
                var spin = new LegacySpin { FamilyId = fam, StudentId = s.UserId, DayKey = key, SegmentIndex = idx, Points = points, At = now, CreatedBy = s.UserId };
                _db.LegacySpins.Add(spin);
                await using var tx = await _db.Database.BeginTransactionAsync(ct);
                try { await _db.SaveChangesAsync(ct); }
                catch (DbUpdateException) { _db.ChangeTracker.Clear(); throw ApiException.Conflict("You already spun today.", "already_spun"); }
                if (points > 0) await _points.AwardAsync(fam, s.UserId, points, "Daily spin", "spin", spin.Id, null, ct);
                await tx.CommitAsync(ct);
                result = new LegacySpinResultDto(idx, points);
            });
            return result!;
        }
        finally { gate.Release(); }
    }

    // ------------------------------------------------------------------ offers & rewards (shop adapter)
    private static ProductDto ProductDto(ShopProduct p, int price, int? originalPrice) =>
        new(p.Id, p.FamilyId, p.CategoryId, p.NameAr, p.NameEn, p.Description, p.Image, price, originalPrice, p.Stock, p.Status);

    public async Task<List<LegacyOfferDto>> Offers(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var fam = await ResolveFamilyAsync(familyId, s, ct); var now = _clock.UtcNow;
        var offers = await _db.ShopOffers.Where(o => o.FamilyId == fam && o.Published && (o.Stored == "active" || o.Stored == "scheduled") && o.StartsAt <= now && o.EndsAt > now && o.ProductId != null)
            .OrderBy(o => o.EndsAt).ToListAsync(ct);
        if (offers.Count == 0) return [];
        var pids = offers.Select(o => o.ProductId!.Value).Distinct().ToList();
        var products = await _db.ShopProducts.Where(p => p.FamilyId == fam && pids.Contains(p.Id) && p.Status == "active").ToDictionaryAsync(p => p.Id, ct);
        var result = new List<LegacyOfferDto>();
        foreach (var o in offers)
        {
            if (!products.TryGetValue(o.ProductId!.Value, out var p)) continue;
            var title = !string.IsNullOrWhiteSpace(o.TitleAr) ? o.TitleAr : (!string.IsNullOrWhiteSpace(o.TitleEn) ? o.TitleEn : p.NameAr);
            result.Add(new LegacyOfferDto(o.Id, title, ProductDto(p, p.Price, null), o.DiscountPercent, o.EndsAt));
        }
        return result;
    }

    public async Task<ProductDto> Reward(Guid? familyId, Guid id, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var fam = await ResolveFamilyAsync(familyId, s, ct);
        var p = await _db.ShopProducts.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == fam, ct) ?? throw ApiException.NotFound("Reward");
        if (s.IsStudent && p.Status != "active") throw ApiException.NotFound("Reward");
        return ProductDto(p, p.Price, null);
    }

    // ------------------------------------------------------------------ redemptions (paid shop orders as coupons)
    private static string CouponCode(Guid orderId) { var h = orderId.ToString("N").ToUpperInvariant(); return $"SLB-{h[..4]}-{h[4..8]}"; }

    private async Task<List<LegacyRedemptionDto>> OrdersAsRedemptionsAsync(UserScope s, Guid fam, IQueryable<ShopOrder> orders, CancellationToken ct)
    {
        var list = await orders.OrderByDescending(o => o.CreatedAt).ToListAsync(ct);
        if (list.Count == 0) return [];
        var pids = list.Select(o => o.ProductId).Distinct().ToList();
        var products = await _db.ShopProducts.IgnoreQueryFilters().Where(p => pids.Contains(p.Id)).ToDictionaryAsync(p => p.Id, ct);
        return list.Select(o =>
        {
            products.TryGetValue(o.ProductId, out var p);
            var reward = p == null
                ? new ProductDto(o.ProductId, fam, null, "", "Reward", null, null, o.UnitPrice, null, 0, "archived")
                : ProductDto(p, o.UnitPrice, null);
            return new LegacyRedemptionDto(o.Id, reward, CouponCode(o.Id), o.StudentId);
        }).ToList();
    }

    public async Task<List<LegacyRedemptionDto>> Redemptions(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var fam = await ResolveFamilyAsync(familyId, s, ct);
        var q = _db.ShopOrders.Where(o => o.FamilyId == fam && o.StudentId == s.UserId && o.Status != "cancelled" && o.Status != "refunded");
        return await OrdersAsRedemptionsAsync(s, fam, q, ct);
    }

    public async Task<LegacyRedemptionDto> Redemption(Guid? familyId, Guid id, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var fam = await ResolveFamilyAsync(familyId, s, ct);
        var q = _db.ShopOrders.Where(o => o.Id == id && o.FamilyId == fam && o.StudentId == s.UserId && o.Status != "cancelled" && o.Status != "refunded");
        return (await OrdersAsRedemptionsAsync(s, fam, q, ct)).FirstOrDefault() ?? throw ApiException.NotFound("Redemption");
    }
}
