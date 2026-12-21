using System.Net;
using System.Net.Http.Json;

namespace Saleeb.IntegrationTests;

/// <summary>In-app tours: family isolation, permissions, publish, and who sees what once.</summary>
[Collection("api")]
public class TourTests
{
    private readonly TestApp _t; public TourTests(TestApp t) => _t = t;

    private static object Config(string id, object? extra = null) => new
    {
        seasonalEnabled = true,
        campaigns = new object[] { new { id, nameAr = "جولة", nameEn = "Tour", enabled = true, priority = 5, trigger = "afterLogin", frequency = "once", roles = Array.Empty<string>(), groupIds = Array.Empty<string>(), userIds = Array.Empty<string>(), canSkip = true, canReplay = true, revision = 1,
            slides = new object[] { new { id = "s1", titleAr = "أهلاً", titleEn = "Hi", animation = "fade" } } } },
    };

    [Fact] public async Task Draft_publish_and_a_user_sees_it_once_only_in_their_own_family()
    {
        var secA = await _t.ClientAsync(_t.SecA); var secB = await _t.ClientAsync(_t.SecB); var stuA = await _t.ClientAsync(_t.StuA1); var stuB = await _t.ClientAsync(_t.StuB1);
        var u = $"/api/v1/content/tours/families/{_t.FamA}";
        Assert.Equal(HttpStatusCode.Forbidden, (await stuA.PutAsJsonAsync($"{u}/draft", Config("t1"))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.PutAsJsonAsync($"{u}/draft", Config("t1"))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.GetAsync($"{u}/draft")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"{u}/draft", Config("t1"))).StatusCode);
        // not published yet: nobody sees it
        Assert.True((await (await stuA.GetAsync("/api/v1/content/tours/pending")).J()).GetProperty("plan").ValueKind == System.Text.Json.JsonValueKind.Null);
        // invalid config is refused at publish
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PostAsJsonAsync($"{u}/publish", new { })).StatusCode);
        var plan = (await (await stuA.GetAsync("/api/v1/content/tours/pending")).J()).GetProperty("plan");
        Assert.Equal("t1", plan.GetProperty("campaign").GetProperty("id").GetString());
        // another family never sees it
        Assert.True((await (await stuB.GetAsync("/api/v1/content/tours/pending")).J()).GetProperty("plan").ValueKind == System.Text.Json.JsonValueKind.Null);
        // shown once -> not offered again, but replayable
        Assert.Equal(HttpStatusCode.NoContent, (await stuA.PostAsync("/api/v1/content/tours/campaigns/t1/shown", null)).StatusCode);
        Assert.True((await (await stuA.GetAsync("/api/v1/content/tours/pending")).J()).GetProperty("plan").ValueKind == System.Text.Json.JsonValueKind.Null);
        Assert.Equal(1, (await (await stuA.GetAsync("/api/v1/content/tours/replayable")).J()).GetArrayLength());
        Assert.Equal(HttpStatusCode.NoContent, (await stuA.PostAsync("/api/v1/content/tours/campaigns/t1/completed", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stuA.PostAsync("/api/v1/content/tours/campaigns/nope/shown", null)).StatusCode);
        var stats = await (await secA.GetAsync($"{u}/stats")).J();
        Assert.Equal(1, stats.GetProperty("t1").GetProperty("completed").GetInt32());
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.GetAsync($"{u}/stats")).StatusCode);
        // reshow bumps the revision so the same user sees it again
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PostAsJsonAsync($"{u}/publish", new { })).StatusCode); // already published: needs an edit first
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"{u}/draft", Config("t1"))).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PostAsJsonAsync($"{u}/publish", new { reshow = new[] { "t1" } })).StatusCode);
        Assert.Equal("t1", (await (await stuA.GetAsync("/api/v1/content/tours/pending")).J()).GetProperty("plan").GetProperty("campaign").GetProperty("id").GetString());
        // unpublish shows nothing
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PostAsync($"{u}/unpublish", null)).StatusCode);
        Assert.True((await (await stuA.GetAsync("/api/v1/content/tours/pending")).J()).GetProperty("plan").ValueKind == System.Text.Json.JsonValueKind.Null);
    }

    [Fact] public async Task Bad_configs_are_refused_and_only_the_admin_copies_between_families()
    {
        var secA = await _t.ClientAsync(_t.SecA); var admin = await _t.ClientAsync(_t.Admin);
        var u = $"/api/v1/content/tours/families/{_t.FamA}";
        await secA.PutAsJsonAsync($"{u}/draft", new { seasonalEnabled = true, campaigns = new object[] { new { id = "x", enabled = true, slides = Array.Empty<object>() } } });
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PostAsJsonAsync($"{u}/publish", new { })).StatusCode); // enabled campaign without slides
        // a group of another family cannot be targeted
        var bad = new { seasonalEnabled = true, campaigns = new object[] { new { id = "g", enabled = false, groupIds = new[] { _t.GroupB1.ToString() }, slides = Array.Empty<object>() } } };
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PutAsJsonAsync($"{u}/draft", bad)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secA.PostAsync($"/api/v1/content/tours/families/{_t.FamB}/copy-from/{_t.FamA}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PostAsync($"/api/v1/content/tours/families/{_t.FamB}/copy-from/{_t.FamA}", null)).StatusCode);
        await secA.PostAsync($"{u}/unpublish", null);
        await secA.DeleteAsync($"{u}/draft");
    }
}
