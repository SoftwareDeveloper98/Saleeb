using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using System.ComponentModel.DataAnnotations;
using System.Text.Json;

namespace Saleeb.Application.Features;

public interface IDashboardService
{
    Task<DashboardDto> Get(Guid familyId, CancellationToken ct);
}

public sealed class DashboardService : ServiceBase, IDashboardService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;
 private readonly IClock _clock;

    public DashboardService(IAppDbContext db, IAccessService a, IClock c) { _db = db; _a = a; _clock = c; }

    public async Task<DashboardDto> Get(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("reports.view", familyId, ct);
        var now = _clock.UtcNow; var since = now.AddDays(-30);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct); var groups = await _a.GroupIdsInScopeAsync(familyId, ct);
        var recs = _db.AttendanceRecords.Where(r => ids.Contains(r.StudentId) && _db.AttendanceSessions.Any(s => s.Id == r.SessionId && s.FamilyId == familyId && s.ScheduledAt >= since && s.ScheduledAt <= now));
        var total = await recs.CountAsync(ct); var present = await recs.CountAsync(r => r.Status == "present" || r.Status == "late", ct);

        var pointsTotal = await _db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId)).SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var groupNames = await _db.Groups.Where(g => g.FamilyId == familyId).ToDictionaryAsync(g => g.Id, g => g.Name, ct);
        async Task<List<DashboardSessionDto>> Sessions(IQueryable<AttendanceSession> q)
        {
            var rows = await q.Where(x => groups.Contains(x.GroupId)).Take(10).ToListAsync(ct);
            var sids = rows.Select(r => r.Id).ToList();
            var counts = await _db.AttendanceRecords.Where(r => sids.Contains(r.SessionId)).GroupBy(r => new { r.SessionId, Present = r.Status == "present" || r.Status == "late" }).Select(g => new { g.Key.SessionId, g.Key.Present, N = g.Count() }).ToListAsync(ct);
            return rows.Select(r => new DashboardSessionDto(r.Id, r.Title, groupNames.GetValueOrDefault(r.GroupId, ""), r.ScheduledAt, r.Status,
                counts.Where(c => c.SessionId == r.Id && c.Present).Sum(c => c.N), counts.Where(c => c.SessionId == r.Id && !c.Present).Sum(c => c.N))).ToList();
        }
        var recentSessions = await Sessions(_db.AttendanceSessions.Where(x => x.FamilyId == familyId && x.ScheduledAt <= now).OrderByDescending(x => x.ScheduledAt));
        var upcomingSessions = await Sessions(_db.AttendanceSessions.Where(x => x.FamilyId == familyId && x.ScheduledAt > now).OrderBy(x => x.ScheduledAt));
        var stageOf = await (from ga in _db.GroupAssignments where ga.AssignmentRole == Roles.Student && ids.Contains(ga.UserId) join g in _db.Groups on ga.GroupId equals g.Id join st in _db.Stages on g.StageId equals st.Id where g.FamilyId == familyId select new { ga.UserId, st.Name }).Distinct().ToListAsync(ct);
        var byStage = stageOf.GroupBy(x => x.Name).Select(g => new DashboardCountDto(g.Key, g.Count())).OrderByDescending(x => x.Count).ToList();
        var top = await _db.PointsTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId)).GroupBy(t => t.StudentId).Select(g => new { Id = g.Key, Pts = g.Sum(t => t.Amount) }).OrderByDescending(x => x.Pts).Take(5).ToListAsync(ct);
        var topNames = await _db.Users.Where(u => top.Select(t => t.Id).Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        var topStudents = top.Select(t => new DashboardCountDto(topNames.GetValueOrDefault(t.Id, ""), t.Pts)).ToList();
        var recent = await _db.Users.Where(u => ids.Contains(u.Id)).OrderByDescending(u => u.CreatedAt).Take(5).Select(u => new DashboardPersonDto(u.Id, u.DisplayName ?? u.FullName, u.Avatar, "")).ToListAsync(ct);
        return new DashboardDto(await ids.CountAsync(ct), await _db.Users.CountAsync(u => ids.Contains(u.Id) && u.Status == "active", ct),
            await _db.FamilyMembers.CountAsync(m => m.FamilyId == familyId && (m.RoleInFamily == Roles.Servant || m.RoleInFamily == Roles.AssistantSecretary) && _db.Users.Any(u => u.Id == m.UserId && u.Status == "active"), ct), await groups.CountAsync(ct),
            await _db.AttendanceSessions.CountAsync(s => s.FamilyId == familyId && s.ScheduledAt >= since && s.ScheduledAt <= now && groups.Contains(s.GroupId), ct), total == 0 ? 0 : Math.Round(100.0 * present / total, 1),
            await _db.PointsTransactions.Where(t => t.FamilyId == familyId && t.Amount > 0 && t.CreatedAt >= since && ids.Contains(t.StudentId)).SumAsync(t => (int?)t.Amount, ct) ?? 0,
            await _db.ChallengeSubmissions.CountAsync(x => x.FamilyId == familyId && x.Status == "pending" && ids.Contains(x.StudentId), ct),
            await _db.ShopOrders.CountAsync(o => o.FamilyId == familyId && o.Status == "pending" && ids.Contains(o.StudentId), ct),
            await _db.Events.CountAsync(e => e.FamilyId == familyId && e.Published && (e.EndsAt ?? e.StartsAt) >= now, ct),
            await _db.ContentReports.CountAsync(r => r.FamilyId == familyId && r.Status == "open", ct), pointsTotal, recentSessions, upcomingSessions, byStage, topStudents, recent);
    }
}
