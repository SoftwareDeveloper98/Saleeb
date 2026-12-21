using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.Text.Json.Nodes;

namespace Saleeb.Api.Features;

/// <summary>Seasonal calendar, themes and words. Reading is public (the look applies before sign-in); changes are administrator-only.</summary>
[ApiController, Route("api/v1/seasons"), Produces("application/json")]
public sealed class SeasonsController : ControllerBase
{
    private readonly ISeasonsService _s;
    public SeasonsController(ISeasonsService s) { _s = s; }

    /// <summary>`{ seasons, themes, content, settings }`: the built-in catalog with the administrator's edits applied.</summary>
    [HttpGet, AllowAnonymous] public async Task<JsonObject> Catalog(CancellationToken ct) => await _s.Catalog(ct);

    [HttpPut("settings"), Authorize] public async Task<IActionResult> Settings([FromBody] JsonObject w, CancellationToken ct) => (await _s.SaveSettings(w, ct)).ToActionResult();
    [HttpPut("seasons/{id}"), Authorize] public async Task<IActionResult> SaveSeason(string id, [FromBody] JsonObject w, CancellationToken ct) => (await _s.SaveSeason(id, w, ct)).ToActionResult();
    [HttpDelete("seasons/{id}"), Authorize] public async Task<IActionResult> DeleteSeason(string id, CancellationToken ct) => (await _s.DeleteSeason(id, ct)).ToActionResult();
    [HttpPut("themes/{id}"), Authorize] public async Task<IActionResult> SaveTheme(string id, [FromBody] JsonObject w, CancellationToken ct) => (await _s.SaveTheme(id, w, ct)).ToActionResult();
    [HttpDelete("themes/{id}"), Authorize] public async Task<IActionResult> DeleteTheme(string id, CancellationToken ct) => (await _s.DeleteTheme(id, ct)).ToActionResult();
    [HttpPut("content/{seasonId}"), Authorize] public async Task<IActionResult> SaveContent(string seasonId, [FromBody] JsonObject w, CancellationToken ct) => (await _s.SaveContent(seasonId, w, ct)).ToActionResult();
    [HttpPost("reset"), Authorize] public async Task<IActionResult> Reset(CancellationToken ct) => (await _s.Reset(ct)).ToActionResult();
}
