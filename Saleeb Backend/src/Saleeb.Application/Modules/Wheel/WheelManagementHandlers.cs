using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using static Saleeb.Application.Modules.Wheel.WheelSupport;

namespace Saleeb.Application.Modules.Wheel;

public sealed class SaveWheelHandler(WheelSupport support) : ICommandHandler<SaveWheelCommand, JsonObject>
{
    private static readonly string[] PrizeCategories = { "points", "stafro", "reward", "voucher", "coupon", "badge", "achievement", "gift", "custom", "none" };

    public async Task<JsonObject> Handle(SaveWheelCommand command, CancellationToken ct)
    {
        var id = command.Id;
        var body = command.Body;
        var db = support.Db;
        if (!Guid.TryParse(S(body["familyId"]), out var familyId)) throw ApiException.Validation("familyId", "lw.v.family");
        if (!await db.Families.AnyAsync(f => f.Id == familyId, ct)) throw ApiException.Validation("familyId", "lw.v.family");
        var d = await db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct);
        if (d != null && d.FamilyId != familyId) throw ApiException.Validation("familyId", "lw.v.familyLocked");
        var oldJson = d == null ? null : WheelJson(d);
        var published = B(body["published"], false);
        foreach (var need in Needed(oldJson, body)) await support.Perm(need, familyId, ct);
        if (string.IsNullOrWhiteSpace(S(body["nameAr"]) + S(body["nameEn"]))) throw ApiException.Validation("nameAr", "seasons.needName");
        var s = Day(body["start"]);
        var e = Day(body["end"]);
        if (s != null && e != null && e < s) throw ApiException.Validation("end", "seasons.endBeforeStart");
        var prizes = Prizes(body).OfType<JsonObject>().ToList();
        if (prizes.Any(p => (I(p["quantity"]) ?? 0) < 0)) throw ApiException.Validation("prizes", "lw.v.stock");
        if (prizes.Any(p => !PrizeCategories.Contains(S(p["category"], "custom")))) throw ApiException.Validation("prizes", "lw.v.category");
        if (prizes.Select(p => S(p["id"])).Distinct().Count() != prizes.Count || prizes.Any(p => S(p["id"]).Length == 0)) throw ApiException.Validation("prizes", "lw.v.prizeIds");
        if (published && WheelRules.Validate(body).errors.Count > 0) throw ApiException.Validation("prizes", "wheel.err.misconfigured");
        var stored = (JsonObject)JsonNode.Parse(body.ToJsonString())!;
        foreach (var k in new[] { "id", "familyId", "published", "archived" }) stored.Remove(k);
        if (stored.ToJsonString().Length > 256 * 1024) throw ApiException.Validation("wheel", "Wheel definition is too large.");
        if (d == null) { d = new LuckyWheelDoc { Id = id, FamilyId = familyId, CreatedBy = support.Access.UserId }; db.LuckyWheels.Add(d); }
        d.Json = stored.ToJsonString();
        d.Published = published && !(oldJson != null && B(oldJson["archived"], false));
        d.UpdatedBy = support.Access.UserId;
        d.Version++;
        await db.SaveChangesAsync(ct);
        await support.Audit(familyId, oldJson == null ? "wheel.create" : "wheel.update", id.ToString());
        return WheelJson(d);
    }
}

public sealed class ArchiveWheelHandler(WheelSupport support) : ICommandHandler<ArchiveWheelCommand, ApiResult>
{
    public async Task<ApiResult> Handle(ArchiveWheelCommand command, CancellationToken ct)
    {
        var id = command.Id;
        var d = await support.Db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct) ?? throw ApiException.NotFound("Wheel");
        await support.Perm("manage_settings", d.FamilyId, ct);
        d.Archived = command.Archived;
        if (command.Archived) d.Published = false;
        d.Version++;
        await support.Db.SaveChangesAsync(ct);
        await support.Audit(d.FamilyId, command.Archived ? "wheel.archive" : "wheel.restore", id.ToString());
        return ApiResult.NoContent();
    }
}

public sealed class DeleteWheelHandler(WheelSupport support) : ICommandHandler<DeleteWheelCommand, ApiResult>
{
    public async Task<ApiResult> Handle(DeleteWheelCommand command, CancellationToken ct)
    {
        var id = command.Id;
        var d = await support.Db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == id, ct) ?? throw ApiException.NotFound("Wheel");
        await support.Perm("manage_settings", d.FamilyId, ct);
        if (await support.Db.WheelSpins.AnyAsync(s => s.WheelId == id, ct)) throw ApiException.Validation("wheel", "wheel.err.hasSpins");
        d.IsDeleted = true;
        await support.Db.SaveChangesAsync(ct);
        await support.Audit(d.FamilyId, "wheel.delete", id.ToString());
        return ApiResult.NoContent();
    }
}
