using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSessions;

public sealed class GetSessionsAuthorizer(AttendanceSupport support) : IRequestAuthorizer<GetSessionsQuery>
{
    public Task AuthorizeAsync(GetSessionsQuery request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
