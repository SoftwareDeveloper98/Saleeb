using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using static Saleeb.Application.Modules.Wheel.WheelSupport;

namespace Saleeb.Application.Modules.Wheel;

public sealed class GetWheelSettingsHandler(WheelSupport support) : IQueryHandler<GetWheelSettingsQuery, JsonObject>
{
    public async Task<JsonObject> Handle(GetWheelSettingsQuery request, CancellationToken ct)
    {
        var s = await support.Db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct);
        var o = s == null ? new JsonObject() : Obj(s.Json);
        return new JsonObject { ["enabled"] = B(o["enabled"], true), ["skinOverrideSeasonId"] = o["skinOverrideSeasonId"]?.GetValue<string>() };
    }
}

public sealed class SaveWheelSettingsHandler(WheelSupport support) : ICommandHandler<SaveWheelSettingsCommand, JsonObject>
{
    public async Task<JsonObject> Handle(SaveWheelSettingsCommand command, CancellationToken ct)
    {
        if ((await support.Access.ScopeAsync(ct)).IsAdmin == false) throw ApiException.Forbidden("Only the admin changes the global wheel switch.");
        var body = command.Body;
        var s = await support.Db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct);
        if (s == null) { s = new AppSetting { Key = "wheel.settings", CreatedBy = support.Access.UserId }; support.Db.AppSettings.Add(s); }
        s.Json = new JsonObject { ["enabled"] = B(body["enabled"], true), ["skinOverrideSeasonId"] = body["skinOverrideSeasonId"]?.GetValue<string>() }.ToJsonString();
        s.UpdatedBy = support.Access.UserId;
        await support.Db.SaveChangesAsync(ct);
        var saved = await support.Db.AppSettings.FirstOrDefaultAsync(x => x.Key == "wheel.settings", ct);
        var o = saved == null ? new JsonObject() : Obj(saved.Json);
        return new JsonObject { ["enabled"] = B(o["enabled"], true), ["skinOverrideSeasonId"] = o["skinOverrideSeasonId"]?.GetValue<string>() };
    }
}

public sealed class GetAllWheelsHandler(WheelSupport support) : IQueryHandler<GetAllWheelsQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetAllWheelsQuery request, CancellationToken ct)
    {
        if ((await support.Access.ScopeAsync(ct)).IsStudent) throw ApiException.Forbidden();
        var fams = await support.ViewableFamilies("view", ct);
        var list = await support.Db.LuckyWheels.Where(w => fams.Contains(w.FamilyId)).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        return new JsonArray(list.Select(w => (JsonNode)WheelJson(w)).ToArray());
    }
}

public sealed class GetFamilyWheelsHandler(WheelSupport support) : IQueryHandler<GetFamilyWheelsQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetFamilyWheelsQuery request, CancellationToken ct)
    {
        await support.Perm("view", request.FamilyId, ct);
        var list = await support.Db.LuckyWheels.Where(w => w.FamilyId == request.FamilyId).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        return new JsonArray(list.Select(w => (JsonNode)WheelJson(w)).ToArray());
    }
}

public sealed class GetLiveWheelsHandler(WheelSupport support) : IQueryHandler<GetLiveWheelsQuery, JsonArray>
{
    public async Task<JsonArray> Handle(GetLiveWheelsQuery request, CancellationToken ct)
    {
        var res = new JsonArray();
        if (!await support.FeatureOn(ct)) return res;
        var s = await support.Access.ScopeAsync(ct);
        var fams = s.IsStudent ? s.FamilyIds.ToList() : await support.ViewableFamilies("view", ct);
        var now = support.Clock.UtcNow;
        var today = CairoWall(now).Date;
        var list = await support.Db.LuckyWheels.Where(w => fams.Contains(w.FamilyId) && w.Published && !w.Archived).OrderBy(w => w.CreatedAt).ToListAsync(ct);
        foreach (var w in list)
        {
            var j = WheelJson(w);
            if (!IsLive(j, w.Published, w.Archived)) continue;
            var c = await support.LoadCfg(w.FamilyId, ct);
            if (!c.Enabled || !c.RegEnabled) continue;
            var end = Day(j["end"]);
            if (end != null && today > end) continue;
            res.Add(j);
        }
        return res;
    }
}
