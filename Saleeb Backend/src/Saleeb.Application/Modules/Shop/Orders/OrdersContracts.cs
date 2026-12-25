using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop.Orders;

public sealed record PurchaseShopProductCommand(Guid FamilyId, PurchaseRequest Request, string? IdempotencyKey) : ICommand<ApiResult>;
public sealed record GetShopOrdersQuery(Guid FamilyId, PageQuery Page, string? Status) : IQuery<PagedResult<OrderDto>>;
public sealed record SetShopOrderStatusCommand(Guid FamilyId, Guid OrderId, OrderStatusRequest Request) : ICommand<OrderDto>;
public sealed record CancelMyShopOrderCommand(Guid FamilyId, Guid OrderId) : ICommand<OrderDto>;
public sealed record GetShopStatsQuery(Guid FamilyId) : IQuery<ShopStatsDto>;
