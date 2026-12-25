using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetMyQr;

public sealed class GetMyQrHandler(IAccessService access, IQrTokenService qr, IClock clock, AttendanceSupport support)
    : IQueryHandler<GetMyQrQuery, QrDto>
{
    public async Task<QrDto> Handle(GetMyQrQuery request, CancellationToken ct)
    {
        var scope = await access.ScopeAsync(ct);
        if (!scope.IsStudent) throw ApiException.Forbidden("Only students have a QR code.");
        var familyId = scope.FamilyIds.FirstOrDefault();
        var policy = await support.LoadPolicyAsync(familyId, ct);
        var now = clock.UtcNow;
        return new QrDto(scope.UserId, qr.Issue(scope.UserId, now), now, now.AddSeconds(policy.QrValiditySeconds));
    }
}
