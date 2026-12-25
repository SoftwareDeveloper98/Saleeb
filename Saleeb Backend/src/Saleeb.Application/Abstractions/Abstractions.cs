namespace Saleeb.Application.Abstractions;

public interface IClock { DateTime UtcNow { get; } }

public interface ITokenService
{
    string CreateAccessToken(User user);
    (string token, string hash) NewRefreshToken();
    string Hash(string token);
    int AccessSeconds { get; }
    int RefreshDays { get; }
}


public interface IPasswordService { string Hash(string password); bool Verify(string hash, string password); void Validate(string password); }

/// <summary>The authenticated caller and everything the server needs to decide what they may touch.</summary>
public sealed record UserScope(Guid UserId, string Role, HashSet<Guid> FamilyIds, HashSet<Guid> GroupIds)
{
    public bool IsAdmin => Role == Roles.Admin;
    public bool IsStudent => Role == Roles.Student;
}

public interface IAccessService
{
    Guid UserId { get; }
    string Role { get; }
    Task<UserScope> ScopeAsync(CancellationToken ct = default);
    /// <summary>Throws 404 (not 403) when the family is outside the caller's scope, so existence is not leaked.</summary>
    Task EnsureFamilyAsync(Guid familyId, CancellationToken ct = default);
    Task<bool> CanPermitAsync(string key, Guid? familyId, CancellationToken ct = default);
    Task RequirePermissionAsync(string key, Guid? familyId, CancellationToken ct = default);
    /// <summary>For a student caller, throws 403 when the Admin switched off this own-account ability (`self.*`); no-op for staff.</summary>
    Task RequireStudentAbilityAsync(string key, CancellationToken ct = default);
    /// <summary>Group ids the caller may act in for the given family.</summary>
    Task<IQueryable<Guid>> GroupIdsInScopeAsync(Guid? familyId, CancellationToken ct = default);
    /// <summary>Student ids in the caller's scope (admin: all; secretary: family; assistant/servant: assigned groups; student: self).</summary>
    Task<IQueryable<Guid>> StudentIdsInScopeAsync(Guid? familyId, CancellationToken ct = default);
    Task EnsureStudentAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default);
}


public interface IQrTokenService
{
    string Issue(Guid studentId, DateTime nowUtc);
    /// <summary>Returns the student id when the signature is valid and the token is not older than <paramref name="validitySeconds"/>.</summary>
    Guid Verify(string token, int validitySeconds, DateTime nowUtc);
}


public interface IPointsService
{
    Task<PointsTransaction> AwardAsync(Guid familyId, Guid studentId, int amount, string reason, string sourceType, Guid? sourceId, Guid? issuerId, CancellationToken ct = default, string? reasonEn = null);
    Task<int> BalanceAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default);
    /// <summary>Total points already awarded for one source row (used to reconcile idempotent awards).</summary>
    Task<int> AwardedForSourceAsync(Guid sourceId, string sourceType, CancellationToken ct = default);
}


public interface IPushSender { Task SendAsync(IEnumerable<DeviceToken> tokens, string title, string body, CancellationToken ct, string? link = null, string? titleEn = null, string? bodyEn = null); }

public sealed record FootballResultTeam(int ApiTeamId, string Name, bool? Winner);
public sealed record FootballResultFixture(long ApiFixtureId, DateTime KickoffAtUtc, string Status, string LeagueCountry, FootballResultTeam Home, FootballResultTeam Away, int? HomeGoals, int? AwayGoals, int? HomePenaltyGoals, int? AwayPenaltyGoals);
public sealed record FootballResultsSnapshot(IReadOnlyList<FootballResultFixture> Fixtures, int? RequestsRemaining, int PagesTotal);

public interface IFootballResultsProvider
{
    bool IsConfigured { get; }
    Task<FootballResultsSnapshot> GetFixturesForDateAsync(DateOnly date, CancellationToken ct);
}

public sealed record NotificationMessage(Guid UserId, string Title, string Body, string Type, string? Link = null, string? TitleEn = null, string? BodyEn = null, string? DeduplicationKey = null);

public interface INotifier
{
    Task SendAsync(Guid userId, string title, string body, string type, CancellationToken ct = default, string? link = null, string? titleEn = null, string? bodyEn = null, string? deduplicationKey = null);

    /// <summary>Persists a fan-out batch with chunked saves and shared push payloads. The default keeps existing implementations compatible.</summary>
    async Task SendManyAsync(IEnumerable<NotificationMessage> messages, CancellationToken ct = default)
    {
        foreach (var message in messages)
            await SendAsync(message.UserId, message.Title, message.Body, message.Type, ct, message.Link, message.TitleEn, message.BodyEn, message.DeduplicationKey);
    }
}

