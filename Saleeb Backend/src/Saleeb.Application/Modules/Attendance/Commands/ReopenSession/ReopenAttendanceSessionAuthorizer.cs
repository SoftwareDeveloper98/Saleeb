using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.ReopenSession;

public sealed class ReopenAttendanceSessionAuthorizer(AttendanceSupport support) : IRequestAuthorizer<ReopenAttendanceSessionCommand>
{
    public Task AuthorizeAsync(ReopenAttendanceSessionCommand request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
