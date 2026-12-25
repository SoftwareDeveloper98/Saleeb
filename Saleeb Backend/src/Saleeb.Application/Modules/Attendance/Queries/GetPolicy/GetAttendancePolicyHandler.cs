using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetPolicy;

public sealed class GetAttendancePolicyHandler(AttendanceSupport support)
    : IQueryHandler<GetAttendancePolicyQuery, PolicyDto>
{
    public async Task<PolicyDto> Handle(GetAttendancePolicyQuery request, CancellationToken ct)
    {
        var policy = await support.LoadPolicyAsync(request.FamilyId, ct);
        return new PolicyDto(policy.LateAfterMinutes, policy.PointsForPresent, policy.PointsForLate, policy.QrValiditySeconds, policy.AllowOtherClassStudents);
    }
}
