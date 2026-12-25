using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Branding;

/// <summary>Narrow persistence surface for the Branding module, implemented by the shared AppDbContext.</summary>
public interface IBrandingDbContext
{
    DbSet<AboutEntry> AboutEntries { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
