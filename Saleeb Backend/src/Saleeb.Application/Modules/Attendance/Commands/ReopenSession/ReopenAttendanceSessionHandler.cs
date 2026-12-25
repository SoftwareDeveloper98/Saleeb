using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.ReopenSession;

public sealed class ReopenAttendanceSessionHandler(IAttendanceDbContext db, AttendanceSupport support)
    : ICommandHandler<ReopenAttendanceSessionCommand, ApiResult>
{
    public async Task<ApiResult> Handle(ReopenAttendanceSessionCommand request, CancellationToken ct)
    {
        var session = await support.LoadSessionForStaffAsync(request.FamilyId, request.SessionId, ct);
        session.Status = AttendanceSessionStatuses.Open;
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}
