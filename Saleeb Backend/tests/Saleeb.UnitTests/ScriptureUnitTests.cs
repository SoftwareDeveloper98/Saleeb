using System.Text.Json;
using Microsoft.Extensions.Options;
using Saleeb.Application.Features.Scripture;

namespace Saleeb.UnitTests;

public class ScriptureUnitTests
{
    private static AgpeyaService Agpeya(params (string Id, AgpeyaPrayerOptions Prayer)[] hours)
    {
        var options = new AgpeyaOptions { Hours = hours.ToDictionary(h => h.Id, h => h.Prayer) };
        return new AgpeyaService(Options.Create(options));
    }

    private static AgpeyaPrayerOptions ValidPrayer(string source = "Agpeya") => new()
    {
        Source = source,
        Sections = new[] { new AgpeyaSectionOptions { Title = "Intro", Paragraphs = new[] { "Paragraph" } } }
    };

    [Fact]
    public void Agpeya_lists_the_seven_canonical_hours_and_reports_configured_text()
    {
        var service = Agpeya(("prime", ValidPrayer()));
        var hours = service.Hours();
        Assert.Equal(new[] { "prime", "terce", "sext", "none", "vespers", "compline", "midnight" }, hours.Select(h => h.Id).ToArray());
        Assert.Equal(new[] { 1, 2, 3, 4, 5, 6, 7 }, hours.Select(h => h.Order).ToArray());
        Assert.True(hours[0].HasText);
        Assert.All(hours.Skip(1), h => Assert.False(h.HasText));
    }

    [Fact]
    public void Agpeya_rejects_incomplete_prayer_configuration_and_handles_hour_ids_case_insensitively()
    {
        var incomplete = new AgpeyaPrayerOptions
        {
            Source = "Agpeya",
            Sections = new[] { new AgpeyaSectionOptions { Title = "Intro", Paragraphs = new[] { "ok", " " } } }
        };
        var noSource = new AgpeyaPrayerOptions { Source = " ", Sections = ValidPrayer().Sections };
        var service = Agpeya(("PRIME", ValidPrayer()), ("terce", incomplete), ("sext", noSource));

        Assert.True(service.Hours()[0].HasText);       // key lookup is case-insensitive
        Assert.False(service.Hours()[1].HasText);      // blank paragraph invalidates the hour
        Assert.False(service.Hours()[2].HasText);      // blank source invalidates the hour
        Assert.NotNull(service.Prayer("prime"));
        Assert.Null(service.Prayer("terce"));
        Assert.Null(service.Prayer("sext"));
        Assert.Null(service.Prayer("not-an-hour"));
    }

    [Fact]
    public void Read_chapters_json_preserves_book_code_casing_under_camel_case_policy()
    {
        var dto = new BibleHomeDto(
            Array.Empty<BibleBookInfoDto>(),
            new[] { "JHN" },
            new Dictionary<string, IReadOnlyList<int>> { ["JHN"] = new[] { 1, 3 } },
            null);
        var options = new JsonSerializerOptions(JsonSerializerDefaults.Web);
        var json = JsonSerializer.Serialize(dto, options);
        using var doc = JsonDocument.Parse(json);
        var read = doc.RootElement.GetProperty("readChapters");
        Assert.True(read.TryGetProperty("JHN", out var chapters));
        Assert.Equal(new[] { 1, 3 }, chapters.EnumerateArray().Select(x => x.GetInt32()).ToArray());
    }
}
