using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Identity;

namespace Saleeb.Api.Features;

public sealed record LegalConsentWrite(
    [property: System.ComponentModel.DataAnnotations.Required, System.ComponentModel.DataAnnotations.StringLength(32)] string Version,
    [property: System.ComponentModel.DataAnnotations.StringLength(200)] string? GuardianName = null,
    [property: System.ComponentModel.DataAnnotations.RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Guardian phone must be 8-15 digits.")] string? GuardianPhone = null);

/// <summary>Authenticated consent status, acceptance of the current legal version and withdrawal.</summary>
[ApiController, Route("api/v1/legal/consents"), Authorize, Produces("application/json")]
public sealed class LegalConsentController : ControllerBase
{
    private readonly IMessenger _messenger;

    public LegalConsentController(IMessenger messenger) => _messenger = messenger;

    [HttpGet("me"), ProducesResponseType(typeof(LegalConsentStatusDto), 200)]
    public async Task<LegalConsentStatusDto> Me(CancellationToken ct) =>
        await _messenger.Send(new LegalConsentMeRequest(), ct);

    [HttpPost(""), ProducesResponseType(typeof(LegalConsentStatusDto), 200)]
    public async Task<LegalConsentStatusDto> Accept(LegalConsentWrite w, CancellationToken ct) =>
        await _messenger.Send(new LegalConsentAcceptRequest(w.Version, w.GuardianName, w.GuardianPhone), ct);

    [HttpDelete("me")]
    public async Task<IActionResult> Withdraw(CancellationToken ct)
    {
        await _messenger.Send(new LegalConsentWithdrawRequest(), ct);
        return NoContent();
    }
}
