using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using static Saleeb.Application.Features.HotEngine;
using Saleeb.Application.Modules.HotCampaign;

namespace Saleeb.Application.Modules.HotCampaign;

public sealed record HotCampaignFloatingRequest : IRequest<JsonObject>;
public sealed class HotCampaignFloatingHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignFloatingRequest, JsonObject>
{
    public Task<JsonObject> Handle(HotCampaignFloatingRequest request, CancellationToken ct) => ops.Floating(ct);
}

public sealed record HotCampaignViewForRequest(Guid id) : IRequest<JsonObject>;
public sealed class HotCampaignViewForHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignViewForRequest, JsonObject>
{
    public Task<JsonObject> Handle(HotCampaignViewForRequest request, CancellationToken ct) => ops.ViewFor(request.id, ct);
}

public sealed record HotCampaignTrackRequest(Guid id, string ev) : IRequest<ApiResult>;
public sealed class HotCampaignTrackHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignTrackRequest, ApiResult>
{
    public Task<ApiResult> Handle(HotCampaignTrackRequest request, CancellationToken ct) => ops.Track(request.id, request.ev, ct);
}

public sealed record HotCampaignListRequest(Guid? familyId) : IRequest<JsonArray>;
public sealed class HotCampaignListHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignListRequest, JsonArray>
{
    public Task<JsonArray> Handle(HotCampaignListRequest request, CancellationToken ct) => ops.List(request.familyId, ct);
}

public sealed record HotCampaignBaseWheelsRequest(Guid familyId) : IRequest<JsonArray>;
public sealed class HotCampaignBaseWheelsHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignBaseWheelsRequest, JsonArray>
{
    public Task<JsonArray> Handle(HotCampaignBaseWheelsRequest request, CancellationToken ct) => ops.BaseWheels(request.familyId, ct);
}

public sealed record HotCampaignSaveRequest(Guid id, JsonObject body) : IRequest<JsonObject>;
public sealed class HotCampaignSaveHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignSaveRequest, JsonObject>
{
    public Task<JsonObject> Handle(HotCampaignSaveRequest request, CancellationToken ct) => ops.Save(request.id, request.body, ct);
}

public sealed record HotCampaignSetLifecycleRequest(Guid id, string lifecycle) : IRequest<ApiResult>;
public sealed class HotCampaignSetLifecycleHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignSetLifecycleRequest, ApiResult>
{
    public Task<ApiResult> Handle(HotCampaignSetLifecycleRequest request, CancellationToken ct) => ops.SetLifecycle(request.id, request.lifecycle, ct);
}

public sealed record HotCampaignSetEnabledRequest(Guid id, bool enabled) : IRequest<ApiResult>;
public sealed class HotCampaignSetEnabledHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignSetEnabledRequest, ApiResult>
{
    public Task<ApiResult> Handle(HotCampaignSetEnabledRequest request, CancellationToken ct) => ops.SetEnabled(request.id, request.enabled, ct);
}

public sealed record HotCampaignDeleteRequest(Guid id) : IRequest<ApiResult>;
public sealed class HotCampaignDeleteHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(HotCampaignDeleteRequest request, CancellationToken ct) => ops.Delete(request.id, ct);
}

public sealed record HotCampaignAnalyticsRequest(Guid id) : IRequest<JsonObject>;
public sealed class HotCampaignAnalyticsHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignAnalyticsRequest, JsonObject>
{
    public Task<JsonObject> Handle(HotCampaignAnalyticsRequest request, CancellationToken ct) => ops.Analytics(request.id, ct);
}

public sealed record HotCampaignAccessAsyncRequest(Guid id, IReadOnlyList<WheelSpinRec> mine) : IRequest<HotAccess>;
public sealed class HotCampaignAccessAsyncHandler(HotCampaignOperations ops) : IRequestHandler<HotCampaignAccessAsyncRequest, HotAccess>
{
    public Task<HotAccess> Handle(HotCampaignAccessAsyncRequest request, CancellationToken ct) => ops.AccessAsync(request.id, request.mine, ct);
}
