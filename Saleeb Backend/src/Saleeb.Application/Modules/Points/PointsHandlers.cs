using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Points.Contracts;

namespace Saleeb.Application.Modules.Points;

public sealed class AwardPointsHandler(IAccessService access, IWallet wallet, INotifier notify, ContentStore store)
    : ICommandHandler<AwardPointsCommand, ApiResult>
{
    public async Task<ApiResult> Handle(AwardPointsCommand command, CancellationToken ct)
    {
        var familyId = command.FamilyId;
        var r = command.Request;
        await access.EnsureFamilyAsync(familyId, ct);
        if (r.Amount == 0 || Math.Abs(r.Amount) > 100000) throw ApiException.Validation("amount", "Amount must be non-zero and within ±100000.");
        await access.RequirePermissionAsync(r.Amount > 0 ? "gamification.points_distribute" : "gamification.points_adjust", familyId, ct);
        var s = await access.ScopeAsync(ct);
        if (r.Amount > 0 && s.Role == Roles.Servant)
        {
            var cfg = await store.SettingAsync(familyId, "gami.config", ct);
            var max = cfg["servantMaxPoints"] is JsonValue sv && sv.TryGetValue<int>(out var mv) ? mv : 300;
            if (max > 0 && r.Amount > max) throw ApiException.Validation("amount", $"A servant may award at most {max} points at once.");
        }
        await access.EnsureStudentAsync(r.StudentId, familyId, ct);
        if (r.Amount < 0 && await wallet.PointsBalanceAsync(r.StudentId, familyId, ct) + r.Amount < 0) throw ApiException.Conflict("The adjustment would make the balance negative.", "negative_balance");
        var tx = await wallet.AwardPointsAsync(familyId, r.StudentId, r.Amount, r.Reason.Trim(), "manual", null, access.UserId, null, ct, r.ReasonEn);
        if (r.Amount > 0) await notify.SendAsync(r.StudentId, $"+{r.Amount} نقطة", r.Reason, "points", ct, null, $"+{r.Amount} points", r.ReasonEn ?? r.Reason);
        return ApiResult.Created("", new LedgerDto(tx.Id, tx.StudentId, tx.Amount, tx.Reason, tx.SourceType, tx.CreatedAt, tx.ReasonEn));
    }
}

public sealed class ReversePointsHandler(IPointsDbContext db, IAccessService access, IWallet wallet)
    : ICommandHandler<ReversePointsCommand, LedgerDto>
{
    public async Task<LedgerDto> Handle(ReversePointsCommand command, CancellationToken ct)
    {
        var familyId = command.FamilyId;
        await access.EnsureFamilyAsync(familyId, ct);
        await access.RequirePermissionAsync("gamification.points_adjust", familyId, ct);
        var r = command.Request;
        if (string.IsNullOrWhiteSpace(r.Reason) || r.Reason.Length > 300) throw ApiException.Validation("reason", "A reason is required (max 300 characters).");
        var o = await db.PointsTransactions.FirstOrDefaultAsync(t => t.Id == command.TxId && t.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Transaction");
        await access.EnsureStudentAsync(o.StudentId, familyId, ct);
        if (o.SourceType == "reversal") throw ApiException.Validation("txId", "gami.err.notReversible");
        if (await db.PointsTransactions.AnyAsync(t => t.SourceType == "reversal" && t.SourceId == o.Id, ct)) throw ApiException.Conflict("Already reversed.", "already_reversed");
        if (-o.Amount < 0 && await wallet.PointsBalanceAsync(o.StudentId, familyId, ct) - o.Amount < 0) throw ApiException.Conflict("The reversal would make the balance negative.", "negative_balance");
        var rEn = string.IsNullOrWhiteSpace(r.ReasonEn) ? null : r.ReasonEn.Trim();
        var tx = await wallet.AwardPointsAsync(familyId, o.StudentId, -o.Amount, r.Reason.Trim(), "reversal", o.Id, access.UserId, null, ct, rEn);
        return new LedgerDto(tx.Id, tx.StudentId, tx.Amount, tx.Reason, tx.SourceType, tx.CreatedAt, tx.ReasonEn);
    }
}

public sealed class GetPointsLedgerHandler(IPointsDbContext db, IAccessService access)
    : IQueryHandler<GetPointsLedgerQuery, PagedResult<LedgerDto>>
{
    public async Task<PagedResult<LedgerDto>> Handle(GetPointsLedgerQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var s = await access.ScopeAsync(ct);
        var q = db.PointsTransactions.Where(t => t.FamilyId == request.FamilyId);
        if (s.IsStudent) { var me = s.UserId; q = q.Where(t => t.StudentId == me); }
        else
        {
            await access.RequirePermissionAsync("gamification.points_view", request.FamilyId, ct);
            var ids = await access.StudentIdsInScopeAsync(request.FamilyId, ct);
            q = q.Where(t => ids.Contains(t.StudentId));
            if (request.StudentId.HasValue) q = q.Where(t => t.StudentId == request.StudentId);
        }
        q = q.OrderByDescending(t => t.CreatedAt);
        return await q.ToPagedAsync(request.Page, t => new LedgerDto(t.Id, t.StudentId, t.Amount, t.Reason, t.SourceType, t.CreatedAt, t.ReasonEn), ct);
    }
}

public sealed class GetLeaderboardHandler(IPointsDbContext db, IAccessService access, IClock clock)
    : IQueryHandler<GetLeaderboardQuery, BoardDto>
{
    public async Task<BoardDto> Handle(GetLeaderboardQuery request, CancellationToken ct)
    {
        var familyId = request.FamilyId;
        await access.EnsureFamilyAsync(familyId, ct);
        if (!Enum.TryParse<RankPeriod>(request.Period, true, out var per)) throw ApiException.Validation("period", "Period must be week, month or all.");
        var limit = Math.Clamp(request.Limit, 1, 100);
        var s = await access.ScopeAsync(ct);
        IQueryable<Guid> ids;
        if (request.GroupId.HasValue)
        {
            if (s.IsStudent) { if (!s.GroupIds.Contains(request.GroupId.Value)) throw ApiException.NotFound("Group"); }
            else
            {
                await access.RequirePermissionAsync("gamification.leaderboards_view_group", familyId, ct);
                var g = await access.GroupIdsInScopeAsync(familyId, ct);
                if (!await g.AnyAsync(x => x == request.GroupId, ct)) throw ApiException.NotFound("Group");
            }
            var now0 = DateTime.UtcNow;
            var gid = request.GroupId.Value;
            ids = db.GroupAssignments.Where(a => a.GroupId == gid && a.AssignmentRole == "student" && (a.To == null || a.To > now0) && db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId);
        }
        else
        {
            if (!s.IsStudent) await access.RequirePermissionAsync("gamification.leaderboards_view_family", familyId, ct);
            ids = db.FamilyMembers.Where(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Student && db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).Select(m => m.UserId);
        }
        var range = RankingEngine.Range(per, clock.UtcNow);
        var tx = db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId));
        if (range.From.HasValue) tx = tx.Where(t => t.CreatedAt >= range.From && t.CreatedAt < range.To);
        var totals = tx.GroupBy(t => t.StudentId).Select(g => new { StudentId = g.Key, Points = g.Sum(t => t.Amount) }).Where(x => x.Points > 0);
        var top = await totals.OrderByDescending(x => x.Points).ThenBy(x => x.StudentId).Take(limit).ToListAsync(ct);
        var topIds = top.Select(t => t.StudentId).ToList();
        var users = await db.Users.Where(u => topIds.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Avatar }).ToListAsync(ct);
        var rows = new List<BoardRow>();
        int rank = 0, prev = int.MinValue, i = 0;
        foreach (var t in top)
        {
            i++;
            if (t.Points != prev) { rank = i; prev = t.Points; }
            var u = users.First(x => x.Id == t.StudentId);
            rows.Add(new BoardRow(rank, t.StudentId, u.Name, u.Avatar, t.Points));
        }
        BoardRow? me = null;
        if (s.IsStudent)
        {
            var mine = await totals.Where(x => x.StudentId == s.UserId).Select(x => (int?)x.Points).FirstOrDefaultAsync(ct);
            if (mine.HasValue)
            {
                var better = await totals.CountAsync(x => x.Points > mine.Value, ct);
                var u = await db.Users.Where(x => x.Id == s.UserId).Select(x => new { Name = x.DisplayName ?? x.FullName, x.Avatar }).FirstAsync(ct);
                me = new BoardRow(better + 1, s.UserId, u.Name, u.Avatar, mine.Value);
            }
        }
        return new BoardDto(per.ToString().ToLowerInvariant(), range.From, range.To, rows, me);
    }
}

public sealed class GetPointsOverviewHandler(IPointsDbContext db, IAccessService access, IClock clock)
    : IQueryHandler<GetPointsOverviewQuery, OverviewDto>
{
    public async Task<OverviewDto> Handle(GetPointsOverviewQuery request, CancellationToken ct)
    {
        var familyId = request.FamilyId;
        await access.EnsureFamilyAsync(familyId, ct);
        var s = await access.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Students only.");
        var now = clock.UtcNow;
        var me = s.UserId;
        async Task<int> Sum(PeriodRange r)
        {
            var q = db.PointsTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me);
            if (r.From.HasValue) q = q.Where(t => t.CreatedAt >= r.From && t.CreatedAt < r.To);
            return await q.SumAsync(t => (int?)t.Amount, ct) ?? 0;
        }
        var total = await Sum(new PeriodRange(null, null));
        async Task<int?> RankIn(IQueryable<Guid> ids, int mine)
        {
            if (mine <= 0) return null;
            var tx = db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId)).GroupBy(t => t.StudentId).Select(g => g.Sum(t => t.Amount));
            return await tx.CountAsync(x => x > mine, ct) + 1;
        }
        var famIds = db.FamilyMembers.Where(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Student && db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).Select(m => m.UserId);
        int? groupRank = null;
        if (s.GroupIds.Count > 0)
        {
            var g = s.GroupIds.First();
            groupRank = await RankIn(db.GroupAssignments.Where(a => a.GroupId == g && a.AssignmentRole == "student" && (a.To == null || a.To > now) && db.Users.Any(u => u.Id == a.UserId && u.Status == "active")).Select(a => a.UserId), total);
        }
        var recent = await db.StudentAchievements.Where(x => x.StudentId == me && x.FamilyId == familyId).OrderByDescending(x => x.EarnedAt).Take(5)
            .Join(db.Achievements, x => x.AchievementId, a => a.Id, (x, a) => new AchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon, a.PointsThreshold, true)).ToListAsync(ct);
        var gs = s.GroupIds;
        var open = await db.Challenges.CountAsync(c => c.FamilyId == familyId && c.Status == "active" && c.StartsAt <= now && c.EndsAt > now && (c.GroupId == null || gs.Contains(c.GroupId.Value)), ct);
        return new OverviewDto(await Sum(RankingEngine.Range(RankPeriod.Week, now)), await Sum(RankingEngine.Range(RankPeriod.Month, now)), total, await RankIn(famIds, total), groupRank, recent, open);
    }
}

public sealed class GetGamificationStatsHandler(IPointsDbContext db, IAccessService access, IClock clock)
    : IQueryHandler<GetGamificationStatsQuery, GamiStatsDto>
{
    public async Task<GamiStatsDto> Handle(GetGamificationStatsQuery request, CancellationToken ct)
    {
        var familyId = request.FamilyId;
        await access.EnsureFamilyAsync(familyId, ct);
        await access.RequirePermissionAsync("gamification.analytics_view", familyId, ct);
        var now = clock.UtcNow;
        var ids = await access.StudentIdsInScopeAsync(familyId, ct);
        var comps = db.Competitions.Where(c => c.FamilyId == familyId);
        var chs = db.Challenges.Where(c => c.FamilyId == familyId);
        var subs = db.ChallengeSubmissions.Where(x => x.FamilyId == familyId && ids.Contains(x.StudentId));
        var subsLive = subs.Where(x => x.Status != "cancelled");
        var byCat = await (from x in subsLive join c in chs on x.ChallengeId equals c.Id group x by c.CategoryId into g select new { g.Key, N = g.Count() }).ToListAsync(ct);
        var names = await db.GamiCategories.Where(c => c.FamilyId == familyId).ToDictionaryAsync(c => c.Id, c => c.NameEn, ct);
        var month = RankingEngine.Range(RankPeriod.Month, now);
        var top = await db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId) && t.CreatedAt >= month.From && t.CreatedAt < month.To).GroupBy(t => t.StudentId).Select(g => new { Id = g.Key, P = g.Sum(t => t.Amount) }).Where(x => x.P > 0).OrderByDescending(x => x.P).Take(5).ToListAsync(ct);
        var topIds = top.Select(t => t.Id).ToList();
        var users = await db.Users.Where(u => topIds.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Avatar }).ToListAsync(ct);
        int r = 0, prev = int.MinValue, i = 0;
        var rows = new List<BoardRow>();
        foreach (var t in top)
        {
            i++;
            if (t.P != prev) { r = i; prev = t.P; }
            var u = users.First(x => x.Id == t.Id);
            rows.Add(new BoardRow(r, t.Id, u.Name, u.Avatar, t.P));
        }
        return new GamiStatsDto(await comps.CountAsync(ct), await comps.CountAsync(c => c.Status == "active" && c.StartsAt <= now && c.EndsAt > now, ct), await chs.CountAsync(ct), await chs.CountAsync(c => c.Status == "active" && c.StartsAt <= now && c.EndsAt > now, ct),
            await subsLive.Select(x => x.StudentId).Distinct().CountAsync(ct), await ids.CountAsync(ct), await subs.CountAsync(x => x.Status == "pending", ct), await subs.CountAsync(x => x.Status == "approved", ct), await subs.CountAsync(x => x.Status == "rejected", ct),
            await db.PointsTransactions.Where(t => t.FamilyId == familyId && t.Amount > 0 && ids.Contains(t.StudentId)).SumAsync(t => (int?)t.Amount, ct) ?? 0,
            await db.StudentAchievements.CountAsync(x => x.FamilyId == familyId && ids.Contains(x.StudentId), ct),
            byCat.ToDictionary(x => x.Key.HasValue && names.ContainsKey(x.Key.Value) ? names[x.Key.Value] : "uncategorized", x => x.N), rows);
    }
}
