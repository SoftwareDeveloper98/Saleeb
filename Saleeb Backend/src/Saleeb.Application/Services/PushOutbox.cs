using System.Diagnostics.Metrics;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;
using Saleeb.Application.Modules.Notifications;

namespace Saleeb.Application.Services;

/// <summary>
/// Process-wide OpenTelemetry-compatible counters for the durable push outbox. The meter is
/// registered with the API's OTel metrics pipeline, so counters are exported over OTLP when
/// configured and are otherwise cheap in-process no-ops.
/// </summary>
public static class PushOutboxMetrics
{
    public const string MeterName = "Saleeb.PushOutbox";
    private static readonly Meter Meter = new(MeterName);

    public static readonly Counter<long> Claimed = Meter.CreateCounter<long>("saleeb.push_outbox.claimed", "notifications");
    public static readonly Counter<long> Sent = Meter.CreateCounter<long>("saleeb.push_outbox.sent", "notifications");
    public static readonly Counter<long> Retried = Meter.CreateCounter<long>("saleeb.push_outbox.retried", "notifications");
    public static readonly Counter<long> DeadLettered = Meter.CreateCounter<long>("saleeb.push_outbox.dead_lettered", "notifications");
    public static readonly Counter<long> Skipped = Meter.CreateCounter<long>("saleeb.push_outbox.skipped", "notifications");
    public static readonly Counter<long> ProviderFailures = Meter.CreateCounter<long>("saleeb.push_outbox.provider_failures", "notifications");
    public static readonly Counter<long> ProviderNotConfigured = Meter.CreateCounter<long>("saleeb.push_outbox.provider_not_configured", "notifications");
    public static readonly Counter<long> InvalidTokensDisabled = Meter.CreateCounter<long>("saleeb.push_outbox.invalid_tokens_disabled", "tokens");
}

public sealed class PushOutboxOptions
{
    public bool Enabled { get; set; } = true;
    public int PollSeconds { get; set; } = 5;
    public int BatchSize { get; set; } = 200;
    public int MaxAttempts { get; set; } = 5;
}

public sealed record PushOutboxDispatchResult(int Claimed, int Sent, int Retried, int DeadLettered, int Skipped);

/// <summary>
/// Drains durable push outbox rows in batches. Rows are claimed atomically with an owner token and a
/// short lease, grouped by payload and delivered through <see cref="IPushSender"/>; failures retry
/// with exponential backoff and become dead-letter rows after the configured attempt limit.
/// The inbox notification is already persisted and is never rolled back by a push failure.
/// </summary>
public sealed class PushOutboxDispatcher
{
    private static readonly PushOutboxDispatchResult Empty = new(0, 0, 0, 0, 0);
    private readonly INotificationsDbContext _db;
    private readonly IServiceProvider _sp;
    private readonly IClock _clock;
    private readonly PushOutboxOptions _options;
    private readonly ILogger<PushOutboxDispatcher> _log;
    private readonly string _owner = Guid.NewGuid().ToString("N");

    public PushOutboxDispatcher(INotificationsDbContext db, IServiceProvider sp, IClock clock, PushOutboxOptions options, ILogger<PushOutboxDispatcher> log)
    {
        _db = db;
        _sp = sp;
        _clock = clock;
        _options = options;
        _log = log;
    }

    public async Task<PushOutboxDispatchResult> DispatchBatchAsync(CancellationToken ct = default)
    {
        var batchSize = Math.Clamp(_options.BatchSize, 1, 500);
        var maxAttempts = Math.Clamp(_options.MaxAttempts, 1, 20);
        var now = Now();
        var ids = await _db.PushOutboxMessages.AsNoTracking()
            .Where(m => (m.Status == "pending" && m.NextAttemptAt <= now) ||
                        (m.Status == "processing" && m.LockedUntil != null && m.LockedUntil <= now))
            .OrderBy(m => m.NextAttemptAt)
            .Take(batchSize)
            .Select(m => m.Id)
            .ToListAsync(ct);
        if (ids.Count == 0) return Empty;

        var lockUntil = now.AddMinutes(5);
        var claimedCount = await _db.PushOutboxMessages
            .Where(m => ids.Contains(m.Id) &&
                        ((m.Status == "pending" && m.NextAttemptAt <= now) ||
                         (m.Status == "processing" && m.LockedUntil != null && m.LockedUntil <= now)))
            .ExecuteUpdateAsync(s => s
                .SetProperty(m => m.Status, "processing")
                .SetProperty(m => m.LockedUntil, lockUntil)
                .SetProperty(m => m.LockOwner, _owner)
                .SetProperty(m => m.UpdatedAt, now), ct);
        if (claimedCount == 0) return Empty;

        var claimed = await _db.PushOutboxMessages.AsNoTracking()
            .Where(m => ids.Contains(m.Id) && m.Status == "processing" && m.LockOwner == _owner)
            .ToListAsync(ct);
        if (claimed.Count == 0) return Empty;
        PushOutboxMetrics.Claimed.Add(claimed.Count);

        var sent = 0;
        var skipped = 0;
        var retried = 0;
        var dead = 0;
        try
        {
            var userIds = claimed.Select(m => m.UserId).Distinct().ToList();
            var tokens = await _db.DeviceTokens.AsNoTracking()
                .Where(t => userIds.Contains(t.UserId) && t.Enabled && t.Token != "")
                .ToListAsync(ct);
            var tokensByUser = tokens
                .GroupBy(t => t.UserId)
                .ToDictionary(g => g.Key, g => g.GroupBy(t => t.Token).Select(x => x.First()).ToList());
            var withTokens = claimed.Where(m => tokensByUser.ContainsKey(m.UserId)).ToList();
            var withoutTokens = claimed.Where(m => !tokensByUser.ContainsKey(m.UserId)).ToList();
            if (withoutTokens.Count > 0)
            {
                skipped += await MarkSentAsync(withoutTokens, now, ct);
                PushOutboxMetrics.Skipped.Add(withoutTokens.Count);
            }

            if (withTokens.Count > 0)
            {
                var sender = _sp.GetService<IPushSender>();
                if (sender is null)
                {
                    skipped += await MarkSentAsync(withTokens, now, ct);
                    PushOutboxMetrics.Skipped.Add(withTokens.Count);
                }
                else
                {
                    foreach (var group in withTokens.GroupBy(m => (m.Title, m.Body, m.Link, m.TitleEn, m.BodyEn)))
                    {
                        ct.ThrowIfCancellationRequested();
                        var rows = group.ToList();
                        var payloadTokens = rows
                            .SelectMany(m => tokensByUser[m.UserId])
                            .GroupBy(t => t.Token)
                            .Select(g => g.First())
                            .ToList();
                        try
                        {
                            await sender.SendAsync(payloadTokens, group.Key.Title, group.Key.Body, ct, group.Key.Link, group.Key.TitleEn, group.Key.BodyEn);
                            var sentCount = await MarkSentAsync(rows, now, ct);
                            sent += sentCount;
                            PushOutboxMetrics.Sent.Add(sentCount);
                        }
                        catch (OperationCanceledException) when (ct.IsCancellationRequested)
                        {
                            throw;
                        }
                        catch (Exception ex)
                        {
                            var errorType = ex.GetType().Name;
                            if (errorType.Length > 64) errorType = errorType[..64];
                            var failedAt = Now();
                            var (retryCount, deadCount) = await MarkFailedAsync(rows, errorType, failedAt, maxAttempts, ct);
                            retried += retryCount;
                            dead += deadCount;
                            PushOutboxMetrics.ProviderFailures.Add(rows.Count);
                            PushOutboxMetrics.Retried.Add(retryCount);
                            PushOutboxMetrics.DeadLettered.Add(deadCount);
                            _log.LogWarning(
                                "Push outbox delivery failed for {Count} notification(s) ({ErrorType}); {Retried} retried, {Dead} dead-lettered",
                                rows.Count, errorType, retryCount, deadCount);
                        }
                    }
                }
            }

            return new PushOutboxDispatchResult(claimed.Count, sent, retried, dead, skipped);
        }
        catch
        {
            try { await ReleaseOwnedAsync(CancellationToken.None); }
            catch (Exception releaseEx)
            {
                _log.LogWarning("Could not release push outbox claims ({ErrorType})", releaseEx.GetType().Name);
            }
            throw;
        }
    }

    private async Task<int> MarkSentAsync(IReadOnlyCollection<PushOutboxMessage> rows, DateTime now, CancellationToken ct)
    {
        if (rows.Count == 0) return 0;
        var ids = rows.Select(row => row.Id).ToList();
        return await _db.PushOutboxMessages
            .Where(m => ids.Contains(m.Id) && m.Status == "processing" && m.LockOwner == _owner)
            .ExecuteUpdateAsync(s => s
                .SetProperty(m => m.Status, "sent")
                .SetProperty(m => m.Attempts, m => m.Attempts + 1)
                .SetProperty(m => m.LockedUntil, (DateTime?)null)
                .SetProperty(m => m.LockOwner, (string?)null)
                .SetProperty(m => m.ProcessedAt, now)
                .SetProperty(m => m.LastError, (string?)null)
                .SetProperty(m => m.UpdatedAt, now), ct);
    }

    private async Task<(int Retried, int Dead)> MarkFailedAsync(
        IReadOnlyCollection<PushOutboxMessage> rows,
        string errorType,
        DateTime now,
        int maxAttempts,
        CancellationToken ct)
    {
        var retried = 0;
        var dead = 0;
        foreach (var row in rows)
        {
            var attempts = row.Attempts + 1;
            var terminal = attempts >= maxAttempts;
            var nextAttempt = now.Add(Backoff(attempts));
            var updated = await _db.PushOutboxMessages
                .Where(m => m.Id == row.Id && m.Status == "processing" && m.LockOwner == _owner)
                .ExecuteUpdateAsync(s => s
                    .SetProperty(m => m.Status, terminal ? "dead" : "pending")
                    .SetProperty(m => m.Attempts, attempts)
                    .SetProperty(m => m.NextAttemptAt, nextAttempt)
                    .SetProperty(m => m.LockedUntil, (DateTime?)null)
                    .SetProperty(m => m.LockOwner, (string?)null)
                    .SetProperty(m => m.ProcessedAt, terminal ? now : (DateTime?)null)
                    .SetProperty(m => m.LastError, errorType)
                    .SetProperty(m => m.UpdatedAt, now), ct);
            if (updated != 1) continue;
            if (terminal) dead++;
            else retried++;
        }
        return (retried, dead);
    }

    private async Task ReleaseOwnedAsync(CancellationToken ct)
    {
        var now = Now();
        await _db.PushOutboxMessages
            .Where(m => m.Status == "processing" && m.LockOwner == _owner)
            .ExecuteUpdateAsync(s => s
                .SetProperty(m => m.Status, "pending")
                .SetProperty(m => m.NextAttemptAt, now)
                .SetProperty(m => m.LockedUntil, (DateTime?)null)
                .SetProperty(m => m.LockOwner, (string?)null)
                .SetProperty(m => m.UpdatedAt, now), ct);
    }

    private DateTime Now() => DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);

    private static TimeSpan Backoff(int attempts) => attempts switch
    {
        <= 1 => TimeSpan.FromSeconds(30),
        2 => TimeSpan.FromMinutes(2),
        3 => TimeSpan.FromMinutes(10),
        4 => TimeSpan.FromMinutes(30),
        _ => TimeSpan.FromHours(2),
    };
}
