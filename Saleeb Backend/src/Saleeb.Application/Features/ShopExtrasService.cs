using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IShopExtrasService
{
    Task<JsonObject> Config(Guid familyId, CancellationToken ct);
    Task<JsonObject> SaveConfig(Guid familyId, JsonObject body, CancellationToken ct);
    Task<JsonArray> Banners(Guid familyId, CancellationToken ct);
    Task<JsonArray> LiveBanners(Guid familyId, CancellationToken ct);
    Task<JsonObject> SaveBanner(Guid familyId, Guid? id, JsonObject body, CancellationToken ct);
    Task<JsonObject> SetBannerStatus(Guid familyId, Guid id, string status, CancellationToken ct);
    Task<ApiResult> DeleteBanner(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> ReorderBanners(Guid familyId, List<Guid> ids, CancellationToken ct);
    Task<JsonArray> Audit(Guid familyId, CancellationToken ct);
}

/// <summary>Family shop settings (title, accent, currency definition), category banners and the shop audit trail.</summary>
public sealed class ShopExtrasService : ServiceBase, IShopExtrasService
{
    internal const string BannerKind = "shopBanner";
    private const string ConfigKey = "shop.config";
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IClock _clock;
    public ShopExtrasService(IAppDbContext db, IAccessService a, IClock c) { _db = db; _a = a; _clock = c; }

    private static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    private static int? I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var d) ? (int)d : null) : null;
    private static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    private static string Iso(DateTime? d) => d == null ? "" : DateTime.SpecifyKind(d.Value, DateTimeKind.Utc).ToString("O");

    private void Audit(Guid fam, string id, string action, string detail) => _db.ContentAudits.Add(new ContentAuditRec { Kind = "shop", ContentId = id, FamilyId = fam, ActorId = _a.UserId, Action = action, Detail = detail, CreatedBy = _a.UserId });

    // ---------------------------------------------------------------- config
    private static JsonObject DefaultConfig(Guid fam) => new() { ["familyId"] = fam.ToString(), ["enabled"] = true, ["titleAr"] = "", ["titleEn"] = "", ["accent"] = "#6D1B3A", ["orderExpiryDays"] = 14,
        ["currency"] = new JsonObject { ["nameAr"] = "نقطة", ["nameEn"] = "Point", ["pluralAr"] = "نقاط", ["pluralEn"] = "Points", ["icon"] = "stars", ["color"] = "#C9A227", ["format"] = "amountName", ["descriptionAr"] = "", ["descriptionEn"] = "", ["active"] = true } };

    public async Task<JsonObject> Config(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == ConfigKey, ct);
        var o = row == null ? DefaultConfig(familyId) : (JsonNode.Parse(row.Json) as JsonObject ?? DefaultConfig(familyId));
        o["familyId"] = familyId.ToString(); return o;
    }

    public async Task<JsonObject> SaveConfig(Guid familyId, JsonObject body, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var old = await Config(familyId, ct);
        var cur = body["currency"] as JsonObject; var changesCurrency = cur != null && (old["currency"]?.ToJsonString() ?? "null") != cur.ToJsonString();
        await _a.RequirePermissionAsync(changesCurrency ? "shop.currency_manage_settings" : "shop.manage", familyId, ct);
        var days = I(body["orderExpiryDays"]) ?? 14; if (days is < 1 or > 365) throw ApiException.Validation("orderExpiryDays", "Expiry must be 1-365 days.");
        if (cur != null)
        {
            if (S(cur["nameAr"]).Trim().Length == 0 && S(cur["nameEn"]).Trim().Length == 0) throw ApiException.Validation("currency.name", "The currency needs a name.");
            if (S(cur["icon"]).Trim().Length == 0) throw ApiException.Validation("currency.icon", "The currency needs an icon.");
            if (!System.Text.RegularExpressions.Regex.IsMatch(S(cur["color"]), "^#[0-9a-fA-F]{6}$")) throw ApiException.Validation("currency.color", "Colour must look like #RRGGBB.");
        }
        var accent = S(body["accent"], "#6D1B3A"); if (!System.Text.RegularExpressions.Regex.IsMatch(accent, "^#[0-9a-fA-F]{6}$")) throw ApiException.Validation("accent", "Colour must look like #RRGGBB.");
        var clean = new JsonObject { ["familyId"] = familyId.ToString(), ["enabled"] = B(body["enabled"], true), ["titleAr"] = S(body["titleAr"]), ["titleEn"] = S(body["titleEn"]), ["accent"] = accent, ["bannerImage"] = body["bannerImage"] is JsonValue bi && bi.TryGetValue<string>(out var bis) ? bis : null, ["orderExpiryDays"] = days };
        if (cur != null) clean["currency"] = JsonNode.Parse(cur.ToJsonString()); else if (old["currency"] != null) clean["currency"] = JsonNode.Parse(old["currency"]!.ToJsonString());
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == ConfigKey, ct);
        if (row == null) { row = new ContentSetting { FamilyId = familyId, Key = ConfigKey, CreatedBy = _a.UserId }; _db.ContentSettings.Add(row); }
        row.Json = clean.ToJsonString(); row.UpdatedBy = _a.UserId;
        Audit(familyId, familyId.ToString(), changesCurrency ? "currency.save" : "config.save", "");
        await _db.SaveChangesAsync(ct); return clean;
    }

    // ---------------------------------------------------------------- banners
    private static JsonObject BannerJson(ContentItem c)
    {
        var o = JsonNode.Parse(c.Json) as JsonObject ?? new JsonObject();
        o["id"] = c.Id.ToString(); o["familyId"] = c.FamilyId.ToString(); o["status"] = c.Status; o["start"] = c.StartsAt == null ? null : Iso(c.StartsAt); o["end"] = c.EndsAt == null ? null : Iso(c.EndsAt); return o;
    }

    public async Task<JsonArray> Banners(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.banners_view", familyId, ct);
        var rows = await _db.ContentItems.Where(c => c.FamilyId == familyId && c.Kind == BannerKind).ToListAsync(ct);
        return new JsonArray(rows.Select(BannerJson).OrderBy(b => I(b["priority"]) ?? 0).ThenBy(b => S(b["id"])).Select(b => (JsonNode?)b).ToArray());
    }

    /// <summary>Banners a student may see right now (published and inside their window).</summary>
    public async Task<JsonArray> LiveBanners(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var now = _clock.UtcNow;
        var rows = await _db.ContentItems.Where(c => c.FamilyId == familyId && c.Kind == BannerKind && c.Status == "published" && (c.StartsAt == null || c.StartsAt <= now) && (c.EndsAt == null || now < c.EndsAt)).ToListAsync(ct);
        return new JsonArray(rows.Select(BannerJson).OrderBy(b => I(b["priority"]) ?? 0).ThenBy(b => S(b["id"])).Select(b => (JsonNode?)b).ToArray());
    }

    public async Task<JsonObject> SaveBanner(Guid familyId, Guid? id, JsonObject body, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var isNew = id == null; ContentItem? row = null;
        if (!isNew) row = await _db.ContentItems.FirstOrDefaultAsync(c => c.Id == id && c.FamilyId == familyId && c.Kind == BannerKind, ct) ?? throw ApiException.NotFound("Banner");
        await _a.RequirePermissionAsync(isNew ? "shop.banners_create" : "shop.banners_edit", familyId, ct);
        if (!Guid.TryParse(S(body["categoryId"]), out var cat) || !await _db.ShopCategories.AnyAsync(c => c.Id == cat && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found in this family.");
        if (S(body["titleAr"]).Trim().Length == 0 && S(body["titleEn"]).Trim().Length == 0) throw ApiException.Validation("title", "The banner needs a title.");
        var status = S(body["status"], "draft"); if (status is not ("draft" or "published" or "disabled")) throw ApiException.Validation("status", "Status must be draft, published or disabled.");
        DateTime? start = DateTime.TryParse(S(body["start"]), null, System.Globalization.DateTimeStyles.RoundtripKind, out var st) ? st.ToUniversalTime() : null;
        DateTime? end = DateTime.TryParse(S(body["end"]), null, System.Globalization.DateTimeStyles.RoundtripKind, out var en) ? en.ToUniversalTime() : null;
        if (start != null && end != null && end <= start) throw ApiException.Validation("end", "End must be after start.");
        var max = I(body["maxItems"]) ?? 8; if (max is < 1 or > 50) throw ApiException.Validation("maxItems", "Max items must be 1-50.");
        var picks = (body["productIds"] as JsonArray)?.Select(x => S(x)).Where(x => x.Length > 0).ToList() ?? new();
        foreach (var pid in picks) if (!Guid.TryParse(pid, out var g) || !await _db.ShopProducts.AnyAsync(p => p.Id == g && p.FamilyId == familyId && p.CategoryId == cat, ct)) throw ApiException.Validation("productIds", "Every picked product must belong to the banner's category.");
        // finer permissions (only when the part actually changes)
        var prev = row == null ? new JsonObject() : (JsonNode.Parse(row.Json) as JsonObject ?? new JsonObject());
        if (status == "published" && row?.Status != "published") await _a.RequirePermissionAsync("shop.banners_publish", familyId, ct);
        if (row != null ? (start != row.StartsAt || end != row.EndsAt) : (start != null || end != null)) await _a.RequirePermissionAsync("shop.banners_schedule", familyId, ct);
        if (picks.Count > 0 || (prev["productIds"] as JsonArray)?.Count > 0) { if ((prev["productIds"]?.ToJsonString() ?? "[]") != new JsonArray(picks.Select(x => (JsonNode?)JsonValue.Create(x)).ToArray()).ToJsonString() || B(prev["featuredOnly"], false) != B(body["featuredOnly"], false) || B(prev["discountedOnly"], false) != B(body["discountedOnly"], false)) await _a.RequirePermissionAsync("shop.banners_manage_products", familyId, ct); }
        if (row != null && Guid.TryParse(S(prev["categoryId"]), out var oldCat) && oldCat != cat) await _a.RequirePermissionAsync("shop.banners_manage_categories", familyId, ct);
        if (row != null && (I(prev["intervalSeconds"]) != I(body["intervalSeconds"]) || S(prev["animation"]) != S(body["animation"]) || B(prev["autoPlay"], true) != B(body["autoPlay"], true) || B(prev["swipe"], true) != B(body["swipe"], true))) await _a.RequirePermissionAsync("shop.banners_manage_carousel", familyId, ct);
        var json = new JsonObject
        {
            ["categoryId"] = cat.ToString(), ["titleAr"] = S(body["titleAr"]), ["titleEn"] = S(body["titleEn"]), ["subtitleAr"] = S(body["subtitleAr"]), ["subtitleEn"] = S(body["subtitleEn"]),
            ["image"] = body["image"] is JsonValue iv && iv.TryGetValue<string>(out var img) ? img : null,
            ["productIds"] = new JsonArray(picks.Select(x => (JsonNode?)JsonValue.Create(x)).ToArray()),
            ["featuredOnly"] = B(body["featuredOnly"], false), ["discountedOnly"] = B(body["discountedOnly"], false), ["availableOnly"] = B(body["availableOnly"], true),
            ["sort"] = S(body["sort"], "featured"), ["maxItems"] = max, ["autoPlay"] = B(body["autoPlay"], true), ["intervalSeconds"] = I(body["intervalSeconds"]) ?? 4, ["swipe"] = B(body["swipe"], true),
            ["animation"] = S(body["animation"], "slide"), ["showCountdown"] = B(body["showCountdown"], true), ["cta"] = S(body["cta"], "viewCategory"), ["ctaAr"] = S(body["ctaAr"]), ["ctaEn"] = S(body["ctaEn"]),
            ["priority"] = row == null ? (await _db.ContentItems.CountAsync(c => c.FamilyId == familyId && c.Kind == BannerKind, ct)) : (I(prev["priority"]) ?? 0),
        };
        if (row == null) { row = new ContentItem { Kind = BannerKind, FamilyId = familyId, CreatedBy = _a.UserId }; _db.ContentItems.Add(row); }
        row.Json = json.ToJsonString(); row.Status = status; row.StartsAt = start; row.EndsAt = end; row.UpdatedBy = _a.UserId;
        Audit(familyId, row.Id.ToString(), isNew ? "banner.create" : "banner.edit", status);
        await _db.SaveChangesAsync(ct); return BannerJson(row);
    }

    public async Task<JsonObject> SetBannerStatus(Guid familyId, Guid id, string status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.banners_publish", familyId, ct);
        if (status is not ("draft" or "published" or "disabled")) throw ApiException.Validation("status", "Status must be draft, published or disabled.");
        var row = await _db.ContentItems.FirstOrDefaultAsync(c => c.Id == id && c.FamilyId == familyId && c.Kind == BannerKind, ct) ?? throw ApiException.NotFound("Banner");
        var before = row.Status; row.Status = status; row.UpdatedBy = _a.UserId; Audit(familyId, id.ToString(), "banner.status", $"{before}->{status}");
        await _db.SaveChangesAsync(ct); return BannerJson(row);
    }

    public async Task<ApiResult> DeleteBanner(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.banners_delete", familyId, ct);
        var row = await _db.ContentItems.FirstOrDefaultAsync(c => c.Id == id && c.FamilyId == familyId && c.Kind == BannerKind, ct) ?? throw ApiException.NotFound("Banner");
        row.IsDeleted = true; Audit(familyId, id.ToString(), "banner.delete", ""); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> ReorderBanners(Guid familyId, List<Guid> ids, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.banners_reorder", familyId, ct);
        var rows = await _db.ContentItems.Where(c => c.FamilyId == familyId && c.Kind == BannerKind).ToListAsync(ct);
        if (ids.Distinct().Count() != ids.Count || ids.Any(i => rows.All(r => r.Id != i))) throw ApiException.Validation("ids", "Ids must be distinct banners of this family.");
        var rank = 0; foreach (var i in ids) { var r = rows.First(x => x.Id == i); var j = JsonNode.Parse(r.Json) as JsonObject ?? new JsonObject(); j["priority"] = rank++; r.Json = j.ToJsonString(); }
        foreach (var r in rows.Where(r => !ids.Contains(r.Id))) { var j = JsonNode.Parse(r.Json) as JsonObject ?? new JsonObject(); j["priority"] = rank++; r.Json = j.ToJsonString(); }
        Audit(familyId, familyId.ToString(), "banner.reorder", string.Join(",", ids)); await _db.SaveChangesAsync(ct); return NoContent();
    }

    // ---------------------------------------------------------------- audit
    public async Task<JsonArray> Audit(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (!await _a.CanPermitAsync("shop.manage", familyId, ct)) await _a.RequirePermissionAsync("shop.currency_view_transactions", familyId, ct);
        var rows = await _db.ContentAudits.Where(r => r.FamilyId == familyId && r.Kind == "shop").OrderByDescending(r => r.CreatedAt).Take(300).ToListAsync(ct);
        var names = await _db.Users.Where(u => rows.Select(r => r.ActorId).Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        return new JsonArray(rows.Select(r => (JsonNode?)new JsonObject { ["at"] = Iso(r.CreatedAt), ["actor"] = names.GetValueOrDefault(r.ActorId, ""), ["action"] = r.Action, ["target"] = r.ContentId, ["detail"] = r.Detail }).ToArray());
    }
}
