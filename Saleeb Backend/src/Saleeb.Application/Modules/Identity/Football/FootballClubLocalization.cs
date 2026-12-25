using System.Text.Json;

namespace Saleeb.Application.Modules.Identity.Football;

internal sealed record FootballClubTranslation(string NameAr, string CountryAr);

/// <summary>Arabic display names for the Egyptian clubs and current international shortlist.</summary>
internal static class FootballClubLocalization
{
    private static readonly Lazy<IReadOnlyDictionary<Guid, FootballClubTranslation>> Translations = new(Load);

    public static IReadOnlyDictionary<Guid, FootballClubTranslation> ById => Translations.Value;

    private static IReadOnlyDictionary<Guid, FootballClubTranslation> Load()
    {
        using var stream = typeof(FootballClubLocalization).Assembly
            .GetManifestResourceStream("football.club.translations.json")
            ?? throw new InvalidOperationException("The football club Arabic translations are missing.");
        using var document = JsonDocument.Parse(stream);
        var translations = document.RootElement.EnumerateArray().ToDictionary(
            row => row.GetProperty("id").GetGuid(),
            row => new FootballClubTranslation(
                row.GetProperty("nameAr").GetString()!,
                row.GetProperty("countryAr").GetString()!));
        if (translations.Count != 185)
            throw new InvalidOperationException("Arabic translations must cover all 185 selectable clubs.");
        return translations;
    }
}
