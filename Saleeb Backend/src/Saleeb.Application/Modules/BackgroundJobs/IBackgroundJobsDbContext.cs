using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.BackgroundJobs;

/// <summary>Narrow persistence surface for the BackgroundJobs module, implemented by the shared AppDbContext.</summary>
public interface IBackgroundJobsDbContext
{
    DbSet<BackgroundTaskLease> BackgroundTaskLeases { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
