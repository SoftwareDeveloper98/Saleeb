using System.Text.Json;

namespace Saleeb.Application.Modules.Identity.Football;

/// <summary>Curated prestige order for the selectable Egyptian and international club catalogs.</summary>
internal static class FootballClubPrestigeRanking
{
    private sealed record Entry(Guid Id, string Category, int Rank, int Tier);
    private static readonly Lazy<IReadOnlyDictionary<Guid, int>> Ranks = new(Load);

    public static IReadOnlyDictionary<Guid, int> ById => Ranks.Value;

    private static IReadOnlyDictionary<Guid, int> Load()
    {
        using var stream = typeof(FootballClubPrestigeRanking).Assembly
            .GetManifestResourceStream("football.club.prestige.ranking.json")
            ?? throw new InvalidOperationException("The football club prestige ranking is missing.");
        using var document = JsonDocument.Parse(stream);
        var entries = document.RootElement.EnumerateArray()
            .Select(row => new Entry(
                row.GetProperty("id").GetGuid(),
                row.GetProperty("category").GetString()!,
                row.GetProperty("rank").GetInt32(),
                row.GetProperty("tier").GetInt32()))
            .ToArray();
        if (entries.Length != 185 || entries.Select(entry => entry.Id).Distinct().Count() != entries.Length)
            throw new InvalidOperationException("The prestige ranking must cover all 185 selectable clubs exactly once.");
        foreach (var (category, count) in new[] { ("egyptian", 35), ("international", 150) })
        {
            var ranks = entries.Where(entry => entry.Category == category).Select(entry => entry.Rank).Order().ToArray();
            if (!ranks.SequenceEqual(Enumerable.Range(1, count)))
                throw new InvalidOperationException($"The {category} prestige ranks must be a unique sequence from 1 to {count}.");
        }
        if (entries.Any(entry => entry.Tier is < 1 or > 4))
            throw new InvalidOperationException("Prestige tiers must be between 1 and 4.");
        return entries.ToDictionary(entry => entry.Id, entry => entry.Rank);
    }
}
