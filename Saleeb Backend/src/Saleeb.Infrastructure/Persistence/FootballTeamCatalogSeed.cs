using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence;

/// <summary>Seeds the bundled Saleeb-owned team catalog for EnsureCreated deployments (notably SQLite integration tests).</summary>
internal static class FootballTeamCatalogSeed
{
    public static async Task EnsureSeededAsync(AppDbContext db, ILogger logger, CancellationToken ct = default)
    {
        if (await db.FootballTeams.IgnoreQueryFilters().AnyAsync(ct)) return;
        await using var stream = typeof(FootballTeamCatalogSeed).Assembly.GetManifestResourceStream("seed.football_teams.json")
            ?? throw new InvalidOperationException("The football team seed catalog is missing.");
        using var document = await JsonDocument.ParseAsync(stream, cancellationToken: ct);
        foreach (var item in document.RootElement.EnumerateArray())
        {
            db.FootballTeams.Add(new FootballTeam
            {
                Id = item.GetProperty("id").GetGuid(),
                Category = item.GetProperty("category").GetString()!,
                Kind = item.GetProperty("kind").GetString()!,
                Name = item.GetProperty("name").GetString()!,
                Country = item.GetProperty("country").GetString()!,
            });
        }
        await db.SaveChangesAsync(ct);
        logger.LogInformation("Seeded {TeamCount} registration football team option(s)", document.RootElement.GetArrayLength());
    }
}
