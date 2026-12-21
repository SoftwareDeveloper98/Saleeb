using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace Saleeb.IntegrationTests;

/// <summary>Hot Campaigns: the server decides the phase, audience and limits; spins go through the wheel endpoints as <c>hot:{id}</c>.</summary>
[Collection("api")]
public class HotTests
{
    private readonly TestApp _t; public HotTests(TestApp t) => _t = t;

    private object Camp(Guid fam, string name, string lifecycle = "published", int priority = 1, DateTime? start = null, int minutes = 120, object? eligibility = null, string[]? grades = null) => new
    {
        familyId = fam, nameAr = name, nameEn = name, lifecycle, enabled = true, priority,
        schedule = new { zone = "UTC", useDuration = true, duration = new { value = minutes, unit = "minutes" }, startAt = (start ?? DateTime.UtcNow.AddMinutes(-5)).ToString("o"), recurrence = new { kind = "none", times = Array.Empty<string>(), weekdays = Array.Empty<int>(), dates = Array.Empty<string>(), skipDates = Array.Empty<string>(), paused = false } },
        audience = new { gradeIds = grades ?? Array.Empty<string>(), familyIds = Array.Empty<string>(), userIds = Array.Empty<string>(), excludeUserIds = Array.Empty<string>() },
        eligibility = eligibility ?? new { minPoints = 0, spinsPerRun = 5, extraSpins = 0, maxWinsPerUser = (int?)null, cooldownMinutes = 0 },
        prizes = new { source = "campaign", prizes = new object[] { new { id = "P1", nameAr = "١٠", nameEn = "10", icon = "stars", category = "points", value = 10, weight = 50 }, new { id = "P2", nameAr = "جرب", nameEn = "again", icon = "replay", category = "none", value = 0, weight = 50 } }, instructionsAr = "", instructionsEn = "" },
        appearance = new { size = 88, position = "bottomEnd", offsetX = 12, offsetY = 18, badgeText = "HOT", animation = "all", speed = 1.0, elevation = 10, showCountdown = true, seasonMode = "auto", endBehavior = "hide", showTeaser = true },
        notifications = Array.Empty<object>(),
    };
    private static string U(Guid id) => $"/api/v1/hot-campaigns/{id}";

    [Fact] public async Task Permissions_audience_and_family_isolation()
    {
        var secA = await _t.ClientAsync(_t.SecA); var secB = await _t.ClientAsync(_t.SecB); var stuA = await _t.ClientAsync(_t.StuA1); var stuB = await _t.ClientAsync(_t.StuB1);
        var id = Guid.CreateVersion7();
        Assert.Equal(HttpStatusCode.Forbidden, (await stuA.PutAsJsonAsync(U(id), Camp(_t.FamA, "x"))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.PutAsJsonAsync(U(id), Camp(_t.FamA, "x"))).StatusCode); // a secretary of another family
        var save = await secA.PutAsJsonAsync(U(id), Camp(_t.FamA, "Hot A"));
        Assert.Equal(HttpStatusCode.OK, save.StatusCode);
        // the family is fixed once created
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PutAsJsonAsync(U(id), Camp(_t.FamB, "Hot A"))).StatusCode);
        // the family's students see it, the other family never does
        var fa = await (await stuA.GetAsync("/api/v1/hot-campaigns/floating")).J();
        Assert.Equal(id.ToString(), fa.GetProperty("active").GetProperty("campaign").GetProperty("id").GetString());
        Assert.Equal("active", fa.GetProperty("active").GetProperty("phase").GetString());
        Assert.Equal(JsonValueKind.Null, (await (await stuB.GetAsync("/api/v1/hot-campaigns/floating")).J()).GetProperty("active").ValueKind);
        Assert.Equal(HttpStatusCode.NotFound, (await stuB.GetAsync($"{U(id)}/view")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.GetAsync($"/api/v1/hot-campaigns?familyId={_t.FamA}")).StatusCode);
        // a draft is invisible to students
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"{U(id)}/lifecycle", new { lifecycle = "paused" })).StatusCode);
        Assert.Equal(JsonValueKind.Null, (await (await stuA.GetAsync("/api/v1/hot-campaigns/floating")).J()).GetProperty("active").ValueKind);
        // tracking counts students only, analytics need the permission
        Assert.Equal(HttpStatusCode.NoContent, (await stuA.PostAsJsonAsync($"{U(id)}/track", new { @event = "click" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await stuA.PostAsJsonAsync($"{U(id)}/track", new { @event = "bogus" })).StatusCode);
        Assert.Equal(1, (await (await secA.GetAsync($"{U(id)}/analytics")).J()).GetProperty("clicks").GetInt32());
        Assert.Equal(HttpStatusCode.Forbidden, (await stuA.GetAsync($"{U(id)}/analytics")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.DeleteAsync(U(id))).StatusCode);
    }

    [Fact] public async Task A_hot_spin_goes_through_the_wheel_endpoint_with_limits_and_conflicts()
    {
        var secA = await _t.ClientAsync(_t.SecA); var s1 = await _t.ClientAsync(_t.StuA1); var s2 = await _t.ClientAsync(_t.StuA2);
        var id = Guid.CreateVersion7();
        var first = await secA.PutAsJsonAsync(U(id), Camp(_t.FamA, "Spin", priority: 7, eligibility: new { minPoints = 0, spinsPerRun = 1, extraSpins = 0, maxWinsPerUser = (int?)null, cooldownMinutes = 0 }));
        Assert.True(first.StatusCode == HttpStatusCode.OK, await first.Content.ReadAsStringAsync());
        // a second published campaign with the same priority that overlaps is refused
        var other = Guid.CreateVersion7();
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PutAsJsonAsync(U(other), Camp(_t.FamA, "Clash", priority: 7))).StatusCode);
        var wid = $"hot:{id}";
        var st = await (await s1.GetAsync($"/api/v1/wheel/wheels/{wid}/status")).J();
        Assert.Equal("hot", st.GetProperty("mode").GetString()); Assert.True(st.GetProperty("eligibility").GetProperty("ok").GetBoolean());
        var spin = await s1.PostAsJsonAsync($"/api/v1/wheel/wheels/{wid}/spin", new { key = "hk1" });
        Assert.True(spin.StatusCode == HttpStatusCode.OK, await spin.Content.ReadAsStringAsync());
        var o = await spin.J(); Assert.Equal(id.ToString(), o.GetProperty("spin").GetProperty("campaignId").GetString());
        // one spin per run: the next (new key) is refused with the campaign's own reason
        var again = await s1.PostAsJsonAsync($"/api/v1/wheel/wheels/{wid}/spin", new { key = "hk2" });
        Assert.Equal(HttpStatusCode.BadRequest, again.StatusCode);
        // staff cannot spin
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PostAsJsonAsync($"/api/v1/wheel/wheels/{wid}/spin", new { key = "hk3" })).StatusCode);
        // history carries the campaign name
        var hist = await (await s1.GetAsync("/api/v1/wheel/me/history")).J();
        Assert.Contains(hist.EnumerateArray(), h => h.GetProperty("campaignNameEn").GetString() == "Spin");
        // a campaign with spins cannot be deleted; it can be archived
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.DeleteAsync(U(id))).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"{U(id)}/lifecycle", new { lifecycle = "archived" })).StatusCode);
        // an ended / archived campaign is not spinnable
        Assert.Equal(HttpStatusCode.NotFound, (await s2.PostAsJsonAsync($"/api/v1/wheel/wheels/{wid}/spin", new { key = "hk4" })).StatusCode);
    }

    [Fact] public async Task Not_started_and_ended_campaigns_deny_with_their_reason()
    {
        var secA = await _t.ClientAsync(_t.SecA); var s2 = await _t.ClientAsync(_t.StuA2);
        var future = Guid.CreateVersion7(); var past = Guid.CreateVersion7();
        Assert.Equal(HttpStatusCode.OK, (await secA.PutAsJsonAsync(U(future), Camp(_t.FamA, "Later", priority: 3, start: DateTime.UtcNow.AddHours(5)))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await secA.PutAsJsonAsync(U(past), Camp(_t.FamA, "Done", priority: 2, start: DateTime.UtcNow.AddHours(-5), minutes: 30))).StatusCode);
        var f = (await (await s2.GetAsync("/api/v1/hot-campaigns/floating")).J());
        Assert.Equal(JsonValueKind.Null, f.GetProperty("active").ValueKind);
        Assert.Equal(future.ToString(), f.GetProperty("teaser").GetProperty("campaign").GetProperty("id").GetString());
        var r = await s2.PostAsJsonAsync($"/api/v1/wheel/wheels/hot:{future}/spin", new { key = "n1" });
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode); Assert.Contains("hot.err.notStarted", await r.Content.ReadAsStringAsync());
        r = await s2.PostAsJsonAsync($"/api/v1/wheel/wheels/hot:{past}/spin", new { key = "n2" });
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode); Assert.Contains("hot.err.expired", await r.Content.ReadAsStringAsync());
        await secA.PutAsJsonAsync($"{U(future)}/lifecycle", new { lifecycle = "archived" }); await secA.DeleteAsync(U(past)); await secA.DeleteAsync(U(future));
    }
}
