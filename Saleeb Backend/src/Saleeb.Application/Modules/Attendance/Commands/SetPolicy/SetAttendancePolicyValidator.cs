using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.SetPolicy;

public sealed class SetAttendancePolicyValidator : IRequestValidator<SetAttendancePolicyCommand>
{
    public Task<IReadOnlyList<RequestValidationError>> ValidateAsync(SetAttendancePolicyCommand request, CancellationToken ct)
    {
        var policy = request.Policy;
        IReadOnlyList<RequestValidationError> errors =
            policy.LateAfterMinutes < 0 || policy.PointsForLate < 0 || policy.PointsForPresent < 0 || policy.QrValiditySeconds is < 10 or > 3600
                ? [new RequestValidationError("policy", "Values out of range (qrValiditySeconds 10..3600, others >= 0).")]
                : Array.Empty<RequestValidationError>();
        return Task.FromResult(errors);
    }
}
