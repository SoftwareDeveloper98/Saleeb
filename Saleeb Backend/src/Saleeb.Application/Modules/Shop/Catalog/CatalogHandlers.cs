using System.Data;
using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop.Catalog;

public sealed class GetShopCategoriesHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopCategoriesQuery, List<ShopCategoryDto>>
{
    public async Task<List<ShopCategoryDto>> Handle(GetShopCategoriesQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        return await db.ShopCategories.Where(c => c.FamilyId == request.FamilyId).OrderBy(c => c.Order).Select(c => new ShopCategoryDto(c.Id, c.NameAr, c.NameEn, c.Order)).ToListAsync(ct);
    }
}

public sealed class CreateShopCategoryHandler(IShopDbContext db, IAccessService access)
    : ICommandHandler<CreateShopCategoryCommand, ApiResult>
{
    public async Task<ApiResult> Handle(CreateShopCategoryCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.categories_manage", request.FamilyId, ct);
        var w = request.Write;
        var c = new ShopCategory { FamilyId = request.FamilyId, NameAr = w.NameAr, NameEn = w.NameEn, Order = w.Order };
        db.ShopCategories.Add(c);
        await db.SaveChangesAsync(ct);
        return ApiResult.Created("", new ShopCategoryDto(c.Id, c.NameAr, c.NameEn, c.Order));
    }
}

public sealed class UpdateShopCategoryHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<UpdateShopCategoryCommand, ShopCategoryDto>
{
    public async Task<ShopCategoryDto> Handle(UpdateShopCategoryCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.categories_manage", request.FamilyId, ct);
        var c = await db.ShopCategories.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Category");
        var w = request.Write;
        c.NameAr = w.NameAr; c.NameEn = w.NameEn; c.Order = w.Order; c.UpdatedBy = access.UserId;
        support.Audit(request.FamilyId, c.Id.ToString(), "category.edit", w.NameEn);
        await db.SaveChangesAsync(ct);
        return new ShopCategoryDto(c.Id, c.NameAr, c.NameEn, c.Order);
    }
}

public sealed class DeleteShopCategoryHandler(IShopDbContext db, IAccessService access)
    : ICommandHandler<DeleteShopCategoryCommand, ApiResult>
{
    public async Task<ApiResult> Handle(DeleteShopCategoryCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.categories_manage", request.FamilyId, ct);
        var c = await db.ShopCategories.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Category");
        if (await db.ShopProducts.AnyAsync(p => p.CategoryId == request.Id, ct)) throw ApiException.Conflict("The category still has products.", "category_not_empty");
        c.IsDeleted = true;
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}

public sealed class GetShopProductsHandler(IShopDbContext db, IAccessService access, IClock clock, ShopSupport support)
    : IQueryHandler<GetShopProductsQuery, PagedResult<ProductDto>>
{
    public async Task<PagedResult<ProductDto>> Handle(GetShopProductsQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var s = await access.ScopeAsync(ct);
        var now = clock.UtcNow;
        var q = db.ShopProducts.Where(x => x.FamilyId == request.FamilyId);
        if (s.IsStudent) q = q.Where(x => x.Status == "active");
        else
        {
            await access.RequirePermissionAsync("shop.products_view", request.FamilyId, ct);
            q = string.IsNullOrWhiteSpace(request.Status) ? q.Where(x => x.Status != "archived") : q.Where(x => x.Status == request.Status);
        }
        if (request.CategoryId.HasValue) q = q.Where(x => x.CategoryId == request.CategoryId);
        if (request.MinPrice.HasValue) q = q.Where(x => x.Price >= request.MinPrice);
        if (request.MaxPrice.HasValue) q = q.Where(x => x.Price <= request.MaxPrice);
        if (request.InStock == true) q = q.Where(x => x.Stock > 0);
        if (!string.IsNullOrWhiteSpace(request.Page.Q))
        {
            var l = Text.Like(request.Page.Q!);
            q = q.Where(x => EF.Functions.Like(x.NameAr, l, "\\") || EF.Functions.Like(x.NameEn, l, "\\"));
        }
        var sort = new Dictionary<string, Expression<Func<ShopProduct, object?>>> { ["name"] = x => x.NameEn, ["price"] = x => x.Price, ["createdAt"] = x => x.CreatedAt };
        q = q.OrderByKey(request.Page, sort, "createdAt", true);
        var page = await q.ToPagedAsync(request.Page, x => new { x.Id, x.FamilyId, x.CategoryId, x.NameAr, x.NameEn, x.Description, x.DescriptionEn, x.Image, x.Price, x.Stock, x.Status }, ct);
        var liveOffers = await db.ShopOffers.Where(o => o.FamilyId == request.FamilyId && o.Published).ToListAsync(ct);
        var gradeId = s.IsStudent ? await support.GradeOfAsync(s.UserId, ct) : null;
        return new PagedResult<ProductDto>
        {
            Items = page.Items.Select(x =>
            {
                var pr = new ShopProduct { Id = x.Id, CategoryId = x.CategoryId, Price = x.Price };
                var best = OfferPricing.Best(pr, liveOffers, now, gradeId);
                var unit = best.Price;
                return new ProductDto(x.Id, x.FamilyId, x.CategoryId, x.NameAr, x.NameEn, x.Description, x.Image, unit, unit < x.Price ? x.Price : null, x.Stock, x.Status, null, x.DescriptionEn);
            }).ToList(),
            Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious,
        };
    }
}

public sealed class CreateShopProductHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<CreateShopProductCommand, ApiResult>
{
    public async Task<ApiResult> Handle(CreateShopProductCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.products_create", request.FamilyId, ct);
        var w = request.Write;
        await support.ValidateProductAsync(request.FamilyId, w, ct);
        var pr = new ShopProduct
        {
            FamilyId = request.FamilyId, CategoryId = w.CategoryId, NameAr = w.NameAr, NameEn = w.NameEn, Description = w.Description,
            DescriptionEn = string.IsNullOrWhiteSpace(w.DescriptionEn) ? null : w.DescriptionEn, Image = MediaReference.Validate(w.Image, "image"),
            Price = w.Price, Stock = w.Stock, Status = w.Status, CreatedBy = access.UserId,
        };
        db.ShopProducts.Add(pr);
        await db.SaveChangesAsync(ct);
        return ApiResult.Created("", ShopSupport.ToProductDto(pr));
    }
}

public sealed class UpdateShopProductHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<UpdateShopProductCommand, ProductDto>
{
    public async Task<ProductDto> Handle(UpdateShopProductCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.products_edit", request.FamilyId, ct);
        var w = request.Write;
        await support.ValidateProductAsync(request.FamilyId, w, ct);
        var pr = await db.ShopProducts.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Product");
        pr.CategoryId = w.CategoryId; pr.NameAr = w.NameAr; pr.NameEn = w.NameEn; pr.Description = w.Description; pr.Image = MediaReference.Validate(w.Image, "image");
        pr.Price = w.Price; pr.Stock = w.Stock; pr.Status = w.Status; pr.UpdatedBy = access.UserId;
        if (w.DescriptionEn != null) pr.DescriptionEn = string.IsNullOrWhiteSpace(w.DescriptionEn) ? null : w.DescriptionEn;
        if (!string.IsNullOrEmpty(w.RowVersion))
        {
            byte[] token;
            try { token = Convert.FromBase64String(w.RowVersion); } catch (FormatException) { throw ApiException.Validation("rowVersion", "rowVersion is not valid."); }
            db.ChangeTracker.Entries<ShopProduct>().First(e => e.Entity == pr).Property(x => x.RowVersion).OriginalValue = token;
        }
        try { await db.SaveChangesAsync(ct); }
        catch (DbUpdateConcurrencyException) { throw ApiException.Conflict("The product was changed by someone else (e.g. a purchase). Reload it and try again.", "concurrency_conflict"); }
        return ShopSupport.ToProductDto(pr);
    }
}

public sealed class DeleteShopProductHandler(IShopDbContext db, IAccessService access)
    : ICommandHandler<DeleteShopProductCommand, ApiResult>
{
    public async Task<ApiResult> Handle(DeleteShopProductCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.products_delete", request.FamilyId, ct);
        var pr = await db.ShopProducts.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Product");
        pr.Status = "archived";
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}

public sealed class GetShopOffersHandler(IShopDbContext db, IAccessService access, IClock clock, ShopSupport support)
    : IQueryHandler<GetShopOffersQuery, PagedResult<OfferDto>>
{
    public async Task<PagedResult<OfferDto>> Handle(GetShopOffersQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var s = await access.ScopeAsync(ct);
        var now = clock.UtcNow;
        var q = db.ShopOffers.Where(o => o.FamilyId == request.FamilyId);
        if (s.IsStudent) q = q.Where(o => o.Published && (o.Stored == "active" || o.Stored == "scheduled") && o.EndsAt > now);
        else await access.RequirePermissionAsync("shop.offers_view", request.FamilyId, ct);
        q = q.OrderByDescending(o => o.StartsAt);
        var page = await q.ToPagedAsync(request.Page, o => o, ct);
        var grade = s.IsStudent ? await support.GradeOfAsync(s.UserId, ct) : null;
        return new PagedResult<OfferDto>
        {
            Items = page.Items.Where(o => !s.IsStudent || OfferPricing.GradeOk(o, grade)).Select(o => ShopSupport.ToOfferDto(o, now)).ToList(),
            Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious,
        };
    }
}

public sealed class CreateShopOfferHandler(IShopDbContext db, IAccessService access, IClock clock, ShopSupport support)
    : ICommandHandler<CreateShopOfferCommand, ApiResult>
{
    public async Task<ApiResult> Handle(CreateShopOfferCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.offers_create", request.FamilyId, ct);
        var o = new ShopOffer { FamilyId = request.FamilyId, CreatedBy = access.UserId };
        var stored = await support.ApplyOfferAsync(o, request.Write, request.FamilyId, ct);
        if (stored is "active") await access.RequirePermissionAsync("shop.offers_publish", request.FamilyId, ct);
        db.ShopOffers.Add(o);
        support.Audit(request.FamilyId, o.Id.ToString(), "offer.create", $"{stored}");
        await db.SaveChangesAsync(ct);
        return ApiResult.Created("", ShopSupport.ToOfferDto(o, clock.UtcNow));
    }
}

public sealed class UpdateShopOfferHandler(IShopDbContext db, IAccessService access, IClock clock, ShopSupport support)
    : ICommandHandler<UpdateShopOfferCommand, OfferDto>
{
    public async Task<OfferDto> Handle(UpdateShopOfferCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.offers_edit", request.FamilyId, ct);
        var o = await db.ShopOffers.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Offer");
        var before = o.Stored;
        var stored = await support.ApplyOfferAsync(o, request.Write, request.FamilyId, ct);
        if (stored == "active" && before != "active") await access.RequirePermissionAsync("shop.offers_publish", request.FamilyId, ct);
        o.UpdatedBy = access.UserId;
        support.Audit(request.FamilyId, o.Id.ToString(), "offer.edit", $"{before}->{stored}");
        await db.SaveChangesAsync(ct);
        return ShopSupport.ToOfferDto(o, clock.UtcNow);
    }
}

public sealed class SetShopOfferStateHandler(IShopDbContext db, IAccessService access, IClock clock, ShopSupport support)
    : ICommandHandler<SetShopOfferStateCommand, OfferDto>
{
    public async Task<OfferDto> Handle(SetShopOfferStateCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var status = request.Status;
        if (status is not ("draft" or "active" or "disabled" or "archived")) throw ApiException.Validation("status", "Status must be draft, active, disabled or archived.");
        await access.RequirePermissionAsync(status == "active" ? "shop.offers_publish" : "shop.offers_edit", request.FamilyId, ct);
        var o = await db.ShopOffers.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Offer");
        var before = o.Stored;
        o.Stored = status; o.Published = status == "active"; o.UpdatedBy = access.UserId;
        support.Audit(request.FamilyId, o.Id.ToString(), "offer.state", $"{before}->{status}");
        await db.SaveChangesAsync(ct);
        return ShopSupport.ToOfferDto(o, clock.UtcNow);
    }
}

public sealed class DeleteShopOfferHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<DeleteShopOfferCommand, ApiResult>
{
    public async Task<ApiResult> Handle(DeleteShopOfferCommand request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.offers_delete", request.FamilyId, ct);
        var o = await db.ShopOffers.FirstOrDefaultAsync(x => x.Id == request.Id && x.FamilyId == request.FamilyId, ct) ?? throw ApiException.NotFound("Offer");
        o.IsDeleted = true;
        support.Audit(request.FamilyId, o.Id.ToString(), "offer.delete", "");
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}
