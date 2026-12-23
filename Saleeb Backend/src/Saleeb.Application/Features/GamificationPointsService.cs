using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IGamificationPointsService
{
    Task<ApiResult> Award(Guid familyId, AwardRequest r, CancellationToken ct);
    Task<LedgerDto> Reverse(Guid familyId, Guid txId, string reason, string? reasonEn, CancellationToken ct);
    Task<PagedResult<LedgerDto>> Ledger(Guid familyId, PageQuery p, Guid? studentId, CancellationToken ct);
    Task<BoardDto> Leaderboard(Guid familyId, string period = "month", Guid? groupId = null, int limit = 20, CancellationToken ct = default);
    Task<OverviewDto> Overview(Guid familyId, CancellationToken ct);
    Task<GamiStatsDto> Stats(Guid familyId, CancellationToken ct);
}

public sealed class GamificationPointsService : ServiceBase, IGamificationPointsService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IPointsService _points;
    private readonly INotifier _notify;
    private readonly IClock _clock;
    private readonly ContentStore _store;

    public GamificationPointsService(IAppDbContext db, IAccessService a, IPointsService p, INotifier n, IClock c, ContentStore store) { _db = db; _a = a; _points = p; _notify = n; _clock = c; _store = store; }



    public async Task<ApiResult> Award(Guid familyId, AwardRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (r.Amount == 0 || Math.Abs(r.Amount) > 100000) throw ApiException.Validation("amount", "Amount must be non-zero and within ±100000.");
        await _a.RequirePermissionAsync(r.Amount > 0 ? "gamification.points_distribute" : "gamification.points_adjust", familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (r.Amount > 0 && s.Role == Roles.Servant)
        {
            var cfg = await _store.SettingAsync(familyId, "gami.config", ct);
            var max = cfg["servantMaxPoints"] is System.Text.Json.Nodes.JsonValue sv && sv.TryGetValue<int>(out var mv) ? mv : 300;
            if (max > 0 && r.Amount > max) throw ApiException.Validation("amount", $"A servant may award at most {max} points at once.");
        }
        await _a.EnsureStudentAsync(r.StudentId, familyId, ct);
        if (r.Amount < 0 && await _points.BalanceAsync(r.StudentId, familyId, ct) + r.Amount < 0) throw ApiException.Conflict("The adjustment would make the balance negative.", "negative_balance");
        var tx = await _points.AwardAsync(familyId, r.StudentId, r.Amount, r.Reason.Trim(), "manual", null, _a.UserId, ct, r.ReasonEn);
        if (r.Amount > 0) await _notify.SendAsync(r.StudentId, $"+{r.Amount} نقطة", r.Reason, "points", ct, null, $"+{r.Amount} points", r.ReasonEn ?? r.Reason);
        return Created("", new LedgerDto(tx.Id, tx.StudentId, tx.Amount, tx.Reason, tx.SourceType, tx.CreatedAt, tx.ReasonEn));
    }


    /// <summary>A correction is a NEW opposite line (source `reversal`, pointing at the original); the original is untouched and reversible once (gamification.points_adjust).</summary>
    public async Task<LedgerDto> Reverse(Guid familyId, Guid txId, string reason, string? reasonEn, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.points_adjust", familyId, ct);
        if (string.IsNullOrWhiteSpace(reason) || reason.Length > 300) throw ApiException.Validation("reason", "A reason is required (max 300 characters).");
        var o = await _db.PointsTransactions.FirstOrDefaultAsync(t => t.Id == txId && t.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Transaction");
        await _a.EnsureStudentAsync(o.StudentId, familyId, ct);
        if (o.SourceType == "reversal") throw ApiException.Validation("txId", "gami.err.notReversible");
        if (await _db.PointsTransactions.AnyAsync(t => t.SourceType == "reversal" && t.SourceId == o.Id, ct)) throw ApiException.Conflict("Already reversed.", "already_reversed");
        if (-o.Amount < 0 && await _points.BalanceAsync(o.StudentId, familyId, ct) - o.Amount < 0) throw ApiException.Conflict("The reversal would make the balance negative.", "negative_balance");
        var rEn = string.IsNullOrWhiteSpace(reasonEn) ? null : reasonEn.Trim();
        var tx = await _points.AwardAsync(familyId, o.StudentId, -o.Amount, reason.Trim(), "reversal", o.Id, _a.UserId, ct, rEn);
        return new LedgerDto(tx.Id, tx.StudentId, tx.Amount, tx.Reason, tx.SourceType, tx.CreatedAt, tx.ReasonEn);
    }


    public async Task<PagedResult<LedgerDto>> Ledger(Guid familyId, PageQuery p, Guid? studentId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        var q = _db.PointsTransactions.Where(t => t.FamilyId == familyId);
        if (s.IsStudent) { var me = s.UserId; q = q.Where(t => t.StudentId == me); }
        else { await _a.RequirePermissionAsync("gamification.points_view", familyId, ct); var ids = await _a.StudentIdsInScopeAsync(familyId, ct); q = q.Where(t => ids.Contains(t.StudentId)); if (studentId.HasValue) q = q.Where(t => t.StudentId == studentId); }
        q = q.OrderByDescending(t => t.CreatedAt);
        return await q.ToPagedAsync(p, t => new LedgerDto(t.Id, t.StudentId, t.Amount, t.Reason, t.SourceType, t.CreatedAt, t.ReasonEn), ct);
    }


    public async Task<BoardDto> Leaderboard(Guid familyId, string period = "month", Guid? groupId = null, int limit = 20, CancellationToken ct = default)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (!Enum.TryParse<RankPeriod>(period, true, out var per)) throw ApiException.Validation("period", "Period must be week, month or all.");
        limit = Math.Clamp(limit, 1, 100);
        var s = await _a.ScopeAsync(ct);
        IQueryable<Guid> ids;
        if (groupId.HasValue)
        {
            if (s.IsStudent) { if (!s.GroupIds.Contains(groupId.Value)) throw ApiException.NotFound("Group"); }
            else { await _a.RequirePermissionAsync("gamification.leaderboards_view_group", familyId, ct); var g = await _a.GroupIdsInScopeAsync(familyId, ct); if (!await g.AnyAsync(x => x == groupId, ct)) throw ApiException.NotFound("Group"); }
            var now0 = DateTime.UtcNow; var gid = groupId.Value;
            ids = _db.GroupAssignments.Where(a => a.GroupId == gid && a.AssignmentRole == "student" && (a.To == null || a.To > now0) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId);
        }
        else
        {
            if (!s.IsStudent) await _a.RequirePermissionAsync("gamification.leaderboards_view_family", familyId, ct);
            ids = _db.FamilyMembers.Where(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Student && _db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).Select(m => m.UserId);
        }
        var range = RankingEngine.Range(per, _clock.UtcNow);
        var tx = _db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId));
        if (range.From.HasValue) tx = tx.Where(t => t.CreatedAt >= range.From && t.CreatedAt < range.To);
        var totals = tx.GroupBy(t => t.StudentId).Select(g => new { StudentId = g.Key, Points = g.Sum(t => t.Amount) }).Where(x => x.Points > 0);
        var top = await totals.OrderByDescending(x => x.Points).ThenBy(x => x.StudentId).Take(limit).ToListAsync(ct);
        var users = await _db.Users.Where(u => top.Select(t => t.StudentId).Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Avatar }).ToListAsync(ct);
        var rows = new List<BoardRow>(); int rank = 0, prev = int.MinValue, i = 0;
        foreach (var t in top) { i++; if (t.Points != prev) { rank = i; prev = t.Points; } var u = users.First(x => x.Id == t.StudentId); rows.Add(new BoardRow(rank, t.StudentId, u.Name, u.Avatar, t.Points)); }
        BoardRow? me = null;
        if (s.IsStudent)
        {
            var mine = await totals.Where(x => x.StudentId == s.UserId).Select(x => (int?)x.Points).FirstOrDefaultAsync(ct);
            if (mine.HasValue) { var better = await totals.CountAsync(x => x.Points > mine.Value, ct); var u = await _db.Users.Where(x => x.Id == s.UserId).Select(x => new { Name = x.DisplayName ?? x.FullName, x.Avatar }).FirstAsync(ct); me = new BoardRow(better + 1, s.UserId, u.Name, u.Avatar, mine.Value); }
        }
        return new BoardDto(per.ToString().ToLowerInvariant(), range.From, range.To, rows, me);
    }


    public async Task<OverviewDto> Overview(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct); if (!s.IsStudent) throw ApiException.Forbidden("Students only.");
        var now = _clock.UtcNow; var me = s.UserId;
        async Task<int> Sum(PeriodRange r) { var q = _db.PointsTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me); if (r.From.HasValue) q = q.Where(t => t.CreatedAt >= r.From && t.CreatedAt < r.To); return await q.SumAsync(t => (int?)t.Amount, ct) ?? 0; }
        var total = await Sum(new PeriodRange(null, null));
        async Task<int?> RankIn(IQueryable<Guid> ids, int mine) { if (mine <= 0) return null; var tx = _db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId)).GroupBy(t => t.StudentId).Select(g => g.Sum(t => t.Amount)); return await tx.CountAsync(x => x > mine, ct) + 1; }
        var famIds = _db.FamilyMembers.Where(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Student && _db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).Select(m => m.UserId);
        int? groupRank = null;
        if (s.GroupIds.Count > 0) { var g = s.GroupIds.First(); groupRank = await RankIn(_db.GroupAssignments.Where(a => a.GroupId == g && a.AssignmentRole == "student" && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId), total); }
        var recent = await _db.StudentAchievements.Where(x => x.StudentId == me && x.FamilyId == familyId).OrderByDescending(x => x.EarnedAt).Take(5).Join(_db.Achievements, x => x.AchievementId, a => a.Id, (x, a) => new AchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon, a.PointsThreshold, true)).ToListAsync(ct);
        var gs = s.GroupIds;
        var open = await _db.Challenges.CountAsync(c => c.FamilyId == familyId && c.Status == "active" && c.StartsAt <= now && c.EndsAt > now && (c.GroupId == null || gs.Contains(c.GroupId.Value)), ct);
        return new OverviewDto(await Sum(RankingEngine.Range(RankPeriod.Week, now)), await Sum(RankingEngine.Range(RankPeriod.Month, now)), total, await RankIn(famIds, total), groupRank, recent, open);
    }


    public async Task<GamiStatsDto> Stats(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.analytics_view", familyId, ct);
        var now = _clock.UtcNow;
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var comps = _db.Competitions.Where(c => c.FamilyId == familyId);
        var chs = _db.Challenges.Where(c => c.FamilyId == familyId);
        var subs = _db.ChallengeSubmissions.Where(x => x.FamilyId == familyId && ids.Contains(x.StudentId));
        var subsLive = subs.Where(x => x.Status != "cancelled");
        var byCat = await (from x in subsLive join c in chs on x.ChallengeId equals c.Id group x by c.CategoryId into g select new { g.Key, N = g.Count() }).ToListAsync(ct);
        var names = await _db.GamiCategories.Where(c => c.FamilyId == familyId).ToDictionaryAsync(c => c.Id, c => c.NameEn, ct);
        var month = RankingEngine.Range(RankPeriod.Month, now);
        var top = await _db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId) && t.CreatedAt >= month.From && t.CreatedAt < month.To).GroupBy(t => t.StudentId).Select(g => new { Id = g.Key, P = g.Sum(t => t.Amount) }).Where(x => x.P > 0).OrderByDescending(x => x.P).Take(5).ToListAsync(ct);
        var users = await _db.Users.Where(u => top.Select(t => t.Id).Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Avatar }).ToListAsync(ct);
        int r = 0, prev = int.MinValue, i = 0; var rows = new List<BoardRow>();
        foreach (var t in top) { i++; if (t.P != prev) { r = i; prev = t.P; } var u = users.First(x => x.Id == t.Id); rows.Add(new BoardRow(r, t.Id, u.Name, u.Avatar, t.P)); }
        return new GamiStatsDto(await comps.CountAsync(ct), await comps.CountAsync(c => c.Status == "active" && c.StartsAt <= now && c.EndsAt > now, ct), await chs.CountAsync(ct), await chs.CountAsync(c => c.Status == "active" && c.StartsAt <= now && c.EndsAt > now, ct),
            await subsLive.Select(x => x.StudentId).Distinct().CountAsync(ct), await ids.CountAsync(ct), await subs.CountAsync(x => x.Status == "pending", ct), await subs.CountAsync(x => x.Status == "approved", ct), await subs.CountAsync(x => x.Status == "rejected", ct),
            await _db.PointsTransactions.Where(t => t.FamilyId == familyId && t.Amount > 0 && ids.Contains(t.StudentId)).SumAsync(t => (int?)t.Amount, ct) ?? 0,
            await _db.StudentAchievements.CountAsync(x => x.FamilyId == familyId && ids.Contains(x.StudentId), ct),
            byCat.ToDictionary(x => x.Key.HasValue && names.ContainsKey(x.Key.Value) ? names[x.Key.Value] : "uncategorized", x => x.N), rows);
    }

}
