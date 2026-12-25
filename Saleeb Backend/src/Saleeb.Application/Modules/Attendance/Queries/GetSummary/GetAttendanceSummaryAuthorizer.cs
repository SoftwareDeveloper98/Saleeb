using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSummary;

public sealed class GetAttendanceSummaryAuthorizer(AttendanceSupport support) : IRequestAuthorizer<GetAttendanceSummaryQuery>
{
    public Task AuthorizeAsync(GetAttendanceSummaryQuery request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
