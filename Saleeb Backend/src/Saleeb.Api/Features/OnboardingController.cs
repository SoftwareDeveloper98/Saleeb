using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.Text.Json;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Content;

namespace Saleeb.Api.Features;

/// <summary>First-run onboarding pages (app-wide). Reading the published config needs no sign-in (it is shown before login); every change is administrator-only.</summary>
[ApiController, Route("api/v1/onboarding"), Produces("application/json")]
public sealed class OnboardingController : ControllerBase
{
    private readonly IMessenger _m;

    public OnboardingController(IMessenger m) => _m = m;

    /// <summary>The published config, or 204 when none was published (the app then uses its built-in pages).</summary>
    [HttpGet, AllowAnonymous]
    public async Task<IActionResult> Published(CancellationToken ct) { var p = await _m.Send(new OnboardingPublishedRequest(), ct); return p.HasValue ? Ok(p.Value) : NoContent(); }

    /// <summary>The draft (or the published copy when there is no draft) and whether the draft differs from the published one. 204 when nothing exists.</summary>
    [HttpGet("draft"), Authorize]
    public async Task<IActionResult> Draft(CancellationToken ct) { var d = await _m.Send(new OnboardingDraftRequest(), ct); return d == null ? NoContent() : Ok(d); }

    [HttpPut("draft"), Authorize, ProducesResponseType(typeof(OnboardingDraftDto), 200)]
    public async Task<OnboardingDraftDto> SaveDraft([FromBody] JsonElement config, CancellationToken ct) => await _m.Send(new OnboardingSaveDraftRequest(config), ct);

    [HttpPost("publish"), Authorize]
    public async Task<JsonElement> Publish(CancellationToken ct) => await _m.Send(new OnboardingPublishRequest(), ct);

    [HttpDelete("draft"), Authorize]
    public async Task<IActionResult> Discard(CancellationToken ct) => (await _m.Send(new OnboardingDiscardRequest(), ct)).ToActionResult();

    [HttpPost("reset"), Authorize]
    public async Task<IActionResult> Reset(CancellationToken ct) => (await _m.Send(new OnboardingResetRequest(), ct)).ToActionResult();
}
