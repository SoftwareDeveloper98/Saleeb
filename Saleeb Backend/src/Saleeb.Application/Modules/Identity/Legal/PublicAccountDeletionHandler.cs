using System.Text.Json;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Identity;

public sealed record PublicAccountDeletionRecordRequest(string NationalId, string FullName, string Contact, string? Reason) : IRequest<bool>;

public sealed class PublicAccountDeletionRecordHandler(IIdentityDbContext db, ILogger<PublicAccountDeletionRecordHandler> log)
    : IRequestHandler<PublicAccountDeletionRecordRequest, bool>
{
    public async Task<bool> Handle(PublicAccountDeletionRecordRequest request, CancellationToken ct)
    {
        var detail = JsonSerializer.Serialize(new
        {
            nationalId = request.NationalId,
            fullName = request.FullName,
            contact = request.Contact,
            reason = request.Reason,
            source = "public-web",
        });
        db.AuditLogs.Add(new AuditLog
        {
            Action = "account.deletion_request",
            Entity = "User",
            Detail = detail,
            At = DateTime.UtcNow,
        });
        await db.SaveChangesAsync(ct);
        log.LogInformation("Public account deletion request recorded.");
        return true;
    }
}
