using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.SetPolicy;

public sealed class SetAttendancePolicyAuthorizer(AttendanceSupport support, IAccessService access) : IRequestAuthorizer<SetAttendancePolicyCommand>
{
    public async Task AuthorizeAsync(SetAttendancePolicyCommand request, CancellationToken ct)
    {
        await support.EnsureStaffAsync(request.FamilyId, ct);
        var scope = await access.ScopeAsync(ct);
        if (scope.Role is not (Roles.Admin or Roles.Secretary)) throw ApiException.Forbidden();
    }
}
