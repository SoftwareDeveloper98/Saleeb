using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Queries.GetPolicy;

public sealed class GetAttendancePolicyAuthorizer(AttendanceSupport support) : IRequestAuthorizer<GetAttendancePolicyQuery>
{
    public Task AuthorizeAsync(GetAttendancePolicyQuery request, CancellationToken ct) => support.EnsureStaffAsync(request.FamilyId, ct);
}
