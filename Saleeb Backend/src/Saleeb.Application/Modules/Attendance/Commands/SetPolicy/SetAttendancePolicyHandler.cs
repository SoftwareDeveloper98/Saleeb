using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.SetPolicy;

public sealed class SetAttendancePolicyHandler(IAttendanceDbContext db)
    : ICommandHandler<SetAttendancePolicyCommand, PolicyDto>
{
    public async Task<PolicyDto> Handle(SetAttendancePolicyCommand request, CancellationToken ct)
    {
        var policy = await db.AttendancePolicies.FirstOrDefaultAsync(x => x.FamilyId == request.FamilyId, ct);
        if (policy == null)
        {
            policy = new AttendancePolicy { FamilyId = request.FamilyId };
            db.AttendancePolicies.Add(policy);
        }
        var write = request.Policy;
        policy.LateAfterMinutes = write.LateAfterMinutes;
        policy.PointsForPresent = write.PointsForPresent;
        policy.PointsForLate = write.PointsForLate;
        policy.QrValiditySeconds = write.QrValiditySeconds;
        policy.AllowOtherClassStudents = write.AllowOtherClassStudents;
        await db.SaveChangesAsync(ct);
        return write;
    }
}
