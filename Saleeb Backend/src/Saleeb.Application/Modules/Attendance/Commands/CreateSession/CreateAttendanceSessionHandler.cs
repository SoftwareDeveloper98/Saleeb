using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.CreateSession;

public sealed class CreateAttendanceSessionHandler(IAttendanceDbContext db, IAccessService access, AttendanceSupport support)
    : ICommandHandler<CreateAttendanceSessionCommand, ApiResult>
{
    public async Task<ApiResult> Handle(CreateAttendanceSessionCommand request, CancellationToken ct)
    {
        var write = request.Write;
        var session = new AttendanceSession
        {
            FamilyId = request.FamilyId,
            GroupId = write.GroupId,
            Title = write.Title.Trim(),
            TitleEn = string.IsNullOrWhiteSpace(write.TitleEn) ? null : write.TitleEn.Trim(),
            ScheduledAt = write.ScheduledAt.ToUniversalTime(),
            CreatedBy = access.UserId,
        };
        db.AttendanceSessions.Add(session);
        await db.SaveChangesAsync(ct);
        var dto = await db.AttendanceSessions.Where(x => x.Id == session.Id).Select(support.SessionProjection()).FirstAsync(ct);
        return ApiResult.Created($"api/v1/families/{request.FamilyId}/attendance/sessions/{session.Id}", dto);
    }
}
