using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Features;
using Saleeb.Application.Services;

namespace Saleeb.Api.Features;

/// <summary>Polls one global date feed every 30 minutes during the Cairo football window, within the user's 100-call/day budget.</summary>
public sealed class FootballResultsWorker : BackgroundService
{
    private static readonly TimeSpan PollInterval = TimeSpan.FromMinutes(30);
    private static readonly TimeZoneInfo Cairo = FindCairoTimeZone();
    private readonly IServiceScopeFactory _scopes;
    private readonly IConfiguration _configuration;
    private readonly ILogger<FootballResultsWorker> _log;
    private DateOnly? _pauseUntilCairoDate;

    public FootballResultsWorker(IServiceScopeFactory scopes, IConfiguration configuration, ILogger<FootballResultsWorker> log)
    {
        _scopes = scopes;
        _configuration = configuration;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (string.IsNullOrWhiteSpace(_configuration["SportsResults:ApiFootball:ApiKey"]))
        {
            _log.LogInformation("Football result polling is disabled until SportsResults:ApiFootball:ApiKey is configured");
            return;
        }

        using var timer = new PeriodicTimer(PollInterval);
        do
        {
            try
            {
                var localNow = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, Cairo);
                var localTime = localNow.TimeOfDay;
                // Covers morning Asian fixtures through late European/African kickoffs: 07:00–03:00 Cairo.
                var localDate = DateOnly.FromDateTime(localNow);
                if (_pauseUntilCairoDate.HasValue && localDate < _pauseUntilCairoDate.Value) continue;
                if (_pauseUntilCairoDate.HasValue && localDate >= _pauseUntilCairoDate.Value) _pauseUntilCairoDate = null;
                if (localTime >= TimeSpan.FromHours(7) || localTime < TimeSpan.FromHours(3))
                {
                    using var scope = _scopes.CreateScope();
                    var lease = scope.ServiceProvider.GetRequiredService<WorkerLeaseStore>();
                    var owner = await lease.TryAcquireAsync("worker:football-results", TimeSpan.FromMinutes(10), stoppingToken);
                    if (owner is null) continue;
                    try
                    {
                        var result = await scope.ServiceProvider
                            .GetRequiredService<FootballResultNotificationDispatcher>()
                            .DispatchDateAsync(localDate, stoppingToken);
                        if (result.NotificationCount > 0) _log.LogInformation("Football result poll created {Count} inbox notification(s)", result.NotificationCount);
                        if (result.RequestsRemaining is <= 1)
                        {
                            _pauseUntilCairoDate = localDate.AddDays(1);
                            _log.LogWarning("Football polling paused until the next Cairo day because the API-Football request quota is nearly exhausted");
                        }
                    }
                    finally
                    {
                        await lease.ReleaseAsync("worker:football-results", owner, CancellationToken.None);
                    }
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _log.LogError("Football result polling failed ({ErrorType})", ex.GetType().Name);
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }

    private static TimeZoneInfo FindCairoTimeZone()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); }
        catch (TimeZoneNotFoundException)
        {
            try { return TimeZoneInfo.FindSystemTimeZoneById("Egypt Standard Time"); }
            catch (TimeZoneNotFoundException) { return TimeZoneInfo.CreateCustomTimeZone("Cairo", TimeSpan.FromHours(2), "Cairo", "Cairo"); }
        }
    }
}
