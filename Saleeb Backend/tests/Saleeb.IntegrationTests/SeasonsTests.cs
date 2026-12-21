using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class SeasonsTests
{
    private readonly TestApp _t; public SeasonsTests(TestApp t) => _t = t;

    [Fact] public async Task Default_catalog_is_public_and_the_admin_edits_and_resets_it()
    {
        var admin = await _t.ClientAsync(_t.Admin); var sec = await _t.ClientAsync(_t.SecA); var anon = _t.Anonymous();
        var cat = await (await anon.GetAsync("/api/v1/seasons")).J();
        Assert.True(cat.GetProperty("seasons").GetArrayLength() >= 20); Assert.True(cat.GetProperty("themes").GetArrayLength() >= 10);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync("/api/v1/seasons/seasons/custom1", new { nameAr = "x", nameEn = "x", themeId = "default" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync("/api/v1/seasons/seasons/custom1", new { nameAr = "", nameEn = "" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync("/api/v1/seasons/themes/mytheme", new { nameAr = "ثيم", nameEn = "Mine", enabled = true, builtIn = false })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync("/api/v1/seasons/seasons/custom1", new { nameAr = "مناسبة", nameEn = "Mine", kind = "custom", priority = 5, enabled = true, rule = new { type = "none" }, themeId = "mytheme", builtIn = false })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync("/api/v1/seasons/themes/mytheme")).StatusCode); // in use
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.DeleteAsync("/api/v1/seasons/seasons/regular")).StatusCode); // built in
        var after = await (await anon.GetAsync("/api/v1/seasons")).J();
        Assert.Contains(after.GetProperty("seasons").EnumerateArray(), x => x.GetProperty("id").GetString() == "custom1");
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync("/api/v1/seasons/seasons/custom1")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync("/api/v1/seasons/themes/mytheme")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync("/api/v1/seasons/settings", new { schedules = Array.Empty<object>() })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PostAsync("/api/v1/seasons/reset", null)).StatusCode);
        var reset = await (await anon.GetAsync("/api/v1/seasons")).J();
        Assert.Equal(cat.GetProperty("seasons").GetArrayLength(), reset.GetProperty("seasons").GetArrayLength());
    }
}
