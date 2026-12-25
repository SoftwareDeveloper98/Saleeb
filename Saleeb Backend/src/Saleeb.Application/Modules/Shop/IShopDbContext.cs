using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Shop;

/// <summary>Narrow persistence surface for the Shop module, implemented by the shared AppDbContext.</summary>
public interface IShopDbContext
{
    DbSet<ShopCategory> ShopCategories { get; }
    DbSet<ShopProduct> ShopProducts { get; }
    DbSet<ShopOffer> ShopOffers { get; }
    DbSet<ShopOrder> ShopOrders { get; }
    DbSet<CurrencyTransaction> CurrencyTransactions { get; }
    DbSet<ContentSetting> ContentSettings { get; }
    DbSet<ContentItem> ContentItems { get; }
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<User> Users { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Group> Groups { get; }
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
