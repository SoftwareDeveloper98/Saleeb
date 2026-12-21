using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.Text.Json;

namespace Saleeb.Api.Features;

/// <summary>First-run onboarding pages (app-wide). Reading the published config needs no sign-in (it is shown before login); every change is administrator-only.</summary>
[ApiController, Route("api/v1/onboarding"), Produces("application/json")]
public sealed class OnboardingController : ControllerBase
{
    private readonly IOnboardingService _s;
    public OnboardingController(IOnboardingService s) { _s = s; }

    /// <summary>The published config, or 204 when none was published (the app then uses its built-in pages).</summary>
    [HttpGet, AllowAnonymous]
    public async Task<IActionResult> Published(CancellationToken ct) { var p = await _s.Published(ct); return p.HasValue ? Ok(p.Value) : NoContent(); }

    /// <summary>The draft (or the published copy when there is no draft) and whether the draft differs from the published one. 204 when nothing exists.</summary>
    [HttpGet("draft"), Authorize]
    public async Task<IActionResult> Draft(CancellationToken ct) { var d = await _s.Draft(ct); return d == null ? NoContent() : Ok(d); }

    [HttpPut("draft"), Authorize, ProducesResponseType(typeof(OnboardingDraftDto), 200)]
    public async Task<OnboardingDraftDto> SaveDraft([FromBody] JsonElement config, CancellationToken ct) => await _s.SaveDraft(config, ct);

    [HttpPost("publish"), Authorize]
    public async Task<JsonElement> Publish(CancellationToken ct) => await _s.Publish(ct);

    [HttpDelete("draft"), Authorize]
    public async Task<IActionResult> Discard(CancellationToken ct) => (await _s.Discard(ct)).ToActionResult();

    [HttpPost("reset"), Authorize]
    public async Task<IActionResult> Reset(CancellationToken ct) => (await _s.Reset(ct)).ToActionResult();
}
