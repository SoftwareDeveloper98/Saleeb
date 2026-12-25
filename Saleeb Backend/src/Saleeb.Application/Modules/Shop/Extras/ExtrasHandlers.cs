using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Shop.Extras;

internal static class ShopExtras
{
    internal const string BannerKind = "shopBanner";
    internal const string ConfigKey = "shop.config";

    public static JsonObject DefaultConfig(Guid fam) => new()
    {
        ["familyId"] = fam.ToString(),
        ["enabled"] = true,
        ["titleAr"] = "",
        ["titleEn"] = "",
        ["accent"] = "#6D1B3A",
        ["orderExpiryDays"] = 14,
        ["currency"] = new JsonObject
        {
            ["nameAr"] = "نقطة",
            ["nameEn"] = "Point",
            ["pluralAr"] = "نقاط",
            ["pluralEn"] = "Points",
            ["icon"] = "stars",
            ["color"] = "#C9A227",
            ["format"] = "amountName",
            ["descriptionAr"] = "",
            ["descriptionEn"] = "",
            ["active"] = true,
        },
    };

    public static JsonObject BannerJson(ContentItem c)
    {
        var o = JsonNode.Parse(c.Json) as JsonObject ?? new JsonObject();
        o["id"] = c.Id.ToString();
        o["familyId"] = c.FamilyId.ToString();
        o["status"] = c.Status;
        o["start"] = c.StartsAt == null ? null : ShopJson.Iso(c.StartsAt);
        o["end"] = c.EndsAt == null ? null : ShopJson.Iso(c.EndsAt);
        return o;
    }
}

public sealed class GetShopConfigHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopConfigQuery, JsonObject>
{
    public async Task<JsonObject> Handle(GetShopConfigQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var row = await db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == request.FamilyId && c.Key == ShopExtras.ConfigKey, ct);
        var o = row == null ? ShopExtras.DefaultConfig(request.FamilyId) : (JsonNode.Parse(row.Json) as JsonObject ?? ShopExtras.DefaultConfig(request.FamilyId));
        o["familyId"] = request.FamilyId.ToString();
        return o;
    }
}

public sealed class SaveShopConfigHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<SaveShopConfigCommand, JsonObject>
{
    public async Task<JsonObject> Handle(SaveShopConfigCommand command, CancellationToken ct)
    {
        var familyId = command.FamilyId;
        var body = command.Body;
        await access.EnsureFamilyAsync(familyId, ct);
        var row = await db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == ShopExtras.ConfigKey, ct);
        var old = row == null ? ShopExtras.DefaultConfig(familyId) : (JsonNode.Parse(row.Json) as JsonObject ?? ShopExtras.DefaultConfig(familyId));
        old["familyId"] = familyId.ToString();
        var cur = body["currency"] as JsonObject;
        var changesCurrency = cur != null && (old["currency"]?.ToJsonString() ?? "null") != cur.ToJsonString();
        await access.RequirePermissionAsync(changesCurrency ? "shop.currency_manage_settings" : "shop.manage", familyId, ct);
        var days = ShopJson.I(body["orderExpiryDays"]) ?? 14;
        if (days is < 1 or > 365) throw ApiException.Validation("orderExpiryDays", "Expiry must be 1-365 days.");
        if (cur != null)
        {
            if (ShopJson.S(cur["nameAr"]).Trim().Length == 0 && ShopJson.S(cur["nameEn"]).Trim().Length == 0) throw ApiException.Validation("currency.name", "The currency needs a name.");
            if (ShopJson.S(cur["icon"]).Trim().Length == 0) throw ApiException.Validation("currency.icon", "The currency needs an icon.");
            if (!Regex.IsMatch(ShopJson.S(cur["color"]), "^#[0-9a-fA-F]{6}$")) throw ApiException.Validation("currency.color", "Colour must look like #RRGGBB.");
        }
        var accent = ShopJson.S(body["accent"], "#6D1B3A");
        if (!Regex.IsMatch(accent, "^#[0-9a-fA-F]{6}$")) throw ApiException.Validation("accent", "Colour must look like #RRGGBB.");
        var clean = new JsonObject
        {
            ["familyId"] = familyId.ToString(),
            ["enabled"] = ShopJson.B(body["enabled"], true),
            ["titleAr"] = ShopJson.S(body["titleAr"]),
            ["titleEn"] = ShopJson.S(body["titleEn"]),
            ["accent"] = accent,
            ["bannerImage"] = body["bannerImage"] is JsonValue bi && bi.TryGetValue<string>(out var bis) ? bis : null,
            ["orderExpiryDays"] = days,
        };
        if (cur != null) clean["currency"] = JsonNode.Parse(cur.ToJsonString());
        else if (old["currency"] != null) clean["currency"] = JsonNode.Parse(old["currency"]!.ToJsonString());
        if (row == null) { row = new ContentSetting { FamilyId = familyId, Key = ShopExtras.ConfigKey, CreatedBy = access.UserId }; db.ContentSettings.Add(row); }
        row.Json = clean.ToJsonString();
        row.UpdatedBy = access.UserId;
        support.Audit(familyId, familyId.ToString(), changesCurrency ? "currency.save" : "config.save", "");
        await db.SaveChangesAsync(ct);
        return clean;
    }
}

public sealed class GetShopBannersHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopBannersQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetShopBannersQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.banners_view", request.FamilyId, ct);
        var rows = await db.ContentItems.Where(c => c.FamilyId == request.FamilyId && c.Kind == ShopExtras.BannerKind).ToListAsync(ct);
        return new JsonArray(rows.Select(ShopExtras.BannerJson).OrderBy(b => ShopJson.I(b["priority"]) ?? 0).ThenBy(b => ShopJson.S(b["id"])).Select(b => (JsonNode?)b).ToArray());
    }
}

public sealed class GetLiveShopBannersHandler(IShopDbContext db, IAccessService access, IClock clock)
    : IQueryHandler<GetLiveShopBannersQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetLiveShopBannersQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var now = clock.UtcNow;
        var rows = await db.ContentItems.Where(c => c.FamilyId == request.FamilyId && c.Kind == ShopExtras.BannerKind && c.Status == "published" && (c.StartsAt == null || c.StartsAt <= now) && (c.EndsAt == null || now < c.EndsAt)).ToListAsync(ct);
        return new JsonArray(rows.Select(ShopExtras.BannerJson).OrderBy(b => ShopJson.I(b["priority"]) ?? 0).ThenBy(b => ShopJson.S(b["id"])).Select(b => (JsonNode?)b).ToArray());
    }
}

public sealed class SaveShopBannerHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<SaveShopBannerCommand, JsonObject>
{
    public async Task<JsonObject> Handle(SaveShopBannerCommand command, CancellationToken ct)
    {
        var familyId = command.FamilyId;
        var id = command.Id;
        var body = command.Body;
        await access.EnsureFamilyAsync(familyId, ct);
        var isNew = id == null;
        ContentItem? row = null;
        if (!isNew) row = await db.ContentItems.FirstOrDefaultAsync(c => c.Id == id && c.FamilyId == familyId && c.Kind == ShopExtras.BannerKind, ct) ?? throw ApiException.NotFound("Banner");
        await access.RequirePermissionAsync(isNew ? "shop.banners_create" : "shop.banners_edit", familyId, ct);
        if (!Guid.TryParse(ShopJson.S(body["categoryId"]), out var cat) || !await db.ShopCategories.AnyAsync(c => c.Id == cat && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found in this family.");
        if (ShopJson.S(body["titleAr"]).Trim().Length == 0 && ShopJson.S(body["titleEn"]).Trim().Length == 0) throw ApiException.Validation("title", "The banner needs a title.");
        var status = ShopJson.S(body["status"], "draft");
        if (status is not ("draft" or "published" or "disabled")) throw ApiException.Validation("status", "Status must be draft, published or disabled.");
        DateTime? start = DateTime.TryParse(ShopJson.S(body["start"]), null, System.Globalization.DateTimeStyles.RoundtripKind, out var st) ? st.ToUniversalTime() : null;
        DateTime? end = DateTime.TryParse(ShopJson.S(body["end"]), null, System.Globalization.DateTimeStyles.RoundtripKind, out var en) ? en.ToUniversalTime() : null;
        if (start != null && end != null && end <= start) throw ApiException.Validation("end", "End must be after start.");
        var max = ShopJson.I(body["maxItems"]) ?? 8;
        if (max is < 1 or > 50) throw ApiException.Validation("maxItems", "Max items must be 1-50.");
        var picks = (body["productIds"] as JsonArray)?.Select(x => ShopJson.S(x)).Where(x => x.Length > 0).ToList() ?? new();
        foreach (var pid in picks)
            if (!Guid.TryParse(pid, out var g) || !await db.ShopProducts.AnyAsync(p => p.Id == g && p.FamilyId == familyId && p.CategoryId == cat, ct))
                throw ApiException.Validation("productIds", "Every picked product must belong to the banner's category.");
        // finer permissions (only when the part actually changes)
        var prev = row == null ? new JsonObject() : (JsonNode.Parse(row.Json) as JsonObject ?? new JsonObject());
        if (status == "published" && row?.Status != "published") await access.RequirePermissionAsync("shop.banners_publish", familyId, ct);
        if (row != null ? (start != row.StartsAt || end != row.EndsAt) : (start != null || end != null)) await access.RequirePermissionAsync("shop.banners_schedule", familyId, ct);
        if (picks.Count > 0 || (prev["productIds"] as JsonArray)?.Count > 0)
        {
            if ((prev["productIds"]?.ToJsonString() ?? "[]") != new JsonArray(picks.Select(x => (JsonNode?)JsonValue.Create(x)).ToArray()).ToJsonString()
                || ShopJson.B(prev["featuredOnly"], false) != ShopJson.B(body["featuredOnly"], false)
                || ShopJson.B(prev["discountedOnly"], false) != ShopJson.B(body["discountedOnly"], false))
                await access.RequirePermissionAsync("shop.banners_manage_products", familyId, ct);
        }
        if (row != null && Guid.TryParse(ShopJson.S(prev["categoryId"]), out var oldCat) && oldCat != cat) await access.RequirePermissionAsync("shop.banners_manage_categories", familyId, ct);
        if (row != null && (ShopJson.I(prev["intervalSeconds"]) != ShopJson.I(body["intervalSeconds"]) || ShopJson.S(prev["animation"]) != ShopJson.S(body["animation"]) || ShopJson.B(prev["autoPlay"], true) != ShopJson.B(body["autoPlay"], true) || ShopJson.B(prev["swipe"], true) != ShopJson.B(body["swipe"], true))) await access.RequirePermissionAsync("shop.banners_manage_carousel", familyId, ct);
        var json = new JsonObject
        {
            ["categoryId"] = cat.ToString(),
            ["titleAr"] = ShopJson.S(body["titleAr"]),
            ["titleEn"] = ShopJson.S(body["titleEn"]),
            ["subtitleAr"] = ShopJson.S(body["subtitleAr"]),
            ["subtitleEn"] = ShopJson.S(body["subtitleEn"]),
            ["image"] = body["image"] is JsonValue iv && iv.TryGetValue<string>(out var img) ? img : null,
            ["productIds"] = new JsonArray(picks.Select(x => (JsonNode?)JsonValue.Create(x)).ToArray()),
            ["featuredOnly"] = ShopJson.B(body["featuredOnly"], false),
            ["discountedOnly"] = ShopJson.B(body["discountedOnly"], false),
            ["availableOnly"] = ShopJson.B(body["availableOnly"], true),
            ["sort"] = ShopJson.S(body["sort"], "featured"),
            ["maxItems"] = max,
            ["autoPlay"] = ShopJson.B(body["autoPlay"], true),
            ["intervalSeconds"] = ShopJson.I(body["intervalSeconds"]) ?? 4,
            ["swipe"] = ShopJson.B(body["swipe"], true),
            ["animation"] = ShopJson.S(body["animation"], "slide"),
            ["showCountdown"] = ShopJson.B(body["showCountdown"], true),
            ["cta"] = ShopJson.S(body["cta"], "viewCategory"),
            ["ctaAr"] = ShopJson.S(body["ctaAr"]),
            ["ctaEn"] = ShopJson.S(body["ctaEn"]),
            ["priority"] = row == null ? (await db.ContentItems.CountAsync(c => c.FamilyId == familyId && c.Kind == ShopExtras.BannerKind, ct)) : (ShopJson.I(prev["priority"]) ?? 0),
        };
        if (row == null) { row = new ContentItem { Kind = ShopExtras.BannerKind, FamilyId = familyId, CreatedBy = access.UserId }; db.ContentItems.Add(row); }
        row.Json = json.ToJsonString();
        row.Status = status;
        row.StartsAt = start;
        row.EndsAt = end;
        row.UpdatedBy = access.UserId;
        support.Audit(familyId, row.Id.ToString(), isNew ? "banner.create" : "banner.edit", status);
        await db.SaveChangesAsync(ct);
        return ShopExtras.BannerJson(row);
    }
}

public sealed class SetShopBannerStatusHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<SetShopBannerStatusCommand, JsonObject>
{
    public async Task<JsonObject> Handle(SetShopBannerStatusCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        await access.RequirePermissionAsync("shop.banners_publish", command.FamilyId, ct);
        var status = command.Status;
        if (status is not ("draft" or "published" or "disabled")) throw ApiException.Validation("status", "Status must be draft, published or disabled.");
        var row = await db.ContentItems.FirstOrDefaultAsync(c => c.Id == command.Id && c.FamilyId == command.FamilyId && c.Kind == ShopExtras.BannerKind, ct) ?? throw ApiException.NotFound("Banner");
        var before = row.Status;
        row.Status = status;
        row.UpdatedBy = access.UserId;
        support.Audit(command.FamilyId, command.Id.ToString(), "banner.status", $"{before}->{status}");
        await db.SaveChangesAsync(ct);
        return ShopExtras.BannerJson(row);
    }
}

public sealed class DeleteShopBannerHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<DeleteShopBannerCommand, ApiResult>
{
    public async Task<ApiResult> Handle(DeleteShopBannerCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        await access.RequirePermissionAsync("shop.banners_delete", command.FamilyId, ct);
        var row = await db.ContentItems.FirstOrDefaultAsync(c => c.Id == command.Id && c.FamilyId == command.FamilyId && c.Kind == ShopExtras.BannerKind, ct) ?? throw ApiException.NotFound("Banner");
        row.IsDeleted = true;
        support.Audit(command.FamilyId, command.Id.ToString(), "banner.delete", "");
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}

public sealed class ReorderShopBannersHandler(IShopDbContext db, IAccessService access, ShopSupport support)
    : ICommandHandler<ReorderShopBannersCommand, ApiResult>
{
    public async Task<ApiResult> Handle(ReorderShopBannersCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        await access.RequirePermissionAsync("shop.banners_reorder", command.FamilyId, ct);
        var ids = command.Ids;
        var rows = await db.ContentItems.Where(c => c.FamilyId == command.FamilyId && c.Kind == ShopExtras.BannerKind).ToListAsync(ct);
        if (ids.Distinct().Count() != ids.Count || ids.Any(i => rows.All(r => r.Id != i))) throw ApiException.Validation("ids", "Ids must be distinct banners of this family.");
        var rank = 0;
        foreach (var i in ids)
        {
            var r = rows.First(x => x.Id == i);
            var j = JsonNode.Parse(r.Json) as JsonObject ?? new JsonObject();
            j["priority"] = rank++;
            r.Json = j.ToJsonString();
        }
        foreach (var r in rows.Where(r => !ids.Contains(r.Id)))
        {
            var j = JsonNode.Parse(r.Json) as JsonObject ?? new JsonObject();
            j["priority"] = rank++;
            r.Json = j.ToJsonString();
        }
        support.Audit(command.FamilyId, command.FamilyId.ToString(), "banner.reorder", string.Join(",", ids));
        await db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}

public sealed class GetShopAuditHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopAuditQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetShopAuditQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        if (!await access.CanPermitAsync("shop.manage", request.FamilyId, ct)) await access.RequirePermissionAsync("shop.currency_view_transactions", request.FamilyId, ct);
        var rows = await db.ContentAudits.Where(r => r.FamilyId == request.FamilyId && r.Kind == "shop").OrderByDescending(r => r.CreatedAt).Take(300).ToListAsync(ct);
        var actorIds = rows.Select(r => r.ActorId).Distinct().ToList();
        var names = await db.Users.Where(u => actorIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        return new JsonArray(rows.Select(r => (JsonNode?)new JsonObject
        {
            ["at"] = ShopJson.Iso(r.CreatedAt),
            ["actor"] = names.GetValueOrDefault(r.ActorId, ""),
            ["action"] = r.Action,
            ["target"] = r.ContentId,
            ["detail"] = r.Detail,
        }).ToArray());
    }
}
