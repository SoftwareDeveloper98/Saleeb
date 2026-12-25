using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;
using Saleeb.Application.Modules.BackgroundJobs;

namespace Saleeb.Application.Services;

/// <summary>
/// Database-backed lease so a scheduled worker runs once across API replicas. A crashed owner's
/// lease expires after <c>ttl</c>, letting another replica take over on its next tick.
/// </summary>
public sealed class WorkerLeaseStore
{
    private readonly IBackgroundJobsDbContext _db;
    private readonly IClock _clock;

    public WorkerLeaseStore(IBackgroundJobsDbContext db, IClock clock)
    {
        _db = db;
        _clock = clock;
    }

    public async Task<string?> TryAcquireAsync(string key, TimeSpan ttl, CancellationToken ct = default)
    {
        var now = DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);
        var owner = Guid.NewGuid().ToString("N");
        var until = now.Add(ttl);
        var updated = await _db.BackgroundTaskLeases
            .Where(x => x.Key == key && x.LockedUntil <= now)
            .ExecuteUpdateAsync(s => s
                .SetProperty(x => x.Owner, owner)
                .SetProperty(x => x.LockedUntil, until)
                .SetProperty(x => x.UpdatedAt, now), ct);
        if (updated == 1) return owner;

        var exists = await _db.BackgroundTaskLeases.AnyAsync(x => x.Key == key, ct);
        if (exists) return null;

        var lease = new BackgroundTaskLease { Key = key, Owner = owner, LockedUntil = until };
        _db.BackgroundTaskLeases.Add(lease);
        try
        {
            await _db.SaveChangesAsync(ct);
            return owner;
        }
        catch (DbUpdateException)
        {
            var entry = _db.ChangeTracker.Entries<BackgroundTaskLease>()
                .FirstOrDefault(e => ReferenceEquals(e.Entity, lease));
            if (entry is not null) entry.State = EntityState.Detached;
            return null;
        }
    }

    public async Task ReleaseAsync(string key, string owner, CancellationToken ct = default)
    {
        var now = DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc).AddSeconds(-1);
        await _db.BackgroundTaskLeases
            .Where(x => x.Key == key && x.Owner == owner)
            .ExecuteUpdateAsync(s => s
                .SetProperty(x => x.LockedUntil, now)
                .SetProperty(x => x.UpdatedAt, now), ct);
    }
}
