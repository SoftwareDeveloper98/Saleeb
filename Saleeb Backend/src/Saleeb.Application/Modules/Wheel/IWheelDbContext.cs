using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Wheel;

/// <summary>Narrow persistence surface for the Wheel module, implemented by the shared AppDbContext.</summary>
public interface IWheelDbContext
{
    DbSet<AppSetting> AppSettings { get; }
    DbSet<Family> Families { get; }
    DbSet<LuckyWheelDoc> LuckyWheels { get; }
    DbSet<FamilyWheelCfg> FamilyWheelCfgs { get; }
    DbSet<WheelSpinRec> WheelSpins { get; }
    DbSet<WheelExtraSpinRec> WheelExtraSpins { get; }
    DbSet<PrizeRedemptionRec> PrizeRedemptions { get; }
    DbSet<WheelAuditRec> WheelAudits { get; }
    DbSet<ContentItem> ContentItems { get; }
    DbSet<Group> Groups { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
