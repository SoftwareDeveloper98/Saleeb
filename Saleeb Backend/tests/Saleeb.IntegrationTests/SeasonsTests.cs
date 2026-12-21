using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class SeasonsTests
{
    private readonly TestApp _t; public SeasonsTests(TestApp t) => _t = t;

    [Fact] public async Task Feast_palette_colors_are_vibrant_and_keep_white_text_legible()
    {
        var cat = await (await _t.Anonymous().GetAsync("/api/v1/seasons")).J();
        var themes = cat.GetProperty("themes").EnumerateArray()
            .ToDictionary(x => x.GetProperty("id").GetString()!, x => x);
        var expectedPrimaries = new Dictionary<string, string>
        {
            ["christmas"] = "#D63856",
            ["epiphany"] = "#147CBD",
            ["palm_sunday"] = "#25843D",
            ["holy_week"] = "#682D49",
            ["easter"] = "#B52E75",
            ["pentecost"] = "#BF4124",
            ["cross"] = "#B4344F",
        };

        foreach (var (id, primary) in expectedPrimaries)
            Assert.Equal(primary, themes[id].GetProperty("palette").GetProperty("primary").GetString());

        foreach (var (id, theme) in themes)
        {
            var palette = theme.GetProperty("palette");
            Assert.True(ContrastWithWhite(palette.GetProperty("primary").GetString()!) >= 4.5, $"{id} primary");
            Assert.True(ContrastWithWhite(palette.GetProperty("primaryLight").GetString()!) >= 4.5, $"{id} primaryLight");
            Assert.True(ContrastWithWhite(palette.GetProperty("accent").GetString()!) >= 4.5, $"{id} accent");
        }
    }

    private static double ContrastWithWhite(string hex)
    {
        var value = hex.TrimStart('#');
        double Channel(int offset)
        {
            var c = Convert.ToInt32(value.Substring(offset, 2), 16) / 255.0;
            return c <= 0.04045 ? c / 12.92 : Math.Pow((c + 0.055) / 1.055, 2.4);
        }
        var luminance = 0.2126 * Channel(0) + 0.7152 * Channel(2) + 0.0722 * Channel(4);
        return 1.05 / (luminance + 0.05);
    }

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
