using System.Globalization;
using System.Text.Json;
using Microsoft.Extensions.Configuration;
using Saleeb.Application.Abstractions;

namespace Saleeb.Infrastructure.Services;

/// <summary>Server-only API-Football client. The key is read from configuration and never returned to the app or logged.</summary>
public sealed class ApiFootballResultsProvider : IFootballResultsProvider
{
    private const int MaxPagesPerPoll = 2;
    private readonly HttpClient _http;
    private readonly string? _apiKey;

    public ApiFootballResultsProvider(HttpClient http, IConfiguration configuration)
    {
        _http = http;
        _apiKey = configuration["SportsResults:ApiFootball:ApiKey"];
    }

    public bool IsConfigured => !string.IsNullOrWhiteSpace(_apiKey);

    public async Task<FootballResultsSnapshot> GetFixturesForDateAsync(DateOnly date, CancellationToken ct)
    {
        if (!IsConfigured) return new FootballResultsSnapshot([], null, 0);
        var fixtures = new List<FootballResultFixture>();
        int? remaining = null;
        var pagesTotal = 1;
        for (var page = 1; page <= Math.Min(pagesTotal, MaxPagesPerPoll); page++)
        {
            using var request = new HttpRequestMessage(HttpMethod.Get,
                $"fixtures?date={date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)}&timezone=Africa%2FCairo&page={page}");
            request.Headers.TryAddWithoutValidation("x-apisports-key", _apiKey);
            using var response = await _http.SendAsync(request, HttpCompletionOption.ResponseHeadersRead, ct);
            remaining = ReadRemaining(response);
            if (!response.IsSuccessStatusCode)
                throw new HttpRequestException($"API-Football returned HTTP {(int)response.StatusCode}.");
            await using var stream = await response.Content.ReadAsStreamAsync(ct);
            using var document = await JsonDocument.ParseAsync(stream, cancellationToken: ct);
            var root = document.RootElement;
            if (HasApiErrors(root)) throw new InvalidOperationException("API-Football returned an error response.");
            if (root.TryGetProperty("paging", out var paging) && paging.TryGetProperty("total", out var total) && total.TryGetInt32(out var parsedTotal))
                pagesTotal = Math.Max(1, parsedTotal);
            if (root.TryGetProperty("response", out var rows) && rows.ValueKind == JsonValueKind.Array)
                foreach (var row in rows.EnumerateArray())
                    if (TryParseFixture(row, out var fixture)) fixtures.Add(fixture);
            if (remaining is <= 1 && page < pagesTotal) break;
        }
        return new FootballResultsSnapshot(fixtures, remaining, pagesTotal);
    }

    private static int? ReadRemaining(HttpResponseMessage response)
    {
        if (response.Headers.TryGetValues("x-ratelimit-requests-remaining", out var values) &&
            int.TryParse(values.FirstOrDefault(), NumberStyles.Integer, CultureInfo.InvariantCulture, out var remaining)) return remaining;
        return null;
    }

    private static bool HasApiErrors(JsonElement root)
    {
        if (!root.TryGetProperty("errors", out var errors)) return false;
        return errors.ValueKind switch
        {
            JsonValueKind.Array => errors.GetArrayLength() > 0,
            JsonValueKind.Object => errors.EnumerateObject().Any(),
            JsonValueKind.String => !string.IsNullOrWhiteSpace(errors.GetString()),
            _ => false,
        };
    }

    private static bool TryParseFixture(JsonElement row, out FootballResultFixture fixture)
    {
        fixture = default!;
        if (!row.TryGetProperty("fixture", out var info) ||
            !TryGetInt64(info, "id", out var fixtureId) ||
            !TryGetString(info, "date", out var dateText) ||
            !DateTimeOffset.TryParse(dateText, CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal, out var kickoff) ||
            !row.TryGetProperty("teams", out var teams) ||
            !TryGetTeam(teams, "home", out var home) ||
            !TryGetTeam(teams, "away", out var away) ||
            !row.TryGetProperty("goals", out var goals)) return false;

        var status = info.TryGetProperty("status", out var statusNode) && TryGetString(statusNode, "short", out var statusText) ? statusText : "";
        var leagueCountry = row.TryGetProperty("league", out var league) && TryGetString(league, "country", out var country) ? country : "";
        int? homeGoals = TryGetNullableInt(goals, "home");
        int? awayGoals = TryGetNullableInt(goals, "away");
        int? penaltyHome = null;
        int? penaltyAway = null;
        if (row.TryGetProperty("score", out var score) && score.TryGetProperty("penalty", out var penalties))
        {
            penaltyHome = TryGetNullableInt(penalties, "home");
            penaltyAway = TryGetNullableInt(penalties, "away");
        }
        fixture = new FootballResultFixture(fixtureId, kickoff.UtcDateTime, status, leagueCountry, home, away, homeGoals, awayGoals, penaltyHome, penaltyAway);
        return true;
    }

    private static bool TryGetTeam(JsonElement parent, string key, out FootballResultTeam team)
    {
        team = default!;
        if (!parent.TryGetProperty(key, out var value) || !TryGetInt32(value, "id", out var id) || !TryGetString(value, "name", out var name)) return false;
        bool? winner = null;
        if (value.TryGetProperty("winner", out var winnerNode) &&
            (winnerNode.ValueKind == JsonValueKind.True || winnerNode.ValueKind == JsonValueKind.False))
            winner = winnerNode.GetBoolean();
        team = new FootballResultTeam(id, name, winner);
        return true;
    }

    private static bool TryGetInt32(JsonElement parent, string key, out int value)
    {
        value = 0;
        return parent.TryGetProperty(key, out var node) && node.ValueKind == JsonValueKind.Number && node.TryGetInt32(out value);
    }

    private static bool TryGetInt64(JsonElement parent, string key, out long value)
    {
        value = 0;
        return parent.TryGetProperty(key, out var node) && node.ValueKind == JsonValueKind.Number && node.TryGetInt64(out value);
    }

    private static bool TryGetString(JsonElement parent, string key, out string value)
    {
        value = "";
        if (!parent.TryGetProperty(key, out var node) || node.ValueKind != JsonValueKind.String) return false;
        value = node.GetString() ?? "";
        return value.Length > 0;
    }

    private static int? TryGetNullableInt(JsonElement parent, string key) =>
        parent.TryGetProperty(key, out var node) && node.ValueKind == JsonValueKind.Number && node.TryGetInt32(out var value) ? value : null;
}
