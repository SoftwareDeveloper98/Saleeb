using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop.Catalog;

public sealed record GetShopCategoriesQuery(Guid FamilyId) : IQuery<List<ShopCategoryDto>>;
public sealed record CreateShopCategoryCommand(Guid FamilyId, ShopCategoryWrite Write) : ICommand<ApiResult>;
public sealed record UpdateShopCategoryCommand(Guid FamilyId, Guid Id, ShopCategoryWrite Write) : ICommand<ShopCategoryDto>;
public sealed record DeleteShopCategoryCommand(Guid FamilyId, Guid Id) : ICommand<ApiResult>;

public sealed record GetShopProductsQuery(Guid FamilyId, PageQuery Page, Guid? CategoryId, int? MinPrice, int? MaxPrice, bool? InStock, string? Status) : IQuery<PagedResult<ProductDto>>;
public sealed record CreateShopProductCommand(Guid FamilyId, ProductWrite Write) : ICommand<ApiResult>;
public sealed record UpdateShopProductCommand(Guid FamilyId, Guid Id, ProductWrite Write) : ICommand<ProductDto>;
public sealed record DeleteShopProductCommand(Guid FamilyId, Guid Id) : ICommand<ApiResult>;

public sealed record GetShopOffersQuery(Guid FamilyId, PageQuery Page) : IQuery<PagedResult<OfferDto>>;
public sealed record CreateShopOfferCommand(Guid FamilyId, OfferWrite Write) : ICommand<ApiResult>;
public sealed record UpdateShopOfferCommand(Guid FamilyId, Guid Id, OfferWrite Write) : ICommand<OfferDto>;
public sealed record SetShopOfferStateCommand(Guid FamilyId, Guid Id, string Status) : ICommand<OfferDto>;
public sealed record DeleteShopOfferCommand(Guid FamilyId, Guid Id) : ICommand<ApiResult>;
