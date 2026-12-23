using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Data;

namespace Saleeb.Application.Features;

public interface IShopCatalogService
{
    Task<List<ShopCategoryDto>> Categories(Guid familyId, CancellationToken ct);
    Task<ApiResult> CreateCategory(Guid familyId, ShopCategoryWrite w, CancellationToken ct);
    Task<ApiResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct);
    Task<PagedResult<ProductDto>> Products(Guid familyId, PageQuery p, Guid? categoryId, int? minPrice, int? maxPrice, bool? inStock, string? status, CancellationToken ct);
    Task<ApiResult> CreateProduct(Guid familyId, ProductWrite w, CancellationToken ct);
    Task<ProductDto> UpdateProduct(Guid familyId, Guid id, ProductWrite w, CancellationToken ct);
    Task<ApiResult> DeleteProduct(Guid familyId, Guid id, CancellationToken ct);
    Task<PagedResult<OfferDto>> Offers(Guid familyId, PageQuery p, CancellationToken ct);
    Task<ApiResult> CreateOffer(Guid familyId, OfferWrite w, CancellationToken ct);
    Task<OfferDto> UpdateOffer(Guid familyId, Guid id, OfferWrite w, CancellationToken ct);
    Task<OfferDto> SetOfferState(Guid familyId, Guid id, string status, CancellationToken ct);
    Task<ShopCategoryDto> UpdateCategory(Guid familyId, Guid id, ShopCategoryWrite w, CancellationToken ct);
    Task<ApiResult> DeleteOffer(Guid familyId, Guid id, CancellationToken ct);
}

public sealed class ShopCatalogService : ServiceBase, IShopCatalogService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;

    public ShopCatalogService(IAppDbContext db, IAccessService a, IClock c) { _db = db; _a = a; _clock = c; }



    public async Task<List<ShopCategoryDto>> Categories(Guid familyId, CancellationToken ct) { await _a.EnsureFamilyAsync(familyId, ct); return await _db.ShopCategories.Where(c => c.FamilyId == familyId).OrderBy(c => c.Order).Select(c => new ShopCategoryDto(c.Id, c.NameAr, c.NameEn, c.Order)).ToListAsync(ct); }


    public async Task<ApiResult> CreateCategory(Guid familyId, ShopCategoryWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.categories_manage", familyId, ct);
        var c = new ShopCategory { FamilyId = familyId, NameAr = w.NameAr, NameEn = w.NameEn, Order = w.Order };
        _db.ShopCategories.Add(c); await _db.SaveChangesAsync(ct);
        return Created("", new ShopCategoryDto(c.Id, c.NameAr, c.NameEn, c.Order));
    }


    public async Task<ApiResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.categories_manage", familyId, ct);
        var c = await _db.ShopCategories.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Category");
        if (await _db.ShopProducts.AnyAsync(p => p.CategoryId == id, ct)) throw ApiException.Conflict("The category still has products.", "category_not_empty");
        c.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }


    public async Task<PagedResult<ProductDto>> Products(Guid familyId, PageQuery p, Guid? categoryId, int? minPrice, int? maxPrice, bool? inStock, string? status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct); var now = _clock.UtcNow;
        var q = _db.ShopProducts.Where(x => x.FamilyId == familyId);
        if (s.IsStudent) q = q.Where(x => x.Status == "active");
        else { await _a.RequirePermissionAsync("shop.products_view", familyId, ct); q = string.IsNullOrWhiteSpace(status) ? q.Where(x => x.Status != "archived") : q.Where(x => x.Status == status); }
        if (categoryId.HasValue) q = q.Where(x => x.CategoryId == categoryId);
        if (minPrice.HasValue) q = q.Where(x => x.Price >= minPrice); if (maxPrice.HasValue) q = q.Where(x => x.Price <= maxPrice);
        if (inStock == true) q = q.Where(x => x.Stock > 0);
        if (!string.IsNullOrWhiteSpace(p.Q)) { var l = Text.Like(p.Q!); q = q.Where(x => EF.Functions.Like(x.NameAr, l, "\\") || EF.Functions.Like(x.NameEn, l, "\\")); }
        var sort = new Dictionary<string, System.Linq.Expressions.Expression<Func<ShopProduct, object?>>> { ["name"] = x => x.NameEn, ["price"] = x => x.Price, ["createdAt"] = x => x.CreatedAt };
        q = q.OrderByKey(p, sort, "createdAt", true);
        var page = await q.ToPagedAsync(p, x => new { x.Id, x.FamilyId, x.CategoryId, x.NameAr, x.NameEn, x.Description, x.DescriptionEn, x.Image, x.Price, x.Stock, x.Status, }, ct);
        var liveOffers = await _db.ShopOffers.Where(o => o.FamilyId == familyId && o.Published).ToListAsync(ct); var gradeId = s.IsStudent ? await GradeOfAsync(s.UserId, ct) : null;
        return new PagedResult<ProductDto> { Items = page.Items.Select(x => { var pr = new ShopProduct { Id = x.Id, CategoryId = x.CategoryId, Price = x.Price }; var best = OfferPricing.Best(pr, liveOffers, now, gradeId); var unit = best.Price; return new ProductDto(x.Id, x.FamilyId, x.CategoryId, x.NameAr, x.NameEn, x.Description, x.Image, unit, unit < x.Price ? x.Price : null, x.Stock, x.Status, null, x.DescriptionEn); }).ToList(), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
    }


    public async Task<ApiResult> CreateProduct(Guid familyId, ProductWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.products_create", familyId, ct);
        await ValidateProductAsync(familyId, w, ct);
        var pr = new ShopProduct { FamilyId = familyId, CategoryId = w.CategoryId, NameAr = w.NameAr, NameEn = w.NameEn, Description = w.Description, DescriptionEn = string.IsNullOrWhiteSpace(w.DescriptionEn) ? null : w.DescriptionEn, Image = MediaReference.Validate(w.Image, "image"), Price = w.Price, Stock = w.Stock, Status = w.Status, CreatedBy = _a.UserId };
        _db.ShopProducts.Add(pr); await _db.SaveChangesAsync(ct);
        return Created("", ToDto(pr));
    }


    public async Task<ProductDto> UpdateProduct(Guid familyId, Guid id, ProductWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.products_edit", familyId, ct);
        await ValidateProductAsync(familyId, w, ct);
        var pr = await _db.ShopProducts.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Product");
        pr.CategoryId = w.CategoryId; pr.NameAr = w.NameAr; pr.NameEn = w.NameEn; pr.Description = w.Description; pr.Image = MediaReference.Validate(w.Image, "image"); pr.Price = w.Price; pr.Stock = w.Stock; pr.Status = w.Status; pr.UpdatedBy = _a.UserId;
        if (w.DescriptionEn != null) pr.DescriptionEn = string.IsNullOrWhiteSpace(w.DescriptionEn) ? null : w.DescriptionEn;
        if (!string.IsNullOrEmpty(w.RowVersion))
        {   // the client edited a snapshot it read earlier: refuse if the row (stock/price) changed since, e.g. a purchase
            byte[] token; try { token = Convert.FromBase64String(w.RowVersion); } catch (FormatException) { throw ApiException.Validation("rowVersion", "rowVersion is not valid."); }
            _db.ChangeTracker.Entries<ShopProduct>().First(e => e.Entity == pr).Property(x => x.RowVersion).OriginalValue = token;
        }
        try { await _db.SaveChangesAsync(ct); }
        catch (DbUpdateConcurrencyException) { throw ApiException.Conflict("The product was changed by someone else (e.g. a purchase). Reload it and try again.", "concurrency_conflict"); }
        return ToDto(pr);
    }


    public async Task<ApiResult> DeleteProduct(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.products_delete", familyId, ct);
        var pr = await _db.ShopProducts.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Product");
        pr.Status = "archived"; await _db.SaveChangesAsync(ct); return NoContent();
    }


    public async Task<PagedResult<OfferDto>> Offers(Guid familyId, PageQuery p, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct); var now = _clock.UtcNow;
        var q = _db.ShopOffers.Where(o => o.FamilyId == familyId);
        if (s.IsStudent) q = q.Where(o => o.Published && (o.Stored == "active" || o.Stored == "scheduled") && o.EndsAt > now); else await _a.RequirePermissionAsync("shop.offers_view", familyId, ct);
        q = q.OrderByDescending(o => o.StartsAt);
        var page = await q.ToPagedAsync(p, o => o, ct);
        var grade = s.IsStudent ? await GradeOfAsync(s.UserId, ct) : null;
        return new PagedResult<OfferDto> { Items = page.Items.Where(o => !s.IsStudent || OfferPricing.GradeOk(o, grade)).Select(o => ToDto(o, now)).ToList(), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
    }


    public async Task<ApiResult> CreateOffer(Guid familyId, OfferWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.offers_create", familyId, ct);
        var o = new ShopOffer { FamilyId = familyId, CreatedBy = _a.UserId };
        var stored = await ApplyAsync(o, w, familyId, ct);
        if (stored is "active") await _a.RequirePermissionAsync("shop.offers_publish", familyId, ct);
        _db.ShopOffers.Add(o); Audit(familyId, o.Id, "offer.create", $"{stored}"); await _db.SaveChangesAsync(ct);
        return Created("", ToDto(o, _clock.UtcNow));
    }


    public async Task<OfferDto> UpdateOffer(Guid familyId, Guid id, OfferWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.offers_edit", familyId, ct);
        var o = await _db.ShopOffers.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Offer");
        var before = o.Stored; var stored = await ApplyAsync(o, w, familyId, ct);
        if (stored == "active" && before != "active") await _a.RequirePermissionAsync("shop.offers_publish", familyId, ct);
        o.UpdatedBy = _a.UserId; Audit(familyId, o.Id, "offer.edit", $"{before}->{stored}"); await _db.SaveChangesAsync(ct);
        return ToDto(o, _clock.UtcNow);
    }


    public async Task<OfferDto> SetOfferState(Guid familyId, Guid id, string status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (status is not ("draft" or "active" or "disabled" or "archived")) throw ApiException.Validation("status", "Status must be draft, active, disabled or archived.");
        await _a.RequirePermissionAsync(status == "active" ? "shop.offers_publish" : "shop.offers_edit", familyId, ct);
        var o = await _db.ShopOffers.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Offer");
        var before = o.Stored; o.Stored = status; o.Published = status == "active"; o.UpdatedBy = _a.UserId; Audit(familyId, o.Id, "offer.state", $"{before}->{status}");
        await _db.SaveChangesAsync(ct); return ToDto(o, _clock.UtcNow);
    }


    public async Task<ShopCategoryDto> UpdateCategory(Guid familyId, Guid id, ShopCategoryWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.categories_manage", familyId, ct);
        var c = await _db.ShopCategories.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Category");
        c.NameAr = w.NameAr; c.NameEn = w.NameEn; c.Order = w.Order; c.UpdatedBy = _a.UserId; Audit(familyId, c.Id, "category.edit", w.NameEn);
        await _db.SaveChangesAsync(ct); return new ShopCategoryDto(c.Id, c.NameAr, c.NameEn, c.Order);
    }


    /// <summary>Validates [w] and copies it onto [o]; returns the stored status.</summary>
    private async Task<string> ApplyAsync(ShopOffer o, OfferWrite w, Guid familyId, CancellationToken ct)
    {
        if (w.EndsAt <= w.StartsAt) throw ApiException.Validation("endsAt", "End must be after start.");
        if ((w.ProductId == null) == (w.CategoryId == null)) throw ApiException.Validation("productId", "Pick exactly one target: a product or a category.");
        if (w.DiscountedPrice == null && w.DiscountPercent is < 1 or > 99) throw ApiException.Validation("discountPercent", "Discount must be 1-99% (or give a fixed price).");
        if (w.DiscountedPrice != null && w.ProductId == null) throw ApiException.Validation("discountedPrice", "A fixed price only applies to a single product.");
        if (w.ProductId != null)
        {
            var pr = await _db.ShopProducts.FirstOrDefaultAsync(x => x.Id == w.ProductId && x.FamilyId == familyId, ct) ?? throw ApiException.Validation("productId", "Product not found in this family.");
            if (w.DiscountedPrice != null && w.DiscountedPrice >= pr.Price) throw ApiException.Validation("discountedPrice", "The offer price must be lower than the regular price.");
        }
        else if (!await _db.ShopCategories.AnyAsync(c => c.Id == w.CategoryId && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found in this family.");
        var stored = w.Status ?? (w.Published ? "active" : "draft"); if (stored == "scheduled") stored = "active";
        if (stored is not ("draft" or "active" or "disabled" or "archived")) throw ApiException.Validation("status", "Status must be draft, active, disabled or archived.");
        o.ProductId = w.ProductId; o.CategoryId = w.CategoryId; o.DiscountPercent = w.DiscountedPrice != null ? 0 : w.DiscountPercent; o.DiscountedPrice = w.DiscountedPrice;
        o.StartsAt = w.StartsAt.ToUniversalTime(); o.EndsAt = w.EndsAt.ToUniversalTime(); o.Stored = stored; o.Published = stored == "active";
        o.TitleAr = w.TitleAr?.Trim() ?? ""; o.TitleEn = w.TitleEn?.Trim() ?? ""; o.DescAr = w.DescAr; o.DescEn = w.DescEn; o.Image = MediaReference.Validate(w.Image, "image");
        o.GradeIdsJson = w.GradeIds is { Count: > 0 } ? System.Text.Json.JsonSerializer.Serialize(w.GradeIds) : null; o.MaxPerUser = w.MaxPerUser; o.Limit = w.Limit; o.ShowOnDashboard = w.ShowOnDashboard;
        return stored;
    }


    private void Audit(Guid familyId, Guid id, string action, string detail) => _db.ContentAudits.Add(new ContentAuditRec { Kind = "shop", ContentId = id.ToString(), FamilyId = familyId, ActorId = _a.UserId, Action = action, Detail = detail, CreatedBy = _a.UserId });


    private async Task<Guid?> GradeOfAsync(Guid userId, CancellationToken ct) =>
        await (from ga in _db.GroupAssignments join g in _db.Groups on ga.GroupId equals g.Id where ga.UserId == userId && ga.To == null select (Guid?)g.StageId).FirstOrDefaultAsync(ct);


    internal static OfferDto ToDto(ShopOffer o, DateTime now)
    {
        var status = o.Stored is "draft" or "disabled" or "archived" ? o.Stored : now >= o.EndsAt || (o.Limit != null && o.Sold >= o.Limit) ? "expired" : now < o.StartsAt ? "scheduled" : "active";
        var ids = string.IsNullOrWhiteSpace(o.GradeIdsJson) ? new List<string>() : System.Text.Json.JsonSerializer.Deserialize<List<string>>(o.GradeIdsJson) ?? new();
        return new OfferDto(o.Id, o.ProductId, o.DiscountPercent, o.StartsAt, o.EndsAt, o.Published, status == "active", o.CategoryId, o.DiscountedPrice, status, o.TitleAr, o.TitleEn, o.DescAr, o.DescEn, o.Image, ids, o.MaxPerUser, o.Limit, o.Sold, o.ShowOnDashboard);
    }


    public async Task<ApiResult> DeleteOffer(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.offers_delete", familyId, ct);
        var o = await _db.ShopOffers.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Offer");
        o.IsDeleted = true; Audit(familyId, o.Id, "offer.delete", ""); await _db.SaveChangesAsync(ct); return NoContent();
    }



    private static ProductDto ToDto(ShopProduct p) => new(p.Id, p.FamilyId, p.CategoryId, p.NameAr, p.NameEn, p.Description, p.Image, p.Price, null, p.Stock, p.Status, p.RowVersion.Length == 0 ? null : Convert.ToBase64String(p.RowVersion), p.DescriptionEn);



    private async Task ValidateProductAsync(Guid familyId, ProductWrite w, CancellationToken ct)
    {
        if (w.Status is not ("active" or "hidden" or "archived")) throw ApiException.Validation("status", "Status must be active, hidden or archived.");
        if (w.CategoryId.HasValue && !await _db.ShopCategories.AnyAsync(c => c.Id == w.CategoryId && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found in this family.");
    }
}
