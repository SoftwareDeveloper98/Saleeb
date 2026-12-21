using System.Net;
using System.Net.Http.Json;

namespace Saleeb.IntegrationTests;

/// <summary>Daily verses: family isolation, workflow, overlap and what a family shows now.</summary>
[Collection("api")]
public class DailyVerseTests
{
    private readonly TestApp _t; public DailyVerseTests(TestApp t) => _t = t;

    private static object Verse(Guid fam, DateTime? start = null, string text = "الرب راعي") => new { familyId = fam, textAr = text, textEn = "The Lord", bookAr = "مزمور", bookEn = "Psalm", chapter = 23, verse = "1", startsAt = start?.ToString("O"), endsAt = (string?)null };

    [Fact] public async Task Create_edit_publish_and_family_isolation()
    {
        var secA = await _t.ClientAsync(_t.SecA); var secB = await _t.ClientAsync(_t.SecB); var stu = await _t.ClientAsync(_t.StuA1);
        var start = DateTime.UtcNow.AddDays(30);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync("/api/v1/content/verses", Verse(_t.FamA))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.PostAsJsonAsync("/api/v1/content/verses", Verse(_t.FamA))).StatusCode);
        var created = await secA.PostAsJsonAsync("/api/v1/content/verses", Verse(_t.FamA, start));
        Assert.True(created.StatusCode == HttpStatusCode.Created, await created.Content.ReadAsStringAsync());
        var v = await created.J(); var id = v.GetProperty("id").GetGuid();
        Assert.Equal("draft", v.GetProperty("status").GetString());
        // validation
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PostAsJsonAsync("/api/v1/content/verses", new { familyId = _t.FamA, textAr = "", textEn = "", bookAr = "x", chapter = 1, verse = "1" })).StatusCode);
        // another family can neither read nor change it
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.GetAsync($"/api/v1/content/verses/families/{_t.FamA}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.PostAsync($"/api/v1/content/verses/{id}/publish", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secB.DeleteAsync($"/api/v1/content/verses/{id}")).StatusCode);
        // publish in the future = scheduled; an overlapping second verse cannot go live
        var pub = await (await secA.PostAsync($"/api/v1/content/verses/{id}/publish", null)).J();
        Assert.Equal("scheduled", pub.GetProperty("status").GetString());
        var second = await (await secA.PostAsJsonAsync("/api/v1/content/verses", Verse(_t.FamA, start.AddHours(2), "ثانية"))).J();
        var r = await secA.PostAsync($"/api/v1/content/verses/{second.GetProperty("id").GetGuid()}/publish", null);
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
        // unpublish, archive, restore follow the state machine
        Assert.Equal("approved", (await (await secA.PostAsync($"/api/v1/content/verses/{id}/unpublish", null)).J()).GetProperty("status").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await secA.PostAsync($"/api/v1/content/verses/{id}/restore", null)).StatusCode);
        Assert.Equal("archived", (await (await secA.PostAsync($"/api/v1/content/verses/{id}/archive", null)).J()).GetProperty("status").GetString());
        Assert.Equal("draft", (await (await secA.PostAsync($"/api/v1/content/verses/{id}/restore", null)).J()).GetProperty("status").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await secA.DeleteAsync($"/api/v1/content/verses/{id}")).StatusCode);
    }

    [Fact] public async Task A_live_verse_is_what_the_family_students_see_and_other_families_do_not()
    {
        var secA = await _t.ClientAsync(_t.SecA); var stuA = await _t.ClientAsync(_t.StuA1); var stuB = await _t.ClientAsync(_t.StuB1);
        var v = await (await secA.PostAsJsonAsync("/api/v1/content/verses", Verse(_t.FamA, DateTime.UtcNow.AddMinutes(-5), "اليوم"))).J();
        var id = v.GetProperty("id").GetGuid();
        Assert.Equal("published", (await (await secA.PostAsync($"/api/v1/content/verses/{id}/publish", null)).J()).GetProperty("status").GetString());
        var cur = await (await stuA.GetAsync("/api/v1/content/verses/current")).J();
        Assert.Equal("active", cur.GetProperty("source").GetString());
        Assert.Equal(id, cur.GetProperty("verse").GetProperty("id").GetGuid());
        var other = await (await stuB.GetAsync("/api/v1/content/verses/current")).J();
        Assert.NotEqual(id, other.TryGetProperty("verse", out var ov) && ov.ValueKind == System.Text.Json.JsonValueKind.Object ? ov.GetProperty("id").GetGuid() : Guid.Empty);
        // a student cannot preview another family
        var spoof = await (await stuB.GetAsync($"/api/v1/content/verses/current?familyId={_t.FamA}")).J();
        Assert.NotEqual(id, spoof.TryGetProperty("verse", out var sv) && sv.ValueKind == System.Text.Json.JsonValueKind.Object ? sv.GetProperty("id").GetGuid() : Guid.Empty);
        Assert.Equal(HttpStatusCode.NoContent, (await secA.PutAsJsonAsync($"/api/v1/content/verses/families/{_t.FamA}/fallback", new { value = "empty" })).StatusCode);
        Assert.Equal("empty", (await (await secA.GetAsync($"/api/v1/content/verses/families/{_t.FamA}/fallback")).J()).GetProperty("value").GetString());
        await secA.PutAsJsonAsync($"/api/v1/content/verses/families/{_t.FamA}/fallback", new { value = "keepLast" });
        await secA.PostAsync($"/api/v1/content/verses/{id}/archive", null);
    }
}
