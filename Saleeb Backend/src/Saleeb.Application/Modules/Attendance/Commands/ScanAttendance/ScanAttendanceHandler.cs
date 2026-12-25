using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.ScanAttendance;

public sealed class ScanAttendanceHandler(IAttendanceDbContext db, AttendanceSupport support, IQrTokenService qr, IClock clock)
    : ICommandHandler<ScanAttendanceCommand, ScanResultDto>
{
    public async Task<ScanResultDto> Handle(ScanAttendanceCommand command, CancellationToken ct)
    {
        var request = command.Request;
        var session = await db.AttendanceSessions.FirstOrDefaultAsync(x => x.Id == request.SessionId, ct) ?? throw ApiException.NotFound("Session");
        var scoped = await support.LoadSessionAsync(session.FamilyId, session.Id, ct);
        if (scoped.Status == AttendanceSessionStatuses.Closed) throw ApiException.Conflict("The session is closed.", "session_closed");
        var policy = await support.LoadPolicyAsync(scoped.FamilyId, ct);
        var now = clock.UtcNow;
        var studentId = qr.Verify(request.Token, policy.QrValiditySeconds, now);
        var student = await db.Users.FirstOrDefaultAsync(u => u.Id == studentId && u.Role == Roles.Student && u.Status == "active", ct) ?? throw ApiException.NotFound("Student");
        if (!await db.FamilyMembers.AnyAsync(m => m.UserId == studentId && m.FamilyId == scoped.FamilyId, ct)) throw ApiException.NotFound("Student");
        if (!policy.AllowOtherClassStudents && !await support.InGroupAsync(studentId, scoped.GroupId, ct))
            throw ApiException.Validation("token", "This student belongs to another group.");
        if (await db.AttendanceRecords.AnyAsync(x => x.SessionId == scoped.Id && x.StudentId == studentId, ct))
            throw ApiException.Conflict("Attendance was already recorded for this student.", "duplicate_attendance");
        var status = AttendanceRules.StatusFor(scoped.ScheduledAt, now, policy.LateAfterMinutes);
        var studentName = student.DisplayName ?? student.FullName;
        var (record, points) = await support.RecordAndAwardAsync(scoped, studentId, status, "qr", policy, ct);
        return new ScanResultDto(record.Id, studentId, studentName, record.Status, points);
    }
}
