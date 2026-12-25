using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.CloseSession;

public sealed class CloseAttendanceSessionHandler(IAttendanceDbContext db, AttendanceSupport support)
    : ICommandHandler<CloseAttendanceSessionCommand, ApiResult>
{
    public async Task<ApiResult> Handle(CloseAttendanceSessionCommand request, CancellationToken ct)
    {
        var session = await support.LoadSessionForStaffAsync(request.FamilyId, request.SessionId, ct);
        session.Status = AttendanceSessionStatuses.Closed;
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}
