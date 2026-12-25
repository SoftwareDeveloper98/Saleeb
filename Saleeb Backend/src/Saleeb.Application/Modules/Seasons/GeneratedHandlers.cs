using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using System.Text.Json.Nodes;
using Saleeb.Application.Modules.Seasons;

namespace Saleeb.Application.Modules.Seasons;

public sealed record SeasonsCatalogRequest : IRequest<JsonObject>;
public sealed class SeasonsCatalogHandler(SeasonsOperations ops) : IRequestHandler<SeasonsCatalogRequest, JsonObject>
{
    public Task<JsonObject> Handle(SeasonsCatalogRequest request, CancellationToken ct) => ops.Catalog(ct);
}

public sealed record SeasonsSaveSettingsRequest(JsonObject settings) : IRequest<ApiResult>;
public sealed class SeasonsSaveSettingsHandler(SeasonsOperations ops) : IRequestHandler<SeasonsSaveSettingsRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsSaveSettingsRequest request, CancellationToken ct) => ops.SaveSettings(request.settings, ct);
}

public sealed record SeasonsSaveSeasonRequest(string id, JsonObject season) : IRequest<ApiResult>;
public sealed class SeasonsSaveSeasonHandler(SeasonsOperations ops) : IRequestHandler<SeasonsSaveSeasonRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsSaveSeasonRequest request, CancellationToken ct) => ops.SaveSeason(request.id, request.season, ct);
}

public sealed record SeasonsDeleteSeasonRequest(string id) : IRequest<ApiResult>;
public sealed class SeasonsDeleteSeasonHandler(SeasonsOperations ops) : IRequestHandler<SeasonsDeleteSeasonRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsDeleteSeasonRequest request, CancellationToken ct) => ops.DeleteSeason(request.id, ct);
}

public sealed record SeasonsSaveThemeRequest(string id, JsonObject theme) : IRequest<ApiResult>;
public sealed class SeasonsSaveThemeHandler(SeasonsOperations ops) : IRequestHandler<SeasonsSaveThemeRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsSaveThemeRequest request, CancellationToken ct) => ops.SaveTheme(request.id, request.theme, ct);
}

public sealed record SeasonsDeleteThemeRequest(string id) : IRequest<ApiResult>;
public sealed class SeasonsDeleteThemeHandler(SeasonsOperations ops) : IRequestHandler<SeasonsDeleteThemeRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsDeleteThemeRequest request, CancellationToken ct) => ops.DeleteTheme(request.id, ct);
}

public sealed record SeasonsSaveContentRequest(string seasonId, JsonObject content) : IRequest<ApiResult>;
public sealed class SeasonsSaveContentHandler(SeasonsOperations ops) : IRequestHandler<SeasonsSaveContentRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsSaveContentRequest request, CancellationToken ct) => ops.SaveContent(request.seasonId, request.content, ct);
}

public sealed record SeasonsResetRequest : IRequest<ApiResult>;
public sealed class SeasonsResetHandler(SeasonsOperations ops) : IRequestHandler<SeasonsResetRequest, ApiResult>
{
    public Task<ApiResult> Handle(SeasonsResetRequest request, CancellationToken ct) => ops.Reset(ct);
}
