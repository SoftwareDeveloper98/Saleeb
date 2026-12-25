using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Content;

namespace Saleeb.Api.Features;

public sealed record TourReviewRequest(string Decision, string? Comment);
public sealed record TourPublishRequest(DateTime? At, List<string>? Reshow);

/// <summary>The In-App Introduction (tours): one config per family with a review workflow, per-user progress and analytics.</summary>
[ApiController, Route("api/v1/content/tours"), Authorize, Produces("application/json")]
public sealed class TourController : ControllerBase
{
    private readonly IMessenger _m;

    public TourController(IMessenger m) => _m = m;

    [HttpGet("published")] public async Task<JsonObject> Published([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new TourPublishedRequest(familyId), ct);
    [HttpGet("pending")] public async Task<JsonObject> Pending([FromQuery] string? route, [FromQuery] string? seasonId, [FromQuery] string? exclude, CancellationToken ct) => await _m.Send(new TourPendingRequest(route, seasonId, (exclude ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries)), ct);
    [HttpPost("campaigns/{campaignId}/{what}")] public async Task<IActionResult> Mark(string campaignId, string what, CancellationToken ct) => (await _m.Send(new TourMarkRequest(campaignId, what), ct)).ToActionResult();
    [HttpGet("replayable")] public async Task<JsonArray> Replayable(CancellationToken ct) => await _m.Send(new TourReplayableRequest(), ct);
    [HttpGet("plan/{campaignId}")] public async Task<JsonObject> Plan(string campaignId, [FromQuery] string? seasonId, [FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new TourPlanRequest(campaignId, seasonId, familyId), ct);

    [HttpGet("families/{familyId:guid}/draft")] public async Task<JsonObject> Draft(Guid familyId, CancellationToken ct) => await _m.Send(new TourDraftRequest(familyId), ct);
    [HttpPut("families/{familyId:guid}/draft")] public async Task<IActionResult> SaveDraft(Guid familyId, JsonObject b, CancellationToken ct) => (await _m.Send(new TourSaveDraftRequest(familyId, b), ct)).ToActionResult();
    [HttpDelete("families/{familyId:guid}/draft")] public async Task<IActionResult> Discard(Guid familyId, CancellationToken ct) => (await _m.Send(new TourDiscardRequest(familyId), ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/reset")] public async Task<IActionResult> Reset(Guid familyId, CancellationToken ct) => (await _m.Send(new TourResetRequest(familyId), ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/workflow")] public async Task<JsonObject> Workflow(Guid familyId, CancellationToken ct) => await _m.Send(new TourWorkflowRequest(familyId), ct);
    [HttpPost("families/{familyId:guid}/submit")] public async Task<IActionResult> Submit(Guid familyId, CancellationToken ct) => (await _m.Send(new TourSubmitRequest(familyId), ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/review")] public async Task<IActionResult> Review(Guid familyId, TourReviewRequest r, CancellationToken ct) => (await _m.Send(new TourReviewActionRequest(familyId, r.Decision, r.Comment), ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/publish")] public async Task<IActionResult> Publish(Guid familyId, TourPublishRequest r, CancellationToken ct) => (await _m.Send(new TourPublishActionRequest(familyId, r.At, r.Reshow), ct)).ToActionResult();
    [HttpPost("families/{familyId:guid}/unpublish")] public async Task<IActionResult> Unpublish(Guid familyId, CancellationToken ct) => (await _m.Send(new TourUnpublishRequest(familyId), ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/schedule")] public async Task<JsonObject> Schedule(Guid familyId, CancellationToken ct) => await _m.Send(new TourScheduleRequest(familyId), ct);
    [HttpDelete("families/{familyId:guid}/schedule")] public async Task<IActionResult> CancelSchedule(Guid familyId, CancellationToken ct) => (await _m.Send(new TourCancelScheduleRequest(familyId), ct)).ToActionResult();
    [HttpPost("families/{to:guid}/copy-from/{from:guid}")] public async Task<IActionResult> Copy(Guid to, Guid from, CancellationToken ct) => (await _m.Send(new TourCopyRequest(from, to), ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/stats")] public async Task<JsonObject> Stats(Guid familyId, CancellationToken ct) => await _m.Send(new TourStatsRequest(familyId), ct);
    [HttpGet("families/{familyId:guid}/summary")] public async Task<JsonObject> Summary(Guid familyId, CancellationToken ct) => await _m.Send(new TourSummaryRequest(familyId), ct);
    [HttpGet("families/{familyId:guid}/groups")] public async Task<JsonArray> Groups(Guid familyId, CancellationToken ct) => await _m.Send(new TourGroupsRequest(familyId), ct);
}
