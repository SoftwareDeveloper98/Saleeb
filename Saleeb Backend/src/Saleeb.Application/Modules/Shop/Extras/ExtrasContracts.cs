using System.Text.Json.Nodes;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Shop.Extras;

public sealed record GetShopConfigQuery(Guid FamilyId) : IQuery<JsonObject>;
public sealed record SaveShopConfigCommand(Guid FamilyId, JsonObject Body) : ICommand<JsonObject>;
public sealed record GetShopBannersQuery(Guid FamilyId) : IQuery<JsonArray>;
public sealed record GetLiveShopBannersQuery(Guid FamilyId) : IQuery<JsonArray>;
public sealed record SaveShopBannerCommand(Guid FamilyId, Guid? Id, JsonObject Body) : ICommand<JsonObject>;
public sealed record SetShopBannerStatusCommand(Guid FamilyId, Guid Id, string Status) : ICommand<JsonObject>;
public sealed record DeleteShopBannerCommand(Guid FamilyId, Guid Id) : ICommand<ApiResult>;
public sealed record ReorderShopBannersCommand(Guid FamilyId, List<Guid> Ids) : ICommand<ApiResult>;
public sealed record GetShopAuditQuery(Guid FamilyId) : IQuery<JsonArray>;
