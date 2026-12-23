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
        var legacyNationalTeamId = Guid.Parse("f6a2827f-0386-5b53-8077-f15e234fac87"); // Egypt legacy national team
        foreach (var item in document.RootElement.EnumerateArray())
        {
            var kind = item.GetProperty("kind").GetString()!;
            var id = item.GetProperty("id").GetGuid();
            db.FootballTeams.Add(new FootballTeam
            {
                Id = id,
                Category = item.GetProperty("category").GetString()!,
                Kind = kind,
                Name = item.GetProperty("name").GetString()!,
                Country = item.GetProperty("country").GetString()!,
                // Registration only exposes clubs. Keep the legacy national-team rows for existing
                // references, but retain a single active legacy row (mirrors the cleanup migration).
                IsDeleted = kind == "national_team" && id != legacyNationalTeamId,
            });
        }
        await db.SaveChangesAsync(ct);
        logger.LogInformation("Seeded {TeamCount} registration football team option(s)", document.RootElement.GetArrayLength());
    }
}
