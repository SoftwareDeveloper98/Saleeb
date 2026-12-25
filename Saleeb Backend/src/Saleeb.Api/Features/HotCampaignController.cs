using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Features;
using Saleeb.Application.Services;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.HotCampaign;

namespace Saleeb.Api.Features;

public sealed record HotLifecycleRequest(string Lifecycle);
public sealed record HotEnabledRequest(bool Enabled);
public sealed record HotTrackRequest(string Event);

/// <summary>Hot Campaigns: time-boxed wheel campaigns of a family. Phase, audience, limits and expiry are decided here from the server clock; spins go through the wheel endpoints with wheel id <c>hot:{campaignId}</c>.</summary>
[ApiController, Route("api/v1/hot-campaigns"), Authorize, Produces("application/json")]
public sealed class HotCampaignController : ControllerBase
{
    private readonly IMessenger _m;

    public HotCampaignController(IMessenger m) => _m = m;

    /// <summary>What the Home Screen floats for the caller right now (+ teaser, linger and the next change instant).</summary>
    [HttpGet("floating")] public async Task<JsonObject> Floating(CancellationToken ct) => await _m.Send(new HotCampaignFloatingRequest(), ct);
    [HttpGet("{id:guid}/view")] public async Task<JsonObject> View(Guid id, CancellationToken ct) => await _m.Send(new HotCampaignViewForRequest(id), ct);
    [HttpPost("{id:guid}/track")] public async Task<IActionResult> Track(Guid id, HotTrackRequest r, CancellationToken ct) => (await _m.Send(new HotCampaignTrackRequest(id, r.Event), ct)).ToActionResult();

    [HttpGet] public async Task<JsonArray> List([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new HotCampaignListRequest(familyId), ct);
    [HttpGet("families/{familyId:guid}/base-wheels")] public async Task<JsonArray> BaseWheels(Guid familyId, CancellationToken ct) => await _m.Send(new HotCampaignBaseWheelsRequest(familyId), ct);
    /// <summary>Creates or updates (the client supplies the id of a new campaign).</summary>
    [HttpPut("{id:guid}")] public async Task<JsonObject> Save(Guid id, JsonObject b, CancellationToken ct) => await _m.Send(new HotCampaignSaveRequest(id, b), ct);
    [HttpPut("{id:guid}/lifecycle")] public async Task<IActionResult> Lifecycle(Guid id, HotLifecycleRequest r, CancellationToken ct) => (await _m.Send(new HotCampaignSetLifecycleRequest(id, r.Lifecycle), ct)).ToActionResult();
    [HttpPut("{id:guid}/enabled")] public async Task<IActionResult> Enabled(Guid id, HotEnabledRequest r, CancellationToken ct) => (await _m.Send(new HotCampaignSetEnabledRequest(id, r.Enabled), ct)).ToActionResult();
    [HttpDelete("{id:guid}")] public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _m.Send(new HotCampaignDeleteRequest(id), ct)).ToActionResult();
    [HttpGet("{id:guid}/analytics")] public async Task<JsonObject> Analytics(Guid id, CancellationToken ct) => await _m.Send(new HotCampaignAnalyticsRequest(id), ct);
}

/// <summary>Sends due campaign notifications once per run (survives restarts: sent keys are stored).</summary>
public sealed class HotNotificationWorker : BackgroundService
{
    private readonly IServiceScopeFactory _scopes; private readonly ILogger<HotNotificationWorker> _log;
    public HotNotificationWorker(IServiceScopeFactory scopes, ILogger<HotNotificationWorker> log) { _scopes = scopes; _log = log; }

    protected override async Task ExecuteAsync(CancellationToken stop)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(30));
        while (await timer.WaitForNextTickAsync(stop))
        {
            try
            {
                using var scope = _scopes.CreateScope();
                var lease = scope.ServiceProvider.GetRequiredService<WorkerLeaseStore>();
                var owner = await lease.TryAcquireAsync("worker:hot-notifications", TimeSpan.FromSeconds(25), stop);
                if (owner is null) continue;
                try { await scope.ServiceProvider.GetRequiredService<HotNotificationDispatcher>().DispatchDueAsync(stop); }
                finally { await lease.ReleaseAsync("worker:hot-notifications", owner, CancellationToken.None); }
            }
            catch (OperationCanceledException) when (stop.IsCancellationRequested) { break; }
            catch (Exception ex) { _log.LogError(ex, "Hot campaign notification dispatch failed"); }
        }
    }
}
