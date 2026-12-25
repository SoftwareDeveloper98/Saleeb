using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop;

/// <summary>Shared shop guards, product/offer validation and projections plus JSON accessors.</summary>
public sealed class ShopSupport
{
    private readonly IShopDbContext _db;
    private readonly IAccessService _access;
    private readonly IClock _clock;

    public ShopSupport(IShopDbContext db, IAccessService access, IClock clock)
    {
        _db = db;
        _access = access;
        _clock = clock;
    }

    public IShopDbContext Db => _db;
    public IAccessService Access => _access;
    public IClock Clock => _clock;

    public async Task<Guid?> GradeOfAsync(Guid userId, CancellationToken ct) =>
        await (from ga in _db.GroupAssignments join g in _db.Groups on ga.GroupId equals g.Id where ga.UserId == userId && ga.To == null select (Guid?)g.StageId).FirstOrDefaultAsync(ct);

    public void Audit(Guid familyId, string id, string action, string detail) =>
        _db.ContentAudits.Add(new ContentAuditRec { Kind = "shop", ContentId = id, FamilyId = familyId, ActorId = _access.UserId, Action = action, Detail = detail, CreatedBy = _access.UserId });

    public async Task ValidateProductAsync(Guid familyId, ProductWrite w, CancellationToken ct)
    {
        if (w.Status is not ("active" or "hidden" or "archived")) throw ApiException.Validation("status", "Status must be active, hidden or archived.");
        if (w.CategoryId.HasValue && !await _db.ShopCategories.AnyAsync(c => c.Id == w.CategoryId && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found in this family.");
    }

    public static ProductDto ToProductDto(ShopProduct p) => new(p.Id, p.FamilyId, p.CategoryId, p.NameAr, p.NameEn, p.Description, p.Image, p.Price, null, p.Stock, p.Status, p.RowVersion.Length == 0 ? null : Convert.ToBase64String(p.RowVersion), p.DescriptionEn);

    public static OfferDto ToOfferDto(ShopOffer o, DateTime now)
    {
        var status = o.Stored is "draft" or "disabled" or "archived" ? o.Stored : now >= o.EndsAt || (o.Limit != null && o.Sold >= o.Limit) ? "expired" : now < o.StartsAt ? "scheduled" : "active";
        var ids = string.IsNullOrWhiteSpace(o.GradeIdsJson) ? new List<string>() : System.Text.Json.JsonSerializer.Deserialize<List<string>>(o.GradeIdsJson) ?? new();
        return new OfferDto(o.Id, o.ProductId, o.DiscountPercent, o.StartsAt, o.EndsAt, o.Published, status == "active", o.CategoryId, o.DiscountedPrice, status, o.TitleAr, o.TitleEn, o.DescAr, o.DescEn, o.Image, ids, o.MaxPerUser, o.Limit, o.Sold, o.ShowOnDashboard);
    }

    /// <summary>Validates [w] and copies it onto [o]; returns the stored status.</summary>
    public async Task<string> ApplyOfferAsync(ShopOffer o, OfferWrite w, Guid familyId, CancellationToken ct)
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
}

/// <summary>Lenient JSON accessors used by the shop settings/banner endpoints.</summary>
public static class ShopJson
{
    public static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    public static int? I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var d) ? (int)d : null) : null;
    public static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    public static string Iso(DateTime? d) => d == null ? "" : DateTime.SpecifyKind(d.Value, DateTimeKind.Utc).ToString("O");
}
