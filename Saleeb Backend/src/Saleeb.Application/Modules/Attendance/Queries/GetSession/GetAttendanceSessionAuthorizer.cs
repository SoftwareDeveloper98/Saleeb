using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSession;

public sealed class GetAttendanceSessionAuthorizer(AttendanceSupport support) : IRequestAuthorizer<GetAttendanceSessionQuery>
{
    public Task AuthorizeAsync(GetAttendanceSessionQuery request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
