using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Attendance;

/// <summary>Shared attendance guards, session/policy lookups, projection and idempotent record + points write.</summary>
public sealed class AttendanceSupport
{
    private readonly IAttendanceDbContext _db;
    private readonly IAccessService _access;
    private readonly IPointsService _points;
    private readonly IClock _clock;

    public AttendanceSupport(IAttendanceDbContext db, IAccessService access, IPointsService points, IClock clock)
    {
        _db = db;
        _access = access;
        _points = points;
        _clock = clock;
    }

    public IAttendanceDbContext Db => _db;
    public IAccessService Access => _access;

    public async Task EnsureStaffAsync(Guid familyId, CancellationToken ct)
    {
        await _access.EnsureFamilyAsync(familyId, ct);
        var scope = await _access.ScopeAsync(ct);
        if (scope.IsStudent) throw ApiException.Forbidden("Attendance is managed by staff.");
    }

    public async Task<AttendancePolicy> LoadPolicyAsync(Guid familyId, CancellationToken ct) =>
        await _db.AttendancePolicies.FirstOrDefaultAsync(p => p.FamilyId == familyId, ct) ?? new AttendancePolicy { FamilyId = familyId };

    public async Task<AttendanceSession> LoadSessionAsync(Guid familyId, Guid sessionId, CancellationToken ct)
    {
        await EnsureStaffAsync(familyId, ct);
        return await LoadSessionForStaffAsync(familyId, sessionId, ct);
    }

    /// <summary>Loads a session after the request pipeline has already verified the caller is staff in the family.</summary>
    public async Task<AttendanceSession> LoadSessionForStaffAsync(Guid familyId, Guid sessionId, CancellationToken ct)
    {
        var session = await _db.AttendanceSessions.FirstOrDefaultAsync(x => x.Id == sessionId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Session");
        var groupIds = await _access.GroupIdsInScopeAsync(familyId, ct);
        if (!await groupIds.AnyAsync(g => g == session.GroupId, ct)) throw ApiException.NotFound("Session");
        return session;
    }

    public Task<bool> InGroupAsync(Guid studentId, Guid groupId, CancellationToken ct) =>
        _db.GroupAssignments.AnyAsync(a => a.UserId == studentId && a.GroupId == groupId && a.AssignmentRole == "student" && a.To == null && _db.Users.Any(u => u.Id == studentId && u.Status == "active"), ct);

    public Expression<Func<AttendanceSession, SessionDto>> SessionProjection()
    {
        var now = _clock.UtcNow;
        var db = _db;
        return s => new SessionDto(s.Id, s.GroupId, db.Groups.Where(g => g.Id == s.GroupId).Select(g => g.Name).FirstOrDefault() ?? "", s.Title, s.ScheduledAt, s.Status,
            db.AttendanceRecords.Count(r => r.SessionId == s.Id && r.Status == AttendanceStatuses.Present), db.AttendanceRecords.Count(r => r.SessionId == s.Id && r.Status == AttendanceStatuses.Late), db.AttendanceRecords.Count(r => r.SessionId == s.Id && r.Status == AttendanceStatuses.Excused),
            db.GroupAssignments.Count(a => a.GroupId == s.GroupId && a.AssignmentRole == "student" && (a.To == null || a.To > now) && db.Users.Any(u => u.Id == a.UserId && u.Status == "active")), s.TitleEn, db.Groups.Where(g => g.Id == s.GroupId).Select(g => g.NameEn).FirstOrDefault());
    }

    /// <summary>Writes the attendance record and reconciles its points ledger inside the caller's request transaction.</summary>
    public async Task<(AttendanceRecord Record, int Points)> RecordAndAwardAsync(AttendanceSession session, Guid studentId, string status, string method, AttendancePolicy policy, CancellationToken ct)
    {
        var rec = await UpsertAsync(session.Id, studentId, status, method, ct);
        var target = AttendanceRules.PointsFor(rec.Status, policy);
        var awarded = await _points.AwardedForSourceAsync(rec.Id, "attendance", ct);
        var delta = target - awarded;
        if (delta != 0)
            await _points.AwardAsync(session.FamilyId, rec.StudentId, delta, delta > 0 ? $"Attendance: {session.Title}" : $"Attendance correction: {session.Title}", "attendance", rec.Id, _access.UserId, ct, delta > 0 ? $"Attendance: {session.TitleEn ?? session.Title}" : $"Attendance correction: {session.TitleEn ?? session.Title}");
        return (rec, target);
    }

    private async Task<AttendanceRecord> UpsertAsync(Guid sessionId, Guid studentId, string status, string method, CancellationToken ct)
    {
        var rec = await _db.AttendanceRecords.FirstOrDefaultAsync(x => x.SessionId == sessionId && x.StudentId == studentId, ct);
        if (rec == null)
        {
            rec = new AttendanceRecord { SessionId = sessionId, StudentId = studentId, Status = status, Method = method, RecordedBy = _access.UserId, CreatedBy = _access.UserId };
            _db.AttendanceRecords.Add(rec);
        }
        else
        {
            rec.Status = status;
            rec.Method = method;
            rec.RecordedBy = _access.UserId;
            rec.RecordedAt = _clock.UtcNow;
        }
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateException ex) when (PersistenceErrors.IsUniqueViolation(ex))
        {
            throw ApiException.Conflict("Attendance was already recorded for this student.", "duplicate_attendance");
        }
        return rec;
    }
}
