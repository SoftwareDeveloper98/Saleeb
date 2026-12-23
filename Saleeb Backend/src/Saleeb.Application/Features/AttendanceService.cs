using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IAttendanceService
{
    Task<PagedResult<SessionDto>> Sessions(Guid familyId, PageQuery p, Guid? groupId, string? status, DateTime? from, DateTime? to, CancellationToken ct);
    Task<ApiResult> CreateSession(Guid familyId, SessionWrite w, CancellationToken ct);
    Task<SessionDetailDto> Session(Guid familyId, Guid sessionId, CancellationToken ct);
    Task<ApiResult> Close(Guid familyId, Guid sessionId, CancellationToken ct);
    Task<ApiResult> Reopen(Guid familyId, Guid sessionId, CancellationToken ct);
    Task<ScanResultDto> Mark(Guid familyId, Guid sessionId, Guid studentId, MarkRequest r, CancellationToken ct);
    Task<QrDto> MyQr(CancellationToken ct);
    Task<ScanResultDto> Scan(ScanRequest r, CancellationToken ct);
    Task<PagedResult<MyAttendanceDto>> MyHistory(PageQuery p, CancellationToken ct);
    Task<PolicyDto> GetPolicy(Guid familyId, CancellationToken ct);
    Task<PolicyDto> SetPolicy(Guid familyId, PolicyDto w, CancellationToken ct);
    Task<AttendanceSummaryDto> Summary(Guid familyId, DateTime? from, DateTime? to, CancellationToken ct);
}

public sealed class AttendanceService : ServiceBase, IAttendanceService
{
    private static readonly string[] Statuses = { "present", "late", "absent", "excused" };

    private readonly IAppDbContext _db;
 private readonly IAccessService _a;
 private readonly IQrTokenService _qr;
 private readonly IPointsService _points;
 private readonly IClock _clock;

    public AttendanceService(IAppDbContext db, IAccessService a, IQrTokenService qr, IPointsService points, IClock clock) { _db = db; _a = a; _qr = qr; _points = points; _clock = clock; }


    private async Task StaffAsync(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden("Attendance is managed by staff.");
    }


    private async Task<AttendancePolicy> PolicyAsync(Guid familyId, CancellationToken ct) => await _db.AttendancePolicies.FirstOrDefaultAsync(p => p.FamilyId == familyId, ct) ?? new AttendancePolicy { FamilyId = familyId };

    public async Task<PagedResult<SessionDto>> Sessions(Guid familyId, PageQuery p, Guid? groupId, string? status, DateTime? from, DateTime? to, CancellationToken ct)
    {
        await StaffAsync(familyId, ct);
        var gids = await _a.GroupIdsInScopeAsync(familyId, ct);
        var q = _db.AttendanceSessions.Where(s => s.FamilyId == familyId && gids.Contains(s.GroupId));
        if (groupId.HasValue) q = q.Where(s => s.GroupId == groupId);
        if (!string.IsNullOrWhiteSpace(status)) q = q.Where(s => s.Status == status);
        if (from.HasValue) q = q.Where(s => s.ScheduledAt >= from); if (to.HasValue) q = q.Where(s => s.ScheduledAt < to);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(s => EF.Functions.Like(s.Title, Text.Like(p.Q!), "\\"));
        var sort = new Dictionary<string, System.Linq.Expressions.Expression<Func<AttendanceSession, object?>>> { ["scheduledAt"] = s => s.ScheduledAt, ["title"] = s => s.Title };
        q = q.OrderByKey(p, sort, "scheduledAt", true);
        return await q.ToPagedAsync(p, ToDto(), ct);
    }


    private System.Linq.Expressions.Expression<Func<AttendanceSession, SessionDto>> ToDto()
    {
        var now = DateTime.UtcNow;
        return s => new SessionDto(s.Id, s.GroupId, _db.Groups.Where(g => g.Id == s.GroupId).Select(g => g.Name).FirstOrDefault() ?? "", s.Title, s.ScheduledAt, s.Status,
            _db.AttendanceRecords.Count(r => r.SessionId == s.Id && r.Status == "present"), _db.AttendanceRecords.Count(r => r.SessionId == s.Id && r.Status == "late"), _db.AttendanceRecords.Count(r => r.SessionId == s.Id && r.Status == "excused"),
            _db.GroupAssignments.Count(a => a.GroupId == s.GroupId && a.AssignmentRole == "student" && (a.To == null || a.To > now) && _db.Users.Any(u => u.Id == a.UserId && u.Status == "active")), s.TitleEn, _db.Groups.Where(g => g.Id == s.GroupId).Select(g => g.NameEn).FirstOrDefault());
    }

    public async Task<ApiResult> CreateSession(Guid familyId, SessionWrite w, CancellationToken ct)
    {
        await StaffAsync(familyId, ct);
        var gids = await _a.GroupIdsInScopeAsync(familyId, ct);
        if (!await gids.AnyAsync(g => g == w.GroupId, ct)) throw ApiException.Validation("groupId", "Group not found in your scope.");
        var s = new AttendanceSession { FamilyId = familyId, GroupId = w.GroupId, Title = w.Title.Trim(), TitleEn = string.IsNullOrWhiteSpace(w.TitleEn) ? null : w.TitleEn.Trim(), ScheduledAt = w.ScheduledAt.ToUniversalTime(), CreatedBy = _a.UserId };
        _db.AttendanceSessions.Add(s); await _db.SaveChangesAsync(ct);
        var dto = await _db.AttendanceSessions.Where(x => x.Id == s.Id).Select(ToDto()).FirstAsync(ct);
        return Created($"api/v1/families/{familyId}/attendance/sessions/{s.Id}", dto);
    }

    public async Task<SessionDetailDto> Session(Guid familyId, Guid sessionId, CancellationToken ct)
    {
        var s = await LoadSessionAsync(familyId, sessionId, ct);
        var now = DateTime.UtcNow;
        var roster = await (from a in _db.GroupAssignments where a.GroupId == s.GroupId && a.AssignmentRole == "student" && (a.To == null || a.To > now)
                            join u in _db.Users on a.UserId equals u.Id
                            where u.Status == "active"
                            join r in _db.AttendanceRecords.Where(x => x.SessionId == sessionId) on u.Id equals r.StudentId into rr from r in rr.DefaultIfEmpty()
                            orderby u.FullName
                            select new RosterRow(u.Id, u.DisplayName ?? u.FullName, u.Avatar, r == null ? null : r.Status, r == null ? null : r.Method, r == null ? null : r.RecordedAt)).ToListAsync(ct);
        var dto = await _db.AttendanceSessions.Where(x => x.Id == sessionId).Select(ToDto()).FirstAsync(ct);
        return new SessionDetailDto(dto, roster);
    }

    public async Task<ApiResult> Close(Guid familyId, Guid sessionId, CancellationToken ct)
    {
        var s = await LoadSessionAsync(familyId, sessionId, ct); s.Status = "closed"; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> Reopen(Guid familyId, Guid sessionId, CancellationToken ct)
    {
        var s = await LoadSessionAsync(familyId, sessionId, ct); s.Status = "open"; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ScanResultDto> Mark(Guid familyId, Guid sessionId, Guid studentId, MarkRequest r, CancellationToken ct)
    {
        if (!Statuses.Contains(r.Status)) throw ApiException.Validation("status", "Status must be present, late, absent or excused.");
        var s = await LoadSessionAsync(familyId, sessionId, ct);
        await _a.EnsureStudentAsync(studentId, familyId, ct);
        var policy = await PolicyAsync(familyId, ct);
        if (!policy.AllowOtherClassStudents && !await InGroupAsync(studentId, s.GroupId, ct)) throw ApiException.Validation("studentId", "The student does not belong to this session's group.");
        var rec = await UpsertAsync(s, studentId, r.Status, "manual", ct);
        var pts = await ApplyPointsAsync(s, rec, policy, ct);
        var name = await _db.Users.Where(u => u.Id == studentId).Select(u => u.DisplayName ?? u.FullName).FirstAsync(ct);
        return new ScanResultDto(rec.Id, studentId, name, rec.Status, pts);
    }

    public async Task<QrDto> MyQr(CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students have a QR code.");
        var fam = s.FamilyIds.FirstOrDefault();
        var policy = await PolicyAsync(fam, ct);
        var now = _clock.UtcNow;
        return new QrDto(s.UserId, _qr.Issue(s.UserId, now), now, now.AddSeconds(policy.QrValiditySeconds));
    }

    public async Task<ScanResultDto> Scan(ScanRequest r, CancellationToken ct)
    {
        var session = await _db.AttendanceSessions.FirstOrDefaultAsync(x => x.Id == r.SessionId, ct) ?? throw ApiException.NotFound("Session");
        var s = await LoadSessionAsync(session.FamilyId, session.Id, ct);
        if (s.Status == "closed") throw ApiException.Conflict("The session is closed.", "session_closed");
        var policy = await PolicyAsync(s.FamilyId, ct);
        var now = _clock.UtcNow;
        var studentId = _qr.Verify(r.Token, policy.QrValiditySeconds, now);
        var student = await _db.Users.FirstOrDefaultAsync(u => u.Id == studentId && u.Role == Roles.Student && u.Status == "active", ct) ?? throw ApiException.NotFound("Student");
        if (!await _db.FamilyMembers.AnyAsync(m => m.UserId == studentId && m.FamilyId == s.FamilyId, ct)) throw ApiException.NotFound("Student");
        if (!policy.AllowOtherClassStudents && !await InGroupAsync(studentId, s.GroupId, ct)) throw ApiException.Validation("token", "This student belongs to another group.");
        if (await _db.AttendanceRecords.AnyAsync(x => x.SessionId == s.Id && x.StudentId == studentId, ct)) throw ApiException.Conflict("Attendance was already recorded for this student.", "duplicate_attendance");
        var status = AttendanceRules.StatusFor(s.ScheduledAt, now, policy.LateAfterMinutes);
        var rec = await UpsertAsync(s, studentId, status, "qr", ct);
        var pts = await ApplyPointsAsync(s, rec, policy, ct);
        return new ScanResultDto(rec.Id, studentId, student.DisplayName ?? student.FullName, rec.Status, pts);
    }

    public async Task<PagedResult<MyAttendanceDto>> MyHistory(PageQuery p, CancellationToken ct)
    {
        var me = _a.UserId;
        var q = from r in _db.AttendanceRecords where r.StudentId == me join s in _db.AttendanceSessions on r.SessionId equals s.Id orderby s.ScheduledAt descending select new { r, s };
        return await q.ToPagedAsync(p, x => new MyAttendanceDto(x.s.Id, x.s.Title, x.s.ScheduledAt, x.r.Status, x.s.TitleEn), ct);
    }

    public async Task<PolicyDto> GetPolicy(Guid familyId, CancellationToken ct)
    {
        await StaffAsync(familyId, ct); var p = await PolicyAsync(familyId, ct);
        return new PolicyDto(p.LateAfterMinutes, p.PointsForPresent, p.PointsForLate, p.QrValiditySeconds, p.AllowOtherClassStudents);
    }

    public async Task<PolicyDto> SetPolicy(Guid familyId, PolicyDto w, CancellationToken ct)
    {
        await StaffAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (s.Role is not (Roles.Admin or Roles.Secretary)) throw ApiException.Forbidden();
        if (w.LateAfterMinutes < 0 || w.PointsForLate < 0 || w.PointsForPresent < 0 || w.QrValiditySeconds is < 10 or > 3600) throw ApiException.Validation("policy", "Values out of range (qrValiditySeconds 10..3600, others >= 0).");
        var p = await _db.AttendancePolicies.FirstOrDefaultAsync(x => x.FamilyId == familyId, ct);
        if (p == null) { p = new AttendancePolicy { FamilyId = familyId }; _db.AttendancePolicies.Add(p); }
        p.LateAfterMinutes = w.LateAfterMinutes; p.PointsForPresent = w.PointsForPresent; p.PointsForLate = w.PointsForLate; p.QrValiditySeconds = w.QrValiditySeconds; p.AllowOtherClassStudents = w.AllowOtherClassStudents;
        await _db.SaveChangesAsync(ct); return w;
    }

    public async Task<AttendanceSummaryDto> Summary(Guid familyId, DateTime? from, DateTime? to, CancellationToken ct)
    {
        await StaffAsync(familyId, ct);
        var gids = await _a.GroupIdsInScopeAsync(familyId, ct);
        var sessions = _db.AttendanceSessions.Where(s => s.FamilyId == familyId && gids.Contains(s.GroupId));
        if (from.HasValue) sessions = sessions.Where(s => s.ScheduledAt >= from); if (to.HasValue) sessions = sessions.Where(s => s.ScheduledAt < to);
        var recs = _db.AttendanceRecords.Where(r => sessions.Any(s => s.Id == r.SessionId));
        var by = await recs.GroupBy(r => r.Status).Select(g => new { g.Key, N = g.Count() }).ToListAsync(ct);
        int N(string k) => by.FirstOrDefault(x => x.Key == k)?.N ?? 0;
        var total = by.Sum(x => x.N);
        return new AttendanceSummaryDto(await sessions.CountAsync(ct), total, N("present"), N("late"), N("absent"), N("excused"), total == 0 ? null : (double)(N("present") + N("late")) / total);
    }


    // ------------------------------------------------------------------ helpers
    private async Task<AttendanceSession> LoadSessionAsync(Guid familyId, Guid sessionId, CancellationToken ct)
    {
        await StaffAsync(familyId, ct);
        var s = await _db.AttendanceSessions.FirstOrDefaultAsync(x => x.Id == sessionId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Session");
        var gids = await _a.GroupIdsInScopeAsync(familyId, ct);
        if (!await gids.AnyAsync(g => g == s.GroupId, ct)) throw ApiException.NotFound("Session");
        return s;
    }


    private Task<bool> InGroupAsync(Guid studentId, Guid groupId, CancellationToken ct) => _db.GroupAssignments.AnyAsync(a => a.UserId == studentId && a.GroupId == groupId && a.AssignmentRole == "student" && a.To == null && _db.Users.Any(u => u.Id == studentId && u.Status == "active"), ct);


    private async Task<AttendanceRecord> UpsertAsync(AttendanceSession s, Guid studentId, string status, string method, CancellationToken ct)
    {
        var rec = await _db.AttendanceRecords.FirstOrDefaultAsync(x => x.SessionId == s.Id && x.StudentId == studentId, ct);
        if (rec == null) { rec = new AttendanceRecord { SessionId = s.Id, StudentId = studentId, Status = status, Method = method, RecordedBy = _a.UserId, CreatedBy = _a.UserId }; _db.AttendanceRecords.Add(rec); }
        else { rec.Status = status; rec.Method = method; rec.RecordedBy = _a.UserId; rec.RecordedAt = DateTime.UtcNow; }
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateException) { throw ApiException.Conflict("Attendance was already recorded for this student.", "duplicate_attendance"); }
        return rec;
    }


    /// <summary>Idempotent: the awarded total for this record is brought to the policy amount for the current status.</summary>
    private async Task<int> ApplyPointsAsync(AttendanceSession s, AttendanceRecord rec, AttendancePolicy policy, CancellationToken ct)
    {
        var target = AttendanceRules.PointsFor(rec.Status, policy);
        var awarded = await _db.PointsTransactions.Where(t => t.SourceType == "attendance" && t.SourceId == rec.Id).SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var delta = target - awarded;
        if (delta != 0) await _points.AwardAsync(s.FamilyId, rec.StudentId, delta, delta > 0 ? $"Attendance: {s.Title}" : $"Attendance correction: {s.Title}", "attendance", rec.Id, _a.UserId, ct, delta > 0 ? $"Attendance: {s.TitleEn ?? s.Title}" : $"Attendance correction: {s.TitleEn ?? s.Title}");
        return target;
    }
}
