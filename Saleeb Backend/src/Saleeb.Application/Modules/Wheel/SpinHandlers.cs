using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Common.Events;
using static Saleeb.Application.Modules.Wheel.WheelSupport;

namespace Saleeb.Application.Modules.Wheel;

public sealed class GetWheelStatusHandler(WheelSupport support, IWallet wallet)
    : IQueryHandler<GetWheelStatusQuery, JsonObject>
{
    public async Task<JsonObject> Handle(GetWheelStatusQuery request, CancellationToken ct)
    {
        var c = await support.Context(request.WheelId, ct);
        var me = support.Access.UserId;
        var s = await support.Access.ScopeAsync(ct);
        var now = support.Clock.UtcNow;
        var cfg = (await support.LoadCfg(c.FamilyId, ct)).For(c);
        var balance = await wallet.PointsBalanceAsync(me, c.FamilyId, ct);
        var mine = await support.Db.WheelSpins.Where(x => x.WheelId == c.Key && x.UserId == me).OrderByDescending(x => x.At).ToListAsync(ct);
        var report = WheelRules.Validate(c.Wheel);
        Elig e;
        WheelAllow? al = null;
        if (!s.IsStudent) e = new(false, "wheel.err.studentsOnly", null, null, null);
        else if (c.Deny != null) e = new(false, c.Deny, null, null, null);
        else if (!cfg.Enabled || !cfg.RegEnabled) e = new(false, "lw.err.familyOff", null, null, null);
        else
        {
            var b = Eligible(c.Wheel, c.Published, c.Archived, me, await support.GradeOfUser(me, ct), c.FamilyId, balance, now, await support.FeatureOn(ct));
            al = await support.AllowanceOf(c, cfg, me, now, ct);
            e = !b.Ok ? b : al.CanSpin ? new(true, null, null, null, al.Total) : new(false, "wheel.err.limitDay", null, al.NextFreeAt, null);
        }
        if (s.IsStudent && al == null) al = await support.AllowanceOf(c, cfg, me, now, ct);
        var block = !s.IsStudent || al == null ? null : c.HardDeny ?? PurchaseBlock(cfg, balance, al.BoughtInWindow);
        return new JsonObject
        {
            ["wheel"] = c.Wheel,
            ["mode"] = c.Mode,
            ["campaignId"] = c.CampaignId?.ToString(),
            ["campaignEnd"] = c.Hot?.WindowEnd == null ? null : Iso(c.Hot.WindowEnd.Value),
            ["eligibility"] = new JsonObject { ["ok"] = e.Ok, ["reasonKey"] = e.Reason, ["args"] = e.Args, ["remaining"] = e.Remaining, ["nextAt"] = e.NextAt == null ? null : Iso(e.NextAt.Value) },
            ["history"] = new JsonArray(mine.Select(x => (JsonNode)SpinJson(x)).ToArray()),
            ["report"] = new JsonObject { ["total"] = report.total, ["percent"] = new JsonObject(report.percent.Select(kv => KeyValuePair.Create(kv.Key, (JsonNode?)kv.Value))), ["errors"] = new JsonArray(report.errors.Select(x => (JsonNode)x).ToArray()), ["warnings"] = new JsonArray(report.warnings.Select(x => (JsonNode)x).ToArray()) },
            ["config"] = cfg.Raw,
            ["allowance"] = al == null ? null : new JsonObject { ["freeTotal"] = al.FreeTotal, ["freeLeft"] = al.FreeLeft, ["extraLeft"] = al.ExtraLeft, ["nextFreeAt"] = al.NextFreeAt == null ? null : Iso(al.NextFreeAt.Value), ["extraBoughtInWindow"] = al.BoughtInWindow },
            ["extraCost"] = cfg.PtsCost,
            ["balance"] = balance,
            ["buyBlock"] = block,
        };
    }
}

public sealed class SpinWheelHandler(WheelSupport support, IWallet wallet, INotifier notify)
    : ICommandHandler<SpinWheelCommand, JsonObject>
{
    public async Task<JsonObject> Handle(SpinWheelCommand command, CancellationToken ct)
    {
        var wheelId = command.WheelId;
        var key = command.Key;
        var me = support.Access.UserId;
        var sc = await support.Access.ScopeAsync(ct);
        if (!sc.IsStudent) throw ApiException.Validation("wheel", "wheel.err.studentsOnly");
        if (string.IsNullOrWhiteSpace(key) || key.Length > 100) throw ApiException.Validation("key", "lw.err.badKey");
        var gate = LockOf(me);
        await gate.WaitAsync(ct);
        try
        {
            for (var attempt = 0; ; attempt++)
            {
                try { return await SpinOnce(wheelId, key, ct); }
                catch (DbUpdateConcurrencyException) when (attempt < 4)
                {
                    foreach (var e in support.Db.ChangeTracker.Entries().ToList()) e.State = EntityState.Detached;
                }
            }
        }
        finally { gate.Release(); }
    }

    private async Task<JsonObject> SpinOnce(string wheelId, string key, CancellationToken ct)
    {
        var strategy = support.Db.Database.CreateExecutionStrategy();
        JsonObject? result = null;
        Guid? notifyUser = null;
        string? notifyAr = null, notifyEn = null;
        await strategy.ExecuteAsync(async () =>
        {
            support.Db.ChangeTracker.Clear();
            notifyUser = null; notifyAr = null; notifyEn = null;
            var me = support.Access.UserId;
            var c = await support.Context(wheelId, ct);
            var now = support.Clock.UtcNow;
            // idempotency: a repeated key returns the FIRST outcome
            var prior = await support.Db.WheelSpins.FirstOrDefaultAsync(x => x.UserId == me && x.IdemKey == key, ct);
            if (prior != null && prior.WheelId == c.Key)
            {
                var seg0 = Segments(c.Wheel);
                var i0 = seg0.FindIndex(p => S(p["id"]) == prior.PrizeId);
                if (i0 >= 0) { result = Outcome(prior, seg0[i0], i0, null, false); return; }
            }
            if (c.Deny != null) throw ApiException.Validation("wheel", c.Deny);
            var cfg = (await support.LoadCfg(c.FamilyId, ct)).For(c);
            if (!cfg.Enabled || !cfg.RegEnabled) throw ApiException.Validation("wheel", "lw.err.familyOff");
            var balance = await wallet.PointsBalanceAsync(me, c.FamilyId, ct);
            var grade = await support.GradeOfUser(me, ct);
            var el = Eligible(c.Wheel, c.Published, c.Archived, me, grade, c.FamilyId, balance, now, await support.FeatureOn(ct));
            if (!el.Ok) throw ApiException.Validation("wheel", el.Reason!);
            var al = await support.AllowanceOf(c, cfg, me, now, ct);
            if (!al.CanSpin) throw ApiException.Validation("wheel", "wheel.err.limitDay");
            if (WheelRules.Validate(c.Wheel).errors.Count > 0) throw ApiException.Validation("wheel", "wheel.err.misconfigured");
            var draw = Draw(c.Wheel, CairoWall(now)) ?? throw ApiException.Validation("wheel", "wheel.err.noPrizes");
            var prize = draw.prize;
            var prizeId = S(prize["id"]);

            await using var tx = await support.Db.Database.BeginTransactionAsync(ct);
            // stock: decrement inside the same transaction; a concurrent change makes SaveChanges fail on the version and the draw is retried
            var q = I(prize["quantity"]);
            if (q != null && !TryAgain(prize))
            {
                // regular wheel: its own stock. Hot campaign: its own prizes, or the shared stock of the base wheel
                if (c.Doc != null) { c.Doc.Json = DecrementStock(c.Doc.Json, prizeId); c.Doc.Version++; }
                else if (c.Hot!.OwnPrizes)
                {
                    var o = Obj(c.Hot.Item.Json);
                    var pr = o["prizes"] as JsonObject;
                    if (pr?["prizes"] is JsonArray arr) foreach (var p in arr.OfType<JsonObject>()) if (S(p["id"]) == prizeId) p["quantity"] = Math.Max(0, (I(p["quantity"]) ?? 0) - 1);
                    c.Hot.Item.Json = o.ToJsonString();
                    c.Hot.Item.Version++;
                }
                else if (c.Hot!.BaseWheelId != null)
                {
                    var bd = await support.Db.LuckyWheels.FirstOrDefaultAsync(w => w.Id == c.Hot.BaseWheelId, ct);
                    if (bd != null) { bd.Json = DecrementStock(bd.Json, prizeId); bd.Version++; }
                }
            }
            var useFree = al.FreeLeft > 0;
            var spin = new WheelSpinRec { WheelId = c.Key, UserId = me, FamilyId = c.FamilyId, GradeId = grade, PrizeId = prizeId, PrizeNameAr = S(prize["nameAr"]), PrizeNameEn = S(prize["nameEn"]), Category = S(prize["category"], "custom"), Value = I(prize["value"]) ?? 0, At = now, Collected = AutoCredit(prize), IdemKey = key, SpinType = useFree ? "free" : "points", CampaignId = c.CampaignId, CreatedBy = me };
            if (!useFree)
            {
                var extra = await support.Db.WheelExtraSpins.Where(x => x.UserId == me && x.WheelId == c.Key && x.Status == "granted").OrderBy(x => x.At).FirstOrDefaultAsync(ct) ?? throw ApiException.Validation("wheel", "wheel.err.limitDay");
                extra.Status = "used";
                extra.UsedBySpinId = spin.Id;
            }
            support.Db.WheelSpins.Add(spin);
            if (AutoCredit(prize) && spin.Value > 0)
                await wallet.AwardPointsAsync(c.FamilyId, me, spin.Value, S(c.Wheel["nameAr"]), "wheel", spin.Id, null, null, ct, S(c.Wheel["nameEn"]).Length > 0 ? S(c.Wheel["nameEn"]) : S(c.Wheel["nameAr"]));
            PrizeRedemptionRec? red = null;
            if (!AutoCredit(prize) && !TryAgain(prize))
            {
                var exp = Day(prize["expiresAt"]);
                red = new PrizeRedemptionRec { SpinId = spin.Id, UserId = me, FamilyId = c.FamilyId, WheelId = c.Key, CampaignId = c.CampaignId, PrizeId = prizeId, PrizeNameAr = spin.PrizeNameAr, PrizeNameEn = spin.PrizeNameEn, ExpiresAt = exp == null ? null : DateTime.SpecifyKind(exp.Value.AddDays(1), DateTimeKind.Utc), CreatedBy = me };
                support.Db.PrizeRedemptions.Add(red);
            }
            await support.Db.SaveChangesAsync(ct);
            await tx.CommitAsync(ct);
            if (red != null) { notifyUser = me; notifyAr = $"ربحت {spin.PrizeNameAr}"; notifyEn = $"You won {spin.PrizeNameEn}"; }
            var after = Allowance(cfg, await support.Db.WheelSpins.Where(x => x.WheelId == c.Key && x.UserId == me && x.SpinType == "free").Select(x => x.At).ToListAsync(ct), Array.Empty<DateTime>(), Math.Max(0, al.ExtraLeft - (useFree ? 0 : 1)), now);
            result = Outcome(spin, prize, draw.index, after.Total, draw.fallback);
        });
        if (notifyUser != null) await notify.SendAsync(notifyUser.Value, notifyAr!, notifyAr!, "announcement", ct, "/shared/spin", notifyEn!, notifyEn!);
        return result!;
    }
}

public sealed class BuyWheelExtraSpinHandler(WheelSupport support, IWallet wallet)
    : ICommandHandler<BuyWheelExtraSpinCommand, JsonObject>
{
    public async Task<JsonObject> Handle(BuyWheelExtraSpinCommand command, CancellationToken ct)
    {
        var wheelId = command.WheelId;
        var key = command.Key;
        var me = support.Access.UserId;
        if (!(await support.Access.ScopeAsync(ct)).IsStudent) throw ApiException.Validation("wheel", "wheel.err.studentsOnly");
        if (string.IsNullOrWhiteSpace(key) || key.Length > 100) throw ApiException.Validation("key", "lw.err.badKey");
        var gate = LockOf(me);
        await gate.WaitAsync(ct);
        try
        {
            WheelExtraSpinRec? grant = null;
            var strategy = support.Db.Database.CreateExecutionStrategy();
            await strategy.ExecuteAsync(async () =>
            {
                support.Db.ChangeTracker.Clear();
                grant = null;
                var prior = await support.Db.WheelExtraSpins.FirstOrDefaultAsync(x => x.UserId == me && x.IdemKey == key, ct);
                if (prior != null) { grant = prior; return; }
                var c = await support.Context(wheelId, ct);
                var cfg = (await support.LoadCfg(c.FamilyId, ct)).For(c);
                var now = support.Clock.UtcNow;
                if (!cfg.Enabled || !cfg.RegEnabled) throw ApiException.Validation("wheel", "lw.err.familyOff");
                if (c.HardDeny != null) throw ApiException.Validation("wheel", c.HardDeny); // an ended / not started campaign sells nothing
                var al = await support.AllowanceOf(c, cfg, me, now, ct);
                var balance = await wallet.PointsBalanceAsync(me, c.FamilyId, ct);
                var block = PurchaseBlock(cfg, balance, al.BoughtInWindow);
                if (block != null) throw ApiException.Validation("wheel", block);
                await using var tx = await support.Db.Database.BeginTransactionAsync(ct);
                grant = new WheelExtraSpinRec { UserId = me, FamilyId = c.FamilyId, WheelId = c.Key, CampaignId = c.CampaignId, IdemKey = key, Points = cfg.PtsCost, At = now, CreatedBy = me };
                support.Db.WheelExtraSpins.Add(grant);
                await wallet.AwardPointsAsync(c.FamilyId, me, -cfg.PtsCost, S(c.Wheel["nameAr"]), "wheel_extra", grant.Id, null, null, ct, S(c.Wheel["nameEn"]).Length > 0 ? S(c.Wheel["nameEn"]) : S(c.Wheel["nameAr"]));
                await support.Db.SaveChangesAsync(ct);
                await tx.CommitAsync(ct);
            });
            return ExtraJson(grant!);
        }
        finally { gate.Release(); }
    }
}

public sealed class CollectWheelSpinHandler(WheelSupport support)
    : ICommandHandler<CollectWheelSpinCommand, ApiResult>
{
    public async Task<ApiResult> Handle(CollectWheelSpinCommand command, CancellationToken ct)
    {
        var s = await support.Db.WheelSpins.FirstOrDefaultAsync(x => x.Id == command.SpinId && x.UserId == support.Access.UserId, ct) ?? throw ApiException.NotFound("Spin");
        s.Collected = true;
        await support.Db.SaveChangesAsync(ct);
        return ApiResult.NoContent();
    }
}
