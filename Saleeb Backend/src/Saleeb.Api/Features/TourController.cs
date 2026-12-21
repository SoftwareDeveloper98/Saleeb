using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features;

namespace Saleeb.Api.Features;

public sealed record TourReviewRequest(string Decision, string? Comment);
public sealed record TourPublishRequest(DateTime? At, List<string>? Reshow);

/// <summary>The In-App Introduction (tours): one config per family with a review workflow, per-user progress and analytics.</summary>
[ApiController, Route("api/v1/content/tours"), Authorize, Produces("application/json")]
public sealed class TourController : ControllerBase
{
    private readonly ITourService _svc;
    public TourController(ITourService svc) => _svc = svc;

    [HttpGet("published")] public async Task<JsonObject> Published([FromQuery] Guid? familyId, CancellationToken ct) => await _svc.Published(familyId, ct);
    [HttpGet("pending")] public async Task<JsonObject> Pending([FromQuery] string? route, [FromQuery] string? seasonId, [FromQuery] string? exclude, CancellationToken ct) => await _svc.Pending(route, seasonId, (exclude ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries), ct);
    [HttpPost("campaigns/{campaignId}/{what}")] public async Task<IActionResult> Mark(string campaignId, string what, CancellationToken ct) => (await _svc.Mark(campaignId, what, ct)).ToActionResult();
    [HttpGet("replayable")] public async Task<JsonArray> Replayable(CancellationToken ct) => await _svc.Replayable(ct);
    [HttpGet("plan/{campaignId}")] public async Task<JsonObject> Plan(string campaignId, [FromQuery] string? seasonId, [FromQuery] Guid? familyId, CancellationToken ct) => await _svc.Plan(campaignId, seasonId, familyId, ct);

    [HttpGet("families/{familyId:guid}/draft")] public async Task<JsonObject> Draft(Guid familyId, CancellationToken ct) => await _svc.Draft(familyId, ct);
    [HttpPut("families/{familyId:guid}/draft")] public async Task<IActionResult> SaveDraft(Guid familyId, JsonObject b, CancellationToken ct) => (await _svc.SaveDraft(familyId, b, ct)).ToActionResult();
    [HttpDelete("families/{familyId:guid}/draft")] public async Task<IActionResult> Discard(Guid familyId, CancellationToken ct) => (await _svc.Discard(familyId, ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/reset")] public async Task<IActionResult> Reset(Guid familyId, CancellationToken ct) => (await _svc.Reset(familyId, ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/workflow")] public async Task<JsonObject> Workflow(Guid familyId, CancellationToken ct) => await _svc.Workflow(familyId, ct);
    [HttpPost("families/{familyId:guid}/submit")] public async Task<IActionResult> Submit(Guid familyId, CancellationToken ct) => (await _svc.Submit(familyId, ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/review")] public async Task<IActionResult> Review(Guid familyId, TourReviewRequest r, CancellationToken ct) => (await _svc.Review(familyId, r.Decision, r.Comment, ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/publish")] public async Task<IActionResult> Publish(Guid familyId, TourPublishRequest r, CancellationToken ct) => (await _svc.Publish(familyId, r.At, r.Reshow, ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/unpublish")] public async Task<IActionResult> Unpublish(Guid familyId, CancellationToken ct) => (await _svc.Unpublish(familyId, ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/schedule")] public async Task<JsonObject> Schedule(Guid familyId, CancellationToken ct) => await _svc.Schedule(familyId, ct);
    [HttpDelete("families/{familyId:guid}/schedule")] public async Task<IActionResult> CancelSchedule(Guid familyId, CancellationToken ct) => (await _svc.CancelSchedule(familyId, ct)).ToActionResult();
    [HttpPost("families/{to:guid}/copy-from/{from:guid}")] public async Task<IActionResult> Copy(Guid to, Guid from, CancellationToken ct) => (await _svc.Copy(from, to, ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/stats")] public async Task<JsonObject> Stats(Guid familyId, CancellationToken ct) => await _svc.Stats(familyId, ct);
    [HttpGet("families/{familyId:guid}/summary")] public async Task<JsonObject> Summary(Guid familyId, CancellationToken ct) => await _svc.Summary(familyId, ct);
    [HttpGet("families/{familyId:guid}/groups")] public async Task<JsonArray> Groups(Guid familyId, CancellationToken ct) => await _svc.Groups(familyId, ct);
}
