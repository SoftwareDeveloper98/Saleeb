using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Features;
using Saleeb.Application.Services;

namespace Saleeb.Api.Features;

/// <summary>Runs a catch-up birthday sweep at startup and periodically during the day; inbox rows prevent duplicates.</summary>
public sealed class BirthdayNotificationsWorker : BackgroundService
{
    private static readonly TimeSpan SweepInterval = TimeSpan.FromMinutes(15);
    private readonly IServiceScopeFactory _scopes;
    private readonly ILogger<BirthdayNotificationsWorker> _log;

    public BirthdayNotificationsWorker(IServiceScopeFactory scopes, ILogger<BirthdayNotificationsWorker> log)
    {
        _scopes = scopes;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(SweepInterval);
        do
        {
            try
            {
                using var scope = _scopes.CreateScope();
                var lease = scope.ServiceProvider.GetRequiredService<WorkerLeaseStore>();
                var owner = await lease.TryAcquireAsync("worker:birthday-notifications", TimeSpan.FromMinutes(5), stoppingToken);
                if (owner is null) continue;
                try
                {
                    var created = await scope.ServiceProvider
                        .GetRequiredService<BirthdayNotificationDispatcher>()
                        .DispatchTodayAsync(stoppingToken);
                    if (created > 0) _log.LogInformation("Birthday notification sweep created {Count} inbox notification(s)", created);
                }
                finally
                {
                    await lease.ReleaseAsync("worker:birthday-notifications", owner, CancellationToken.None);
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                // The next interval retries the sweep; successful users are deduplicated by today's inbox row.
                _log.LogError("Birthday notification sweep failed ({ErrorType})", ex.GetType().Name);
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}
