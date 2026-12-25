using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.CreateSession;

public sealed class CreateAttendanceSessionValidator(IAccessService access) : IRequestValidator<CreateAttendanceSessionCommand>
{
    public async Task<IReadOnlyList<RequestValidationError>> ValidateAsync(CreateAttendanceSessionCommand request, CancellationToken ct)
    {
        var groupIds = await access.GroupIdsInScopeAsync(request.FamilyId, ct);
        if (await groupIds.AnyAsync(g => g == request.Write.GroupId, ct)) return Array.Empty<RequestValidationError>();
        return [new RequestValidationError("groupId", "Group not found in your scope.")];
    }
}
