using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using static Saleeb.Application.Modules.Wheel.WheelSupport;

namespace Saleeb.Application.Modules.Wheel;

public sealed class GetWheelHistoryHandler(WheelSupport support) : IQueryHandler<GetWheelHistoryQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetWheelHistoryQuery request, CancellationToken ct)
    {
        var q = request.Filter;
        var sc = await support.Access.ScopeAsync(ct);
        if (sc.IsStudent) throw ApiException.Forbidden();
        var fams = await support.ViewableFamilies("view_history", ct);
        if (fams.Count == 0) throw ApiException.Forbidden();
        if (q.FamilyId != null && !fams.Contains(q.FamilyId.Value)) throw ApiException.Forbidden();
        var x = support.Db.WheelSpins.Where(s => fams.Contains(s.FamilyId));
        if (q.FamilyId != null) x = x.Where(s => s.FamilyId == q.FamilyId);
        if (q.WheelId != null) x = x.Where(s => s.WheelId == q.WheelId);
        if (q.UserId != null) x = x.Where(s => s.UserId == q.UserId);
        if (q.GradeId != null) x = x.Where(s => s.GradeId == q.GradeId);
        if (!string.IsNullOrEmpty(q.PrizeId)) x = x.Where(s => s.PrizeId == q.PrizeId);
        if (q.From != null) x = x.Where(s => s.At >= StartOfCairoDayUtc(q.From.Value.ToUniversalTime()));
        if (q.To != null) x = x.Where(s => s.At < StartOfNextCairoDayUtc(q.To.Value.ToUniversalTime()));
        var list = await x.OrderByDescending(s => s.At).Take(2000).ToListAsync(ct);
        return new JsonArray(list.Select(s => (JsonNode)SpinJson(s)).ToArray());
    }
}

public sealed class GetMyWheelHistoryHandler(WheelSupport support) : IQueryHandler<GetMyWheelHistoryQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetMyWheelHistoryQuery request, CancellationToken ct)
    {
        var me = support.Access.UserId;
        var now = support.Clock.UtcNow;
        var db = support.Db;
        var spins = await db.WheelSpins.Where(s => s.UserId == me).OrderByDescending(s => s.At).Take(500).ToListAsync(ct);
        var wheelIds = spins.Select(s => s.WheelId).Distinct().ToList();
        var wheels = await db.LuckyWheels.Where(w => wheelIds.Contains(w.Id)).ToDictionaryAsync(w => w.Id, ct);
        var ids = spins.Select(s => s.Id).ToList();
        var reds = await db.PrizeRedemptions.Where(r => ids.Contains(r.SpinId)).ToDictionaryAsync(r => r.SpinId, ct);
        var campIds = spins.Where(s => s.CampaignId != null).Select(s => s.CampaignId!.Value).Distinct().ToList();
        var camps = (await db.ContentItems.Where(x => x.Kind == HotCampaignOperations.Kind && campIds.Contains(x.Id)).ToListAsync(ct)).ToDictionary(x => x.Id, HotCampaignOperations.Json);
        var res = new JsonArray();
        foreach (var s in spins)
        {
            var w = wheels.TryGetValue(s.WheelId, out var d) ? WheelJson(d) : null;
            var camp = s.CampaignId != null && camps.TryGetValue(s.CampaignId.Value, out var cj) ? cj : null;
            res.Add(new JsonObject
            {
                ["spin"] = SpinJson(s),
                ["wheelNameAr"] = w == null ? (camp == null ? s.WheelId.ToString() : S(camp["nameAr"])) : S(w["nameAr"]),
                ["wheelNameEn"] = w == null ? (camp == null ? s.WheelId.ToString() : S(camp["nameEn"])) : S(w["nameEn"]),
                ["campaignNameAr"] = camp == null ? null : S(camp["nameAr"]),
                ["campaignNameEn"] = camp == null ? null : S(camp["nameEn"]),
                ["redemption"] = reds.TryGetValue(s.Id, out var r) ? RedJson(r, now) : null,
            });
        }
        return res;
    }
}

public sealed class GetWheelConfigHandler(WheelSupport support) : IQueryHandler<GetWheelConfigQuery, JsonObject>
{
    public async Task<JsonObject> Handle(GetWheelConfigQuery request, CancellationToken ct)
    {
        await support.Perm("view", request.FamilyId, ct);
        return (await support.LoadCfg(request.FamilyId, ct)).Raw;
    }
}

public sealed class SaveWheelConfigHandler(WheelSupport support) : ICommandHandler<SaveWheelConfigCommand, ApiResult>
{
    public async Task<ApiResult> Handle(SaveWheelConfigCommand command, CancellationToken ct)
    {
        var familyId = command.FamilyId;
        var body = command.Body;
        var db = support.Db;
        if (!await db.Families.AnyAsync(f => f.Id == familyId, ct)) throw ApiException.Validation("familyId", "lw.v.family");
        body["familyId"] = familyId.ToString();
        var next = ParseCfg(familyId, body);
        var old = await support.LoadCfg(familyId, ct);
        if ((I((next.Raw["regular"] as JsonObject)?["freePerDay"]) ?? 0) < 0 || (I((next.Raw["hot"] as JsonObject)?["freePerDay"]) ?? 0) < 0) throw ApiException.Validation("regular", "lw.v.limit");
        var need = new HashSet<string>();
        string Lim(WheelCfg c) => Canon(c.Raw["regular"]) + Canon(c.Raw["hot"]) + Canon(c.Raw["reset"]);
        if (Lim(old) != Lim(next)) need.Add("manage_daily_limits");
        if (Canon(old.Raw["points"]) != Canon(next.Raw["points"])) need.Add("manage_points_spins");
        if (old.Enabled != next.Enabled || old.LowStock != next.LowStock || S(old.Raw["titleAr"]) != S(next.Raw["titleAr"]) || S(old.Raw["titleEn"]) != S(next.Raw["titleEn"])) need.Add("manage_settings");
        foreach (var n in need) await support.Perm(n, familyId, ct);
        if (need.Count == 0) return ApiResult.NoContent();
        var row = await db.FamilyWheelCfgs.FirstOrDefaultAsync(c => c.FamilyId == familyId, ct);
        if (row == null) { row = new FamilyWheelCfg { FamilyId = familyId, CreatedBy = support.Access.UserId }; db.FamilyWheelCfgs.Add(row); }
        row.Json = next.Raw.ToJsonString();
        row.UpdatedBy = support.Access.UserId;
        await db.SaveChangesAsync(ct);
        await support.Audit(familyId, "config.update", detail: string.Join(',', need));
        return ApiResult.NoContent();
    }
}

public sealed class GetWheelRedemptionsHandler(WheelSupport support) : IQueryHandler<GetWheelRedemptionsQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetWheelRedemptionsQuery request, CancellationToken ct)
    {
        var familyId = request.FamilyId;
        if (!await support.Can("manage_redemptions", familyId, ct)) await support.Perm("view_history", familyId, ct);
        var now = support.Clock.UtcNow;
        var list = await support.Db.PrizeRedemptions.Where(r => r.FamilyId == familyId).OrderByDescending(r => r.CreatedAt).ToListAsync(ct);
        return new JsonArray(list.Select(r => (JsonNode)RedJson(r, now)).ToArray());
    }
}

public sealed class SetWheelRedemptionStatusHandler(WheelSupport support, INotifier notify)
    : ICommandHandler<SetWheelRedemptionStatusCommand, ApiResult>
{
    private static readonly Dictionary<string, string[]> Flow = new()
    {
        ["pending"] = new[] { "approved", "rejected", "expired" },
        ["approved"] = new[] { "redeemed", "rejected", "expired" },
    };

    public async Task<ApiResult> Handle(SetWheelRedemptionStatusCommand command, CancellationToken ct)
    {
        var db = support.Db;
        var r = await db.PrizeRedemptions.FirstOrDefaultAsync(x => x.Id == command.Id, ct) ?? throw ApiException.NotFound("Redemption");
        await support.Perm("manage_redemptions", r.FamilyId, ct);
        var now = support.Clock.UtcNow;
        var cur = RedStatus(r, now);
        if (!Flow.TryGetValue(cur, out var nexts) || !nexts.Contains(command.Status)) throw ApiException.Validation("status", "lw.err.redeemFlow");
        r.Status = command.Status;
        r.StatusBy = support.Access.UserId;
        r.StatusAt = now;
        if (command.Note != null) r.Note = command.Note.Length > 500 ? command.Note[..500] : command.Note;
        await db.SaveChangesAsync(ct);
        await support.Audit(r.FamilyId, "redemption." + command.Status, r.Id.ToString());
        if (command.Status == "approved") await notify.SendAsync(r.UserId, "Ø¬Ø§Ø¦Ø²ØªÙƒ Ø¬Ø§Ù‡Ø²Ø© Ù„Ù„Ø§Ø³ØªÙ„Ø§Ù…", "Ø¬Ø§Ø¦Ø²ØªÙƒ Ø¬Ø§Ù‡Ø²Ø© Ù„Ù„Ø§Ø³ØªÙ„Ø§Ù…", "announcement", ct, "/shared/spin", "Your prize is ready", "Your prize is ready");
        return ApiResult.NoContent();
    }
}

public sealed class GetWheelStatsHandler(WheelSupport support) : IQueryHandler<GetWheelStatsQuery, JsonObject>
{
    public async Task<JsonObject> Handle(GetWheelStatsQuery request, CancellationToken ct)
    {
        var familyId = request.FamilyId;
        await support.Perm("view_analytics", familyId, ct);
        var db = support.Db;
        var now = support.Clock.UtcNow;
        var cfg = await support.LoadCfg(familyId, ct);
        var spins = await db.WheelSpins.Where(s => s.FamilyId == familyId).Select(s => new { s.PrizeId, s.UserId, s.SpinType, s.CampaignId }).ToListAsync(ct);
        var byPrize = spins.GroupBy(s => s.PrizeId).ToDictionary(g => g.Key, g => g.Count());
        var reds = (await db.PrizeRedemptions.Where(r => r.FamilyId == familyId).ToListAsync(ct)).GroupBy(r => RedStatus(r, now)).ToDictionary(g => g.Key, g => g.Count());
        var inventory = new JsonObject();
        var low = new JsonObject();
        foreach (var w in await db.LuckyWheels.Where(w => w.FamilyId == familyId).ToListAsync(ct))
            foreach (var p in Segments(WheelJson(w)))
            {
                var q = I(p["quantity"]);
                if (q == null || TryAgain(p)) continue;
                var k = $"{w.Id}/{S(p["id"])}";
                inventory[k] = q;
                if (q <= cfg.LowStock) low[k] = q;
            }
        var spent = await db.WheelExtraSpins.Where(e => e.FamilyId == familyId).SumAsync(e => (int?)e.Points, ct) ?? 0;
        return new JsonObject
        {
            ["familyId"] = familyId.ToString(),
            ["totalSpins"] = spins.Count,
            ["uniqueParticipants"] = spins.Select(s => s.UserId).Distinct().Count(),
            ["freeSpins"] = spins.Count(s => s.SpinType != "points"),
            ["pointsSpins"] = spins.Count(s => s.SpinType == "points"),
            ["pointsSpent"] = spent,
            ["byPrize"] = new JsonObject(byPrize.Select(kv => KeyValuePair.Create(kv.Key, (JsonNode?)kv.Value))),
            ["byCampaign"] = new JsonObject(spins.Where(x => x.CampaignId != null).GroupBy(x => x.CampaignId!.Value.ToString()).Select(g => KeyValuePair.Create(g.Key, (JsonNode?)g.Count()))),
            ["redemptions"] = new JsonObject(reds.Select(kv => KeyValuePair.Create(kv.Key, (JsonNode?)kv.Value))),
            ["lowStock"] = low,
            ["inventory"] = inventory,
        };
    }
}

public sealed class GetWheelAuditHandler(WheelSupport support) : IQueryHandler<GetWheelAuditQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetWheelAuditQuery request, CancellationToken ct)
    {
        await support.Perm("view_history", request.FamilyId, ct);
        var list = await support.Db.WheelAudits.Where(a => a.FamilyId == request.FamilyId).OrderByDescending(a => a.CreatedAt).Take(500).ToListAsync(ct);
        return new JsonArray(list.Select(a => (JsonNode)new JsonObject
        {
            ["id"] = a.Id.ToString(),
            ["at"] = Iso(a.CreatedAt),
            ["actorId"] = a.ActorId.ToString(),
            ["familyId"] = a.FamilyId.ToString(),
            ["action"] = a.Action,
            ["target"] = a.Target,
            ["detail"] = a.Detail,
        }).ToArray());
    }
}

public sealed class GetWheelPointsTransactionsHandler(WheelSupport support) : IQueryHandler<GetWheelPointsTransactionsQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetWheelPointsTransactionsQuery request, CancellationToken ct)
    {
        await support.Perm("view_history", request.FamilyId, ct);
        var list = await support.Db.WheelExtraSpins.Where(e => e.FamilyId == request.FamilyId).OrderByDescending(e => e.At).Take(1000).ToListAsync(ct);
        return new JsonArray(list.Select(e => (JsonNode)ExtraJson(e)).ToArray());
    }
}
