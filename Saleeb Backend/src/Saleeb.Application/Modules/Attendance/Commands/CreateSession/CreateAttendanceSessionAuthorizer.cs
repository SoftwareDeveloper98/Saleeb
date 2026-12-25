using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.CreateSession;

public sealed class CreateAttendanceSessionAuthorizer(AttendanceSupport support) : IRequestAuthorizer<CreateAttendanceSessionCommand>
{
    public Task AuthorizeAsync(CreateAttendanceSessionCommand request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
