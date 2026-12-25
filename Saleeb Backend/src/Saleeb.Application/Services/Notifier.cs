using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;
using Saleeb.Application.Modules.Notifications;

namespace Saleeb.Application.Services;

/// <summary>
/// Persists inbox notifications and enqueues durable push outbox rows in the same SaveChanges unit.
/// Push delivery runs in the background worker with retries, so request paths never call the
/// provider or look up device tokens and a provider outage cannot lose or fail an inbox notification.
/// </summary>
public sealed class Notifier : INotifier
{
    private readonly INotificationsDbContext _db;
    private readonly IServiceProvider _sp;

    public Notifier(INotificationsDbContext db, IServiceProvider sp, ILogger<Notifier> log)
    {
        _db = db;
        _sp = sp;
    }

    public async Task SendAsync(Guid userId, string title, string body, string type, CancellationToken ct = default, string? link = null, string? titleEn = null, string? bodyEn = null, string? deduplicationKey = null)
    {
        if (!string.IsNullOrWhiteSpace(deduplicationKey) && await _db.Notifications.IgnoreQueryFilters().AnyAsync(n => n.UserId == userId && n.DeduplicationKey == deduplicationKey, ct))
            return;
        var row = new Notification { UserId = userId, Title = title, TitleEn = titleEn, Body = body, BodyEn = bodyEn, Type = type, Link = link, DeduplicationKey = deduplicationKey };
        var outbox = OutboxFor(row, Now());
        _db.Notifications.Add(row);
        _db.PushOutboxMessages.Add(outbox);
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException) when (!string.IsNullOrWhiteSpace(deduplicationKey))
        {
            Detach(row, outbox);
            if (await _db.Notifications.IgnoreQueryFilters().AnyAsync(n => n.UserId == userId && n.DeduplicationKey == deduplicationKey, ct)) return;
            throw;
        }
    }

    public async Task SendManyAsync(IEnumerable<NotificationMessage> messages, CancellationToken ct = default)
    {
        var pending = messages as ICollection<NotificationMessage> ?? messages.ToList();
        if (pending.Count == 0) return;
        var now = Now();
        foreach (var chunk in pending.Chunk(500))
        {
            var batch = chunk.ToList();
            if (batch.Count == 0) continue;

            var deduped = new List<NotificationMessage>(batch.Count);
            if (batch.Any(m => !string.IsNullOrWhiteSpace(m.DeduplicationKey)))
            {
                var userIds = batch.Select(m => m.UserId).Distinct().ToList();
                var keys = batch.Where(m => !string.IsNullOrWhiteSpace(m.DeduplicationKey))
                    .Select(m => m.DeduplicationKey!).Distinct().ToList();
                var existing = (await _db.Notifications.IgnoreQueryFilters()
                        .Where(n => n.DeduplicationKey != null && keys.Contains(n.DeduplicationKey) && userIds.Contains(n.UserId))
                        .Select(n => new { n.UserId, n.DeduplicationKey })
                        .ToListAsync(ct))
                    .Select(n => (n.UserId, n.DeduplicationKey!)).ToHashSet();
                var seen = new HashSet<(Guid, string)>();
                foreach (var m in batch)
                {
                    if (string.IsNullOrWhiteSpace(m.DeduplicationKey)) { deduped.Add(m); continue; }
                    var key = (m.UserId, m.DeduplicationKey!);
                    if (seen.Add(key) && !existing.Contains(key)) deduped.Add(m);
                }
            }
            else
            {
                deduped.AddRange(batch);
            }
            if (deduped.Count == 0) continue;

            var rows = deduped.Select(m => new Notification
            {
                UserId = m.UserId,
                Title = m.Title,
                TitleEn = m.TitleEn,
                Body = m.Body,
                BodyEn = m.BodyEn,
                Type = m.Type,
                Link = m.Link,
                DeduplicationKey = m.DeduplicationKey,
            }).ToList();
            var outboxes = rows.Select(r => OutboxFor(r, now)).ToList();
            _db.Notifications.AddRange(rows);
            _db.PushOutboxMessages.AddRange(outboxes);
            try
            {
                await _db.SaveChangesAsync(ct);
            }
            catch (DbUpdateException) when (deduped.Any(m => !string.IsNullOrWhiteSpace(m.DeduplicationKey)))
            {
                foreach (var (row, outbox) in rows.Zip(outboxes))
                    Detach(row, outbox);
                // A concurrent writer inserted one of the deduplication keys. Fall back to
                // the single-message path so existing rows are skipped individually.
                foreach (var m in deduped)
                    await SendAsync(m.UserId, m.Title, m.Body, m.Type, ct, m.Link, m.TitleEn, m.BodyEn, m.DeduplicationKey);
                continue;
            }
        }
    }

    private DateTime Now()
    {
        var now = _sp.GetService<IClock>()?.UtcNow ?? DateTime.UtcNow;
        return DateTime.SpecifyKind(now, DateTimeKind.Utc);
    }

    private static PushOutboxMessage OutboxFor(Notification row, DateTime now) => new()
    {
        NotificationId = row.Id,
        UserId = row.UserId,
        Title = row.Title,
        TitleEn = row.TitleEn,
        Body = row.Body,
        BodyEn = row.BodyEn,
        Link = row.Link,
        Status = "pending",
        NextAttemptAt = now,
    };

    private void Detach(Notification row, PushOutboxMessage outbox)
    {
        var notificationEntry = _db.ChangeTracker.Entries<Notification>()
            .FirstOrDefault(entry => ReferenceEquals(entry.Entity, row));
        if (notificationEntry is not null) notificationEntry.State = EntityState.Detached;
        var outboxEntry = _db.ChangeTracker.Entries<PushOutboxMessage>()
            .FirstOrDefault(entry => ReferenceEquals(entry.Entity, outbox));
        if (outboxEntry is not null) outboxEntry.State = EntityState.Detached;
    }
}
