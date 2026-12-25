using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Seasons;

/// <summary>Narrow persistence surface for the Seasons module, implemented by the shared AppDbContext.</summary>
public interface ISeasonsDbContext
{
    DbSet<AppSetting> AppSettings { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
