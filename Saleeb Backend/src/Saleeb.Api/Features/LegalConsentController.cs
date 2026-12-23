using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Features;

namespace Saleeb.Api.Features;

public sealed record LegalConsentStatusDto(
    string CurrentVersion,
    IReadOnlyList<LegalConsentItemDto> Consents,
    bool IsCurrent);

public sealed record LegalConsentItemDto(string DocumentKey, string Version, DateTime AcceptedAt, string Source, bool IsCurrent);

public sealed record LegalConsentWrite(
    [property: System.ComponentModel.DataAnnotations.Required, System.ComponentModel.DataAnnotations.StringLength(32)] string Version,
    [property: System.ComponentModel.DataAnnotations.StringLength(200)] string? GuardianName = null,
    [property: System.ComponentModel.DataAnnotations.RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Guardian phone must be 8-15 digits.")] string? GuardianPhone = null);

/// <summary>Authenticated consent status, acceptance of the current legal version and withdrawal.</summary>
[ApiController, Route("api/v1/legal/consents"), Authorize, Produces("application/json")]
public sealed class LegalConsentController : ControllerBase
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly LegalOptions _legal;

    public LegalConsentController(IAppDbContext db, IAccessService a, LegalOptions legal)
    {
        _db = db;
        _a = a;
        _legal = legal;
    }

    [HttpGet("me"), ProducesResponseType(typeof(LegalConsentStatusDto), 200)]
    public async Task<LegalConsentStatusDto> Me(CancellationToken ct)
    {
        var me = _a.UserId;
        var rows = await _db.UserConsents.AsNoTracking().Where(x => x.UserId == me)
            .OrderByDescending(x => x.AcceptedAt).ToListAsync(ct);
        var items = rows.GroupBy(x => x.DocumentKey).Select(g => g.First())
            .Select(x => new LegalConsentItemDto(x.DocumentKey, x.Version, x.AcceptedAt, x.Source, x.Version == _legal.Version))
            .ToList();
        var current = LegalDocuments.All.All(d => items.Any(i => i.DocumentKey == d.Key && i.IsCurrent));
        return new LegalConsentStatusDto(_legal.Version, items, current);
    }

    [HttpPost(""), ProducesResponseType(typeof(LegalConsentStatusDto), 200)]
    public async Task<LegalConsentStatusDto> Accept(LegalConsentWrite w, CancellationToken ct)
    {
        if (!string.Equals(w.Version?.Trim(), _legal.Version, StringComparison.Ordinal))
            throw ApiException.Validation("version", "The legal documents changed. Review and accept the current version.");
        var scope = await _a.ScopeAsync(ct);
        var me = scope.UserId;
        var now = DateTime.UtcNow;
        var existing = await _db.UserConsents.Where(x => x.UserId == me && x.Version == _legal.Version)
            .Select(x => x.DocumentKey).ToListAsync(ct);
        foreach (var doc in LegalDocuments.All)
        {
            if (existing.Contains(doc.Key, StringComparer.OrdinalIgnoreCase)) continue;
            _db.UserConsents.Add(new UserConsent
            {
                UserId = me,
                DocumentKey = doc.Key,
                Version = _legal.Version,
                AcceptedAt = now,
                Source = "settings",
                GuardianName = string.IsNullOrWhiteSpace(w.GuardianName) ? null : w.GuardianName.Trim(),
                GuardianPhone = string.IsNullOrWhiteSpace(w.GuardianPhone) ? null : w.GuardianPhone.Trim(),
            });
        }
        _db.AuditLogs.Add(new AuditLog { ActorId = me, Action = "legal.consent.accept", Entity = "User", EntityId = me.ToString(), Detail = _legal.Version });
        await _db.SaveChangesAsync(ct);
        return await Me(ct);
    }

    [HttpDelete("me")]
    public async Task<IActionResult> Withdraw(CancellationToken ct)
    {
        var me = _a.UserId;
        await _db.UserConsents.Where(x => x.UserId == me).ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = me, Action = "legal.consent.withdraw", Entity = "User", EntityId = me.ToString(), Detail = _legal.Version });
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }
}
