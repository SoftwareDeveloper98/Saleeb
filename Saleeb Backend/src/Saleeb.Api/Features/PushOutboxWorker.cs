using Saleeb.Application.Services;

namespace Saleeb.Api.Features;

/// <summary>
/// Drains the durable push outbox in the background. Row-level claims make it safe to run on every
/// replica; delivery failures retry with backoff and end in dead-letter rows instead of blocking or
/// failing the request that persisted the inbox notification.
/// </summary>
public sealed class PushOutboxWorker : BackgroundService
{
    private readonly IServiceScopeFactory _scopes;
    private readonly PushOutboxOptions _options;
    private readonly IHostEnvironment _environment;
    private readonly ILogger<PushOutboxWorker> _log;

    public PushOutboxWorker(
        IServiceScopeFactory scopes,
        PushOutboxOptions options,
        IHostEnvironment environment,
        ILogger<PushOutboxWorker> log)
    {
        _scopes = scopes;
        _options = options;
        _environment = environment;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        // Automated test hosts run as Development/Testing with no push provider; keep their SQLite
        // files free of background polling. A developer can opt in with PushOutbox__Enabled=true.
        if (!_options.Enabled || _environment.IsEnvironment("Testing"))
        {
            _log.LogInformation("Push outbox worker is disabled in this environment");
            return;
        }

        var poll = TimeSpan.FromSeconds(Math.Clamp(_options.PollSeconds, 1, 300));
        using var timer = new PeriodicTimer(poll);
        do
        {
            try
            {
                using var scope = _scopes.CreateScope();
                var dispatcher = scope.ServiceProvider.GetRequiredService<PushOutboxDispatcher>();
                var result = await dispatcher.DispatchBatchAsync(stoppingToken);
                if (result.Claimed > 0)
                {
                    _log.LogInformation(
                        "Push outbox batch: {Claimed} claimed, {Sent} sent, {Retried} retried, {Dead} dead-lettered, {Skipped} skipped",
                        result.Claimed, result.Sent, result.Retried, result.DeadLettered, result.Skipped);
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _log.LogError("Push outbox dispatch failed ({ErrorType})", ex.GetType().Name);
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}
