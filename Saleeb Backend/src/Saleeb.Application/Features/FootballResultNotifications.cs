using System.Globalization;
using System.Text;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;
using Saleeb.Application.Modules.Notifications;

namespace Saleeb.Application.Features;

/// <summary>Turns final API-Football fixtures into one bilingual inbox/push notification for each affected account.</summary>
public sealed record FootballResultDispatchSummary(int NotificationCount, int? RequestsRemaining);

public sealed class FootballResultNotificationDispatcher
{
    private static readonly SemaphoreSlim DispatchGate = new(1, 1);
    private static readonly HashSet<string> FinalStatuses = new(StringComparer.OrdinalIgnoreCase) { "FT", "AET", "PEN" };
    private static readonly HashSet<string> ClubNameTokens = new(StringComparer.Ordinal) { "fc", "sc", "cf", "afc", "club", "football" };

    private readonly INotificationsDbContext _db;
    private readonly IFootballResultsProvider _provider;
    private readonly INotifier _notifier;
    private readonly ILogger<FootballResultNotificationDispatcher> _log;
    private sealed record Recipient(Guid Id, Guid? EgyptianFootballTeamId, Guid? InternationalFootballTeamId);

    public FootballResultNotificationDispatcher(
        INotificationsDbContext db,
        IFootballResultsProvider provider,
        INotifier notifier,
        ILogger<FootballResultNotificationDispatcher> log)
    {
        _db = db;
        _provider = provider;
        _notifier = notifier;
        _log = log;
    }

    public async Task<FootballResultDispatchSummary> DispatchDateAsync(DateOnly date, CancellationToken ct)
    {
        if (!_provider.IsConfigured) return new FootballResultDispatchSummary(0, null);
        await DispatchGate.WaitAsync(ct);
        try
        {
            var snapshot = await _provider.GetFixturesForDateAsync(date, ct);
            if (snapshot.PagesTotal > 2)
                _log.LogWarning("API-Football returned {PageCount} pages for one date; only the first two pages are requested to preserve the daily quota", snapshot.PagesTotal);
            else if (snapshot.PagesTotal > 1 && snapshot.RequestsRemaining is <= 1)
                _log.LogWarning("API-Football fixture results were paginated but the daily quota prevented fetching every page");
            if (snapshot.RequestsRemaining is <= 2)
                _log.LogWarning("API-Football daily request quota is nearly exhausted ({RequestsRemaining} requests remaining)", snapshot.RequestsRemaining);

            var catalog = await _db.FootballTeams.ToListAsync(ct);
            if (catalog.Count == 0 || snapshot.Fixtures.Count == 0) return new FootballResultDispatchSummary(0, snapshot.RequestsRemaining);
            var byApiId = catalog.Where(team => team.ApiFootballTeamId.HasValue)
                .ToDictionary(team => team.ApiFootballTeamId!.Value);
            var byName = BuildNameIndex(catalog);
            var mappingsChanged = false;
            var created = 0;

            foreach (var fixture in snapshot.Fixtures)
            {
                ct.ThrowIfCancellationRequested();
                if (!FinalStatuses.Contains(fixture.Status)) continue;
                if (fixture.HomeGoals is null || fixture.AwayGoals is null) continue;

                var home = ResolveTeam(fixture.Home, fixture.LeagueCountry, catalog, byApiId, byName, ref mappingsChanged);
                var away = ResolveTeam(fixture.Away, fixture.LeagueCountry, catalog, byApiId, byName, ref mappingsChanged);
                var winnerId = WinnerId(fixture, home, away);
                var penaltyWinnerExists = fixture.Status.Equals("PEN", StringComparison.OrdinalIgnoreCase) &&
                    fixture.HomePenaltyGoals.HasValue && fixture.AwayPenaltyGoals.HasValue &&
                    fixture.HomePenaltyGoals != fixture.AwayPenaltyGoals;
                var isDraw = winnerId is null && !penaltyWinnerExists && fixture.Home.Winner != true && fixture.Away.Winner != true && fixture.HomeGoals == fixture.AwayGoals;
                var relevantIds = new[] { home?.Id, away?.Id }.Where(id => id.HasValue).Select(id => id!.Value).Distinct().ToArray();
                if (relevantIds.Length == 0) continue;

                var recipients = await _db.Users
                    .Where(user => user.Status == "active" && (
                        (user.EgyptianFootballTeamId.HasValue && relevantIds.Contains(user.EgyptianFootballTeamId.Value)) ||
                        (user.InternationalFootballTeamId.HasValue && relevantIds.Contains(user.InternationalFootballTeamId.Value))))
                    .Select(user => new Recipient(user.Id, user.EgyptianFootballTeamId, user.InternationalFootballTeamId))
                    .ToListAsync(ct);
                if (recipients.Count == 0) continue;

                var deduplicationKey = $"api-football:fixture:{fixture.ApiFixtureId}";
                var recipientIds = recipients.Select(user => user.Id).ToArray();
                var alreadyNotified = (await _db.Notifications.IgnoreQueryFilters()
                        .Where(notification => notification.Type == "footballResult" &&
                            notification.DeduplicationKey == deduplicationKey &&
                            recipientIds.Contains(notification.UserId))
                        .Select(notification => notification.UserId)
                        .ToListAsync(ct))
                    .ToHashSet();

                var messages = new List<NotificationMessage>();
                foreach (var recipient in recipients)
                {
                    if (alreadyNotified.Contains(recipient.Id)) continue;
                    var selectedTeamId = SelectedFixtureTeamId(recipient, home?.Id, away?.Id);
                    if (selectedTeamId is null) continue;
                    var selectedIsHome = selectedTeamId == home?.Id;
                    var selected = selectedIsHome ? fixture.Home : fixture.Away;
                    var opponent = selectedIsHome ? fixture.Away : fixture.Home;
                    var selectedGoals = selectedIsHome ? fixture.HomeGoals.Value : fixture.AwayGoals.Value;
                    var opponentGoals = selectedIsHome ? fixture.AwayGoals.Value : fixture.HomeGoals.Value;
                    var outcome = isDraw ? "draw" : winnerId == selectedTeamId ? "win" : "loss";
                    var hasPenalties = fixture.Status.Equals("PEN", StringComparison.OrdinalIgnoreCase) && fixture.HomePenaltyGoals.HasValue && fixture.AwayPenaltyGoals.HasValue;
                    var penaltyScore = hasPenalties ? $"{SelectedPenaltyGoals(fixture, selectedIsHome)}-{OpponentPenaltyGoals(fixture, selectedIsHome)}" : "";
                    var penaltyAr = hasPenalties ? $" (ركلات الترجيح {ArabicScore(penaltyScore)})" : "";
                    var penaltyEn = hasPenalties ? $" (penalties {penaltyScore})" : "";
                    var score = $"{selectedGoals}-{opponentGoals}";
                    var scoreAr = ArabicScore(score);
                    var (bodyAr, bodyEn) = outcome switch
                    {
                        "win" => ($"فاز {selected.Name} على {opponent.Name} بنتيجة {scoreAr}{penaltyAr}.", $"{selected.Name} beat {opponent.Name}, {score}{penaltyEn}."),
                        "loss" => ($"خسر {selected.Name} أمام {opponent.Name} بنتيجة {scoreAr}{penaltyAr}.", $"{selected.Name} lost to {opponent.Name}, {score}{penaltyEn}."),
                        _ => ($"تعادل {selected.Name} مع {opponent.Name} بنتيجة {scoreAr}.", $"{selected.Name} drew with {opponent.Name}, {score}."),
                    };

                    messages.Add(new NotificationMessage(
                        recipient.Id,
                        "نتيجة مباراة فريقك",
                        bodyAr,
                        "footballResult",
                        null,
                        "Your team match result",
                        bodyEn,
                        deduplicationKey));
                    alreadyNotified.Add(recipient.Id);
                }
                if (messages.Count > 0)
                {
                    await _notifier.SendManyAsync(messages, ct);
                    created += messages.Count;
                }
            }

            if (mappingsChanged) await _db.SaveChangesAsync(ct);
            return new FootballResultDispatchSummary(created, snapshot.RequestsRemaining);
        }
        finally
        {
            DispatchGate.Release();
        }
    }

    private static Guid? SelectedFixtureTeamId(Recipient recipient, Guid? homeId, Guid? awayId)
    {
        var egyptianId = recipient.EgyptianFootballTeamId;
        var internationalId = recipient.InternationalFootballTeamId;
        if (egyptianId == homeId || internationalId == homeId) return homeId;
        if (egyptianId == awayId || internationalId == awayId) return awayId;
        return null;
    }

    private static Guid? WinnerId(FootballResultFixture fixture, FootballTeam? home, FootballTeam? away)
    {
        if (fixture.Home.Winner == true) return home?.Id;
        if (fixture.Away.Winner == true) return away?.Id;
        if (fixture.Status.Equals("PEN", StringComparison.OrdinalIgnoreCase) &&
            fixture.HomePenaltyGoals.HasValue && fixture.AwayPenaltyGoals.HasValue &&
            fixture.HomePenaltyGoals != fixture.AwayPenaltyGoals)
            return fixture.HomePenaltyGoals.Value > fixture.AwayPenaltyGoals.Value ? home?.Id : away?.Id;
        if (fixture.HomeGoals == fixture.AwayGoals) return null;
        return fixture.HomeGoals!.Value > fixture.AwayGoals!.Value ? home?.Id : away?.Id;
    }

    private static string ArabicScore(string value) => $"\u2066{ArabicDigits(value)}\u2069";

    private static string ArabicDigits(string value) => string.Concat(value.Select(character =>
        character is >= '0' and <= '9' ? (char)('\u0660' + character - '0') : character));

    private static int SelectedPenaltyGoals(FootballResultFixture fixture, bool home) => home ? fixture.HomePenaltyGoals!.Value : fixture.AwayPenaltyGoals!.Value;
    private static int OpponentPenaltyGoals(FootballResultFixture fixture, bool home) => home ? fixture.AwayPenaltyGoals!.Value : fixture.HomePenaltyGoals!.Value;

    private static Dictionary<string, List<FootballTeam>> BuildNameIndex(IEnumerable<FootballTeam> catalog)
    {
        var index = new Dictionary<string, List<FootballTeam>>(StringComparer.Ordinal);
        foreach (var team in catalog)
        {
            foreach (var key in NameKeys(team.Name))
            {
                if (!index.TryGetValue(key, out var matches)) index[key] = matches = [];
                if (!matches.Any(existing => existing.Id == team.Id)) matches.Add(team);
            }
        }
        return index;
    }

    private static FootballTeam? ResolveTeam(
        FootballResultTeam resultTeam,
        string leagueCountry,
        IReadOnlyCollection<FootballTeam> catalog,
        IDictionary<int, FootballTeam> byApiId,
        IReadOnlyDictionary<string, List<FootballTeam>> byName,
        ref bool changed)
    {
        if (byApiId.TryGetValue(resultTeam.ApiTeamId, out var existing)) return existing;
        var candidates = NameKeys(resultTeam.Name)
            .Where(byName.ContainsKey)
            .SelectMany(key => byName[key])
            .DistinctBy(team => team.Id)
            .ToList();
        if (candidates.Count > 1)
        {
            var countryKey = Normalize(leagueCountry);
            var sameCountry = candidates.Where(team => Normalize(team.Country) == countryKey).ToList();
            if (sameCountry.Count == 1) candidates = sameCountry;
        }
        if (candidates.Count != 1) return null;
        var match = candidates[0];
        if (match.ApiFootballTeamId.HasValue && match.ApiFootballTeamId.Value != resultTeam.ApiTeamId) return null;
        if (catalog.Any(team => team.ApiFootballTeamId == resultTeam.ApiTeamId && team.Id != match.Id)) return null;
        match.ApiFootballTeamId = resultTeam.ApiTeamId;
        byApiId[resultTeam.ApiTeamId] = match;
        changed = true;
        return match;
    }

    private static IEnumerable<string> NameKeys(string name)
    {
        var decomposed = name.Normalize(NormalizationForm.FormD);
        var tokens = new string(decomposed
            .Where(character => CharUnicodeInfo.GetUnicodeCategory(character) != UnicodeCategory.NonSpacingMark)
            .Select(character => char.IsLetterOrDigit(character) ? char.ToLowerInvariant(character) : ' ')
            .ToArray())
            .Split(' ', StringSplitOptions.RemoveEmptyEntries);
        if (tokens.Length == 0) yield break;
        var complete = string.Join(' ', tokens);
        yield return complete;
        var start = 0;
        var end = tokens.Length;
        while (start < end && ClubNameTokens.Contains(tokens[start])) start++;
        while (end > start && ClubNameTokens.Contains(tokens[end - 1])) end--;
        if (end > start)
        {
            var stripped = string.Join(' ', tokens[start..end]);
            if (stripped.Length >= 4 && stripped != complete) yield return stripped;
        }
    }

    private static string Normalize(string value) => string.Concat(NameKeys(value).FirstOrDefault() ?? "");
}
