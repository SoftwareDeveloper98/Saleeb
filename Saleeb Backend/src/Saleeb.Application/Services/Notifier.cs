using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Services;

public sealed class Notifier : INotifier
{
    private readonly IAppDbContext _db; private readonly IServiceProvider _sp; private readonly ILogger<Notifier> _log;
    public Notifier(IAppDbContext db, IServiceProvider sp, ILogger<Notifier> log) { _db = db; _sp = sp; _log = log; }
    public async Task SendAsync(Guid userId, string title, string body, string type, CancellationToken ct = default, string? link = null, string? titleEn = null, string? bodyEn = null, string? deduplicationKey = null)
    {
        if (!string.IsNullOrWhiteSpace(deduplicationKey) && await _db.Notifications.IgnoreQueryFilters().AnyAsync(n => n.UserId == userId && n.DeduplicationKey == deduplicationKey, ct))
            return;
        var row = new Notification { UserId = userId, Title = title, TitleEn = titleEn, Body = body, BodyEn = bodyEn, Type = type, Link = link, DeduplicationKey = deduplicationKey };
        _db.Notifications.Add(row);
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException) when (!string.IsNullOrWhiteSpace(deduplicationKey))
        {
            var trackedRow = _db.ChangeTracker.Entries<Notification>()
                .FirstOrDefault(entry => ReferenceEquals(entry.Entity, row));
            if (trackedRow is not null) trackedRow.State = EntityState.Detached;
            if (await _db.Notifications.IgnoreQueryFilters().AnyAsync(n => n.UserId == userId && n.DeduplicationKey == deduplicationKey, ct)) return;
            throw;
        }
        try
        {
            var sender = _sp.GetService<IPushSender>();
            if (sender == null) return;
            // Do not use the request token after committing the inbox row: an HTTP
            // disconnect must not turn an already-persisted domain action into an error.
            var tokens = await _db.DeviceTokens
                .Where(t => t.UserId == userId && t.Enabled)
                .ToListAsync(CancellationToken.None);
            if (tokens.Count > 0)
                await sender.SendAsync(tokens, title, body, CancellationToken.None, link);
        }
        catch (Exception ex)
        {
            // The inbox row is already committed. A provider/lookup outage must not
            // make the originating domain operation appear to have failed.
            _log.LogError("Push delivery failed after the in-app notification was persisted ({ErrorType})", ex.GetType().Name);
        }
    }
}

