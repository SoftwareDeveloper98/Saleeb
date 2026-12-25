using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.CloseSession;

public sealed class CloseAttendanceSessionAuthorizer(AttendanceSupport support) : IRequestAuthorizer<CloseAttendanceSessionCommand>
{
    public Task AuthorizeAsync(CloseAttendanceSessionCommand request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
