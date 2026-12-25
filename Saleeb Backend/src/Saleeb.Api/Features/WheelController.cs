using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Wheel;

namespace Saleeb.Api.Features;

public sealed record SpinRequest(string Key);
public sealed record ArchiveRequest(bool Archived = true);
public sealed record RedemptionStatusRequest(string Status, string? Note);

/// <summary>The lucky wheel. Spins, stock, limits, points and hand-overs are decided here; JSON shapes mirror the app's models.</summary>
[ApiController, Route("api/v1/wheel"), Authorize, Produces("application/json")]
public sealed class WheelController : ControllerBase
{
    private readonly IMessenger _m;
    public WheelController(IMessenger m) => _m = m;

    [HttpGet("settings")] public async Task<JsonObject> Settings(CancellationToken ct) => await _m.Send(new GetWheelSettingsQuery(), ct);
    [HttpPut("settings")] public async Task<JsonObject> SaveSettings(JsonObject b, CancellationToken ct) => await _m.Send(new SaveWheelSettingsCommand(b), ct);

    /// <summary>Every wheel the caller may manage (drafts and archived included).</summary>
    [HttpGet("wheels")] public async Task<JsonArray> All(CancellationToken ct) => await _m.Send(new GetAllWheelsQuery(), ct);
    [HttpGet("families/{familyId:guid}/wheels")] public async Task<JsonArray> FamilyWheels(Guid familyId, CancellationToken ct) => await _m.Send(new GetFamilyWheelsQuery(familyId), ct);
    /// <summary>Published, enabled wheels for the student screen.</summary>
    [HttpGet("live")] public async Task<JsonArray> Live(CancellationToken ct) => await _m.Send(new GetLiveWheelsQuery(), ct);

    [HttpGet("wheels/{id}/status")] public async Task<JsonObject> Status(string id, CancellationToken ct) => await _m.Send(new GetWheelStatusQuery(id), ct);
    /// <summary>Spins once. Idempotent per <c>key</c>: a retry returns the first outcome.</summary>
    [HttpPost("wheels/{id}/spin")] public async Task<JsonObject> Spin(string id, SpinRequest r, CancellationToken ct) => await _m.Send(new SpinWheelCommand(id, r.Key), ct);
    /// <summary>Buys one extra spin with points (atomic, idempotent per key).</summary>
    [HttpPost("wheels/{id}/extra-spins")] public async Task<JsonObject> Buy(string id, SpinRequest r, CancellationToken ct) => await _m.Send(new BuyWheelExtraSpinCommand(id, r.Key), ct);
    [HttpPost("spins/{id:guid}/collect")] public async Task<IActionResult> Collect(Guid id, CancellationToken ct) => (await _m.Send(new CollectWheelSpinCommand(id), ct)).ToActionResult();

    /// <summary>Creates or updates a wheel (the client supplies the id of a new one).</summary>
    [HttpPut("wheels/{id:guid}")] public async Task<JsonObject> Save(Guid id, JsonObject b, CancellationToken ct) => await _m.Send(new SaveWheelCommand(id, b), ct);
    [HttpPost("wheels/{id:guid}/archive")] public async Task<IActionResult> Archive(Guid id, ArchiveRequest r, CancellationToken ct) => (await _m.Send(new ArchiveWheelCommand(id, r.Archived), ct)).ToActionResult();
    [HttpDelete("wheels/{id:guid}")] public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _m.Send(new DeleteWheelCommand(id), ct)).ToActionResult();

    [HttpGet("history")] public async Task<JsonArray> History([FromQuery] WheelHistoryQuery q, CancellationToken ct) => await _m.Send(new GetWheelHistoryQuery(q), ct);
    [HttpGet("me/history")] public async Task<JsonArray> MyHistory(CancellationToken ct) => await _m.Send(new GetMyWheelHistoryQuery(), ct);

    [HttpGet("families/{familyId:guid}/config")] public async Task<JsonObject> Config(Guid familyId, CancellationToken ct) => await _m.Send(new GetWheelConfigQuery(familyId), ct);
    [HttpPut("families/{familyId:guid}/config")] public async Task<IActionResult> SaveConfig(Guid familyId, JsonObject b, CancellationToken ct) => (await _m.Send(new SaveWheelConfigCommand(familyId, b), ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/redemptions")] public async Task<JsonArray> Redemptions(Guid familyId, CancellationToken ct) => await _m.Send(new GetWheelRedemptionsQuery(familyId), ct);
    [HttpPut("redemptions/{id:guid}/status")] public async Task<IActionResult> SetRedemption(Guid id, RedemptionStatusRequest r, CancellationToken ct) => (await _m.Send(new SetWheelRedemptionStatusCommand(id, r.Status, r.Note), ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/stats")] public async Task<JsonObject> Stats(Guid familyId, CancellationToken ct) => await _m.Send(new GetWheelStatsQuery(familyId), ct);
    [HttpGet("families/{familyId:guid}/audit")] public async Task<JsonArray> Audit(Guid familyId, CancellationToken ct) => await _m.Send(new GetWheelAuditQuery(familyId), ct);
    [HttpGet("families/{familyId:guid}/points-transactions")] public async Task<JsonArray> PointsTx(Guid familyId, CancellationToken ct) => await _m.Send(new GetWheelPointsTransactionsQuery(familyId), ct);
}
