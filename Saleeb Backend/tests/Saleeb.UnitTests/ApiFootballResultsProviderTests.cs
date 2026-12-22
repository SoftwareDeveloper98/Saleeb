using System.Net;
using Microsoft.Extensions.Configuration;
using Saleeb.Infrastructure.Services;

namespace Saleeb.UnitTests;

public sealed class ApiFootballResultsProviderTests
{
    [Fact]
    public async Task Gets_fixtures_with_server_key_and_parses_result_fields()
    {
        var calls = new List<HttpRequestMessage>();
        var body = """
        {
          "errors": [], "paging": {"current": 1, "total": 1},
          "response": [{
            "fixture": {"id": 50001, "date": "2026-12-21T18:00:00+00:00", "status": {"short": "PEN"}},
            "league": {"country": "Egypt"},
            "teams": {"home": {"id": 10, "name": "Al Ahly", "winner": true}, "away": {"id": 20, "name": "Zamalek", "winner": false}},
            "goals": {"home": 1, "away": 1}, "score": {"penalty": {"home": 4, "away": 3}}
          }]
        }
        """;
        var client = new HttpClient(new StubHandler((request, _) =>
        {
            calls.Add(request);
            var response = new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(body) };
            response.Headers.TryAddWithoutValidation("x-ratelimit-requests-remaining", "99");
            return Task.FromResult(response);
        })) { BaseAddress = new Uri("https://v3.football.api-sports.io/") };
        var provider = new ApiFootballResultsProvider(client, Config("private-test-key"));

        var result = await provider.GetFixturesForDateAsync(new DateOnly(2026, 12, 21), CancellationToken.None);

        Assert.True(provider.IsConfigured);
        Assert.Single(calls);
        Assert.Equal("private-test-key", calls[0].Headers.GetValues("x-apisports-key").Single());
        Assert.Contains("date=2026-12-21", calls[0].RequestUri!.Query);
        var fixture = Assert.Single(result.Fixtures);
        Assert.Equal(50001L, fixture.ApiFixtureId);
        Assert.Equal("PEN", fixture.Status);
        Assert.Equal("Al Ahly", fixture.Home.Name);
        Assert.Equal(true, fixture.Home.Winner);
        Assert.Equal(4, fixture.HomePenaltyGoals);
        Assert.Equal(3, fixture.AwayPenaltyGoals);
        Assert.Equal(99, result.RequestsRemaining);
    }

    [Fact]
    public async Task Retrieves_at_most_two_pages_to_stay_within_the_daily_budget()
    {
        var requests = new List<string>();
        var client = new HttpClient(new StubHandler((request, _) =>
        {
            requests.Add(request.RequestUri!.Query);
            var page = request.RequestUri.Query.Contains("page=2", StringComparison.Ordinal) ? 2 : 1;
            var body = $$"""
            {"errors": [], "paging": {"current": {{page}}, "total": 3}, "response": []}
            """;
            return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(body) });
        })) { BaseAddress = new Uri("https://v3.football.api-sports.io/") };
        var provider = new ApiFootballResultsProvider(client, Config("key"));

        var result = await provider.GetFixturesForDateAsync(new DateOnly(2026, 12, 21), CancellationToken.None);

        Assert.Equal(2, requests.Count);
        Assert.Equal(3, result.PagesTotal);
    }

    private static IConfiguration Config(string apiKey) => new ConfigurationBuilder()
        .AddInMemoryCollection(new Dictionary<string, string?> { ["SportsResults:ApiFootball:ApiKey"] = apiKey })
        .Build();

    private sealed class StubHandler(Func<HttpRequestMessage, CancellationToken, Task<HttpResponseMessage>> callback) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) => callback(request, cancellationToken);
    }
}
