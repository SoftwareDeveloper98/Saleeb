using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.MarkAttendance;

public sealed class MarkAttendanceHandler(IAttendanceDbContext db, IAccessService access, AttendanceSupport support)
    : ICommandHandler<MarkAttendanceCommand, ScanResultDto>
{
    public async Task<ScanResultDto> Handle(MarkAttendanceCommand command, CancellationToken ct)
    {
        if (!AttendanceStatuses.IsValid(command.Request.Status)) throw ApiException.Validation("status", "Status must be present, late, absent or excused.");
        var session = await support.LoadSessionAsync(command.FamilyId, command.SessionId, ct);
        await access.EnsureStudentAsync(command.StudentId, command.FamilyId, ct);
        var policy = await support.LoadPolicyAsync(command.FamilyId, ct);
        if (!policy.AllowOtherClassStudents && !await support.InGroupAsync(command.StudentId, session.GroupId, ct))
            throw ApiException.Validation("studentId", "The student does not belong to this session's group.");
        var (record, points) = await support.RecordAndAwardAsync(session, command.StudentId, command.Request.Status, "manual", policy, ct);
        var name = await db.Users.Where(u => u.Id == command.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstAsync(ct);
        return new ScanResultDto(record.Id, command.StudentId, name, record.Status, points);
    }
}
