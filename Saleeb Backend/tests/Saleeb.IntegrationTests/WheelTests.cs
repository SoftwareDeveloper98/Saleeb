using System.Net;
using System.Net.Http.Json;

namespace Saleeb.IntegrationTests;

/// <summary>The wheel: permissions, family isolation, stock, limits, idempotency, redemptions - all decided by the server.</summary>
[Collection("api")]
public class WheelTests
{
    private readonly TestApp _t; public WheelTests(TestApp t) => _t = t;

    private object Wheel(Guid fam, bool published = true) => new
    {
        familyId = fam, nameAr = "عجلة", nameEn = "Wheel", enabled = true, published,
        rules = new { minPoints = 0 },
        prizes = new object[]
        {
            new { id = "GIFT", nameAr = "هدية", nameEn = "Gift", category = "gift", value = 0, quantity = 1, enabled = true, weight = 1.0 },
            new { id = "AGAIN", nameAr = "جرّب", nameEn = "Again", category = "none", value = 0, enabled = true, weight = 0.0 },
        },
    };

    [Fact] public async Task Permissions_and_family_isolation_for_wheel_management()
    {
        var stu = await _t.ClientAsync(_t.StuA1); var secA = await _t.ClientAsync(_t.SecA); var secB = await _t.ClientAsync(_t.SecB);
        var id = Guid.NewGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"/api/v1/wheel/wheels/{id}", Wheel(_t.FamA))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.PutAsJsonAsync($"/api/v1/wheel/wheels/{id}", Wheel(_t.FamA))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await secA.PutAsJsonAsync($"/api/v1/wheel/wheels/{id}", Wheel(_t.FamA))).StatusCode);
        // another family's staff and students cannot see it
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.GetAsync($"/api/v1/wheel/wheels/{id}/status")).StatusCode);
        var other = await _t.ClientAsync(_t.StuB1);
        Assert.Equal(HttpStatusCode.NotFound, (await other.GetAsync($"/api/v1/wheel/wheels/{id}/status")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync("/api/v1/wheel/wheels")).StatusCode);
        // an invalid published wheel is refused
        var bad = new { familyId = _t.FamA, nameAr = "x", nameEn = "x", published = true, prizes = new object[] { new { id = "Z", nameAr = "z", nameEn = "z", category = "gift", weight = 0.0 } } };
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PutAsJsonAsync($"/api/v1/wheel/wheels/{Guid.NewGuid()}", bad)).StatusCode);
    }

    [Fact] public async Task Spin_decrements_stock_enforces_the_daily_limit_and_is_idempotent()
    {
        var secA = await _t.ClientAsync(_t.SecA); var s1 = await _t.ClientAsync(_t.StuA1); var s2 = await _t.ClientAsync(_t.StuA1b);
        var id = Guid.NewGuid();
        Assert.Equal(HttpStatusCode.OK, (await secA.PutAsJsonAsync($"/api/v1/wheel/wheels/{id}", Wheel(_t.FamA))).StatusCode);
        Assert.Contains((await (await s1.GetAsync("/api/v1/wheel/live")).J()).EnumerateArray(), w => w.GetProperty("id").GetGuid() == id);
        var st = await (await s1.GetAsync($"/api/v1/wheel/wheels/{id}/status")).J();
        Assert.True(st.GetProperty("eligibility").GetProperty("ok").GetBoolean());

        var spin = await s1.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "k1" });
        Assert.Equal(HttpStatusCode.OK, spin.StatusCode);
        var o = await spin.J();
        Assert.Equal("GIFT", o.GetProperty("prize").GetProperty("id").GetString());
        var spinId = o.GetProperty("spin").GetProperty("id").GetGuid();
        // same key again returns the FIRST outcome (no second spin, no second prize)
        Assert.Equal(spinId, (await (await s1.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "k1" })).J()).GetProperty("spin").GetProperty("id").GetGuid());
        // a different key is a new spin and the daily limit stops it
        Assert.Equal(HttpStatusCode.BadRequest, (await s1.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "k2" })).StatusCode);
        Assert.Equal(1, (await (await s1.GetAsync($"/api/v1/wheel/wheels/{id}/status")).J()).GetProperty("history").GetArrayLength());

        // stock is gone: the next student gets the fallback "try again"
        var o2 = await (await s2.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "k3" })).J();
        Assert.Equal("AGAIN", o2.GetProperty("prize").GetProperty("id").GetString());
        Assert.True(o2.GetProperty("fallback").GetBoolean());
        // staff cannot spin
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "k4" })).StatusCode);
        // a wheel with spins cannot be deleted, only archived
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.DeleteAsync($"/api/v1/wheel/wheels/{id}")).StatusCode);

        // the manual prize created a redemption; the staff approve and hand it over, the flow cannot go backwards
        var reds = await (await secA.GetAsync($"/api/v1/wheel/families/{_t.FamA}/redemptions")).J();
        var red = reds.EnumerateArray().First(r => r.GetProperty("spinId").GetGuid() == spinId);
        Assert.Equal("pending", red.GetProperty("status").GetString());
        var rid = red.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await s1.PutAsJsonAsync($"/api/v1/wheel/redemptions/{rid}/status", new { status = "approved" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PutAsJsonAsync($"/api/v1/wheel/redemptions/{rid}/status", new { status = "redeemed" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"/api/v1/wheel/redemptions/{rid}/status", new { status = "approved" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"/api/v1/wheel/redemptions/{rid}/status", new { status = "redeemed", note = "ok" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PutAsJsonAsync($"/api/v1/wheel/redemptions/{rid}/status", new { status = "rejected" })).StatusCode);

        var stats = await (await secA.GetAsync($"/api/v1/wheel/families/{_t.FamA}/stats")).J();
        Assert.True(stats.GetProperty("totalSpins").GetInt32() >= 2);
        var mine = await (await s1.GetAsync("/api/v1/wheel/me/history")).J();
        Assert.Equal("redeemed", mine.EnumerateArray().First(m => m.GetProperty("spin").GetProperty("id").GetGuid() == spinId).GetProperty("redemption").GetProperty("status").GetString());
        // the student's history is private
        Assert.DoesNotContain((await (await s2.GetAsync("/api/v1/wheel/me/history")).J()).EnumerateArray(), m => m.GetProperty("spin").GetProperty("id").GetGuid() == spinId);
    }

    [Fact] public async Task Extra_spins_need_points_and_family_config_needs_permission()
    {
        var secA = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA2); var secB = await _t.ClientAsync(_t.SecB);
        var id = Guid.NewGuid();
        Assert.Equal(HttpStatusCode.OK, (await secA.PutAsJsonAsync($"/api/v1/wheel/wheels/{id}", Wheel(_t.FamA))).StatusCode);
        var cfg = new { enabled = true, regular = new { enabled = true, freePerDay = 1 }, reset = "calendarDay", points = new { enabled = true, pointsPerSpin = 50000, maxExtraPerDay = 2, allowRegular = true, allowHot = true }, lowStockThreshold = 3 };
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.PutAsJsonAsync($"/api/v1/wheel/families/{_t.FamA}/config", cfg)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"/api/v1/wheel/families/{_t.FamA}/config", cfg)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"/api/v1/wheel/families/{_t.FamA}/config", cfg)).StatusCode);
        Assert.Equal(50000, (await (await secA.GetAsync($"/api/v1/wheel/families/{_t.FamA}/config")).J()).GetProperty("points").GetProperty("pointsPerSpin").GetInt32());
        var st = await (await stu.GetAsync($"/api/v1/wheel/wheels/{id}/status")).J();
        Assert.Equal("lw.err.noPoints", st.GetProperty("buyBlock").GetString());
        var buy = await stu.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/extra-spins", new { key = "b1" });
        Assert.Equal(HttpStatusCode.BadRequest, buy.StatusCode);
        // restore a cheap default so other tests are not affected
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"/api/v1/wheel/families/{_t.FamA}/config", new { enabled = true, regular = new { enabled = true, freePerDay = 1 }, reset = "calendarDay", points = new { enabled = false, pointsPerSpin = 10, maxExtraPerDay = 3 }, lowStockThreshold = 3 })).StatusCode);
    }

    [Fact] public async Task Family_config_values_really_drive_the_limits()
    {
        var secA = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA2);
        var id = Guid.NewGuid();
        var w = new { familyId = _t.FamA, nameAr = "ع", nameEn = "w", enabled = true, published = true, rules = new { minPoints = 0 }, prizes = new object[] { new { id = "T", nameAr = "t", nameEn = "t", category = "none", value = 0, enabled = true, weight = 1.0 } } };
        Assert.Equal(HttpStatusCode.OK, (await secA.PutAsJsonAsync($"/api/v1/wheel/wheels/{id}", w)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"/api/v1/wheel/families/{_t.FamA}/config", new { enabled = true, regular = new { enabled = true, freePerDay = 3 }, reset = "calendarDay", points = new { enabled = false, pointsPerSpin = 10, maxExtraPerDay = 3 }, lowStockThreshold = 3 })).StatusCode);
        for (var i = 0; i < 3; i++) Assert.Equal(HttpStatusCode.OK, (await stu.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "cfg-" + i })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await stu.PostAsJsonAsync($"/api/v1/wheel/wheels/{id}/spin", new { key = "cfg-3" })).StatusCode);
        await secA.PutAsJsonAsync($"/api/v1/wheel/families/{_t.FamA}/config", new { enabled = true, regular = new { enabled = true, freePerDay = 1 }, reset = "calendarDay", points = new { enabled = false, pointsPerSpin = 10, maxExtraPerDay = 3 }, lowStockThreshold = 3 });
    }
}
