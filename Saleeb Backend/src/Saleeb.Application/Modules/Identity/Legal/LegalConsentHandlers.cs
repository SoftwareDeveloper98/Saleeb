using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;

namespace Saleeb.Application.Modules.Identity;

public sealed record LegalConsentMeRequest : IRequest<LegalConsentStatusDto>;
public sealed class LegalConsentMeHandler(IIdentityDbContext db, IAccessService access, LegalOptions legal)
    : IRequestHandler<LegalConsentMeRequest, LegalConsentStatusDto>
{
    public async Task<LegalConsentStatusDto> Handle(LegalConsentMeRequest request, CancellationToken ct) => await ReadAsync(db, access, legal, access.UserId, ct);

    internal static async Task<LegalConsentStatusDto> ReadAsync(IIdentityDbContext db, IAccessService access, LegalOptions legal, Guid userId, CancellationToken ct)
    {
        var rows = await db.UserConsents.AsNoTracking().Where(x => x.UserId == userId)
            .OrderByDescending(x => x.AcceptedAt).ToListAsync(ct);
        var items = rows.GroupBy(x => x.DocumentKey).Select(g => g.First())
            .Select(x => new LegalConsentItemDto(x.DocumentKey, x.Version, x.AcceptedAt, x.Source, x.Version == legal.Version))
            .ToList();
        var current = LegalDocuments.All.All(d => items.Any(i => i.DocumentKey == d.Key && i.IsCurrent));
        return new LegalConsentStatusDto(legal.Version, items, current);
    }
}

public sealed record LegalConsentAcceptRequest(string? Version, string? GuardianName = null, string? GuardianPhone = null) : IRequest<LegalConsentStatusDto>;
public sealed class LegalConsentAcceptHandler(IIdentityDbContext db, IAccessService access, LegalOptions legal)
    : IRequestHandler<LegalConsentAcceptRequest, LegalConsentStatusDto>
{
    public async Task<LegalConsentStatusDto> Handle(LegalConsentAcceptRequest request, CancellationToken ct)
    {
        if (!string.Equals(request.Version?.Trim(), legal.Version, StringComparison.Ordinal))
            throw ApiException.Validation("version", "The legal documents changed. Review and accept the current version.");
        var scope = await access.ScopeAsync(ct);
        var me = scope.UserId;
        var now = DateTime.UtcNow;
        var existing = await db.UserConsents.Where(x => x.UserId == me && x.Version == legal.Version)
            .Select(x => x.DocumentKey).ToListAsync(ct);
        foreach (var doc in LegalDocuments.All)
        {
            if (existing.Contains(doc.Key, StringComparer.OrdinalIgnoreCase)) continue;
            db.UserConsents.Add(new UserConsent
            {
                UserId = me,
                DocumentKey = doc.Key,
                Version = legal.Version,
                AcceptedAt = now,
                Source = "settings",
                GuardianName = string.IsNullOrWhiteSpace(request.GuardianName) ? null : request.GuardianName.Trim(),
                GuardianPhone = string.IsNullOrWhiteSpace(request.GuardianPhone) ? null : request.GuardianPhone.Trim(),
            });
        }
        db.AuditLogs.Add(new AuditLog { ActorId = me, Action = "legal.consent.accept", Entity = "User", EntityId = me.ToString(), Detail = legal.Version });
        await db.SaveChangesAsync(ct);
        return await LegalConsentMeHandler.ReadAsync(db, access, legal, me, ct);
    }
}

public sealed record LegalConsentWithdrawRequest : IRequest<bool>;
public sealed class LegalConsentWithdrawHandler(IIdentityDbContext db, IAccessService access, LegalOptions legal)
    : IRequestHandler<LegalConsentWithdrawRequest, bool>
{
    public async Task<bool> Handle(LegalConsentWithdrawRequest request, CancellationToken ct)
    {
        var me = access.UserId;
        await db.UserConsents.Where(x => x.UserId == me).ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        db.AuditLogs.Add(new AuditLog { ActorId = me, Action = "legal.consent.withdraw", Entity = "User", EntityId = me.ToString(), Detail = legal.Version });
        await db.SaveChangesAsync(ct);
        return true;
    }
}
