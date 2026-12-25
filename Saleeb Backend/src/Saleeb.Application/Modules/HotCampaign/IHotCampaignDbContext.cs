using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.HotCampaign;

/// <summary>Narrow persistence surface for the HotCampaign module, implemented by the shared AppDbContext.</summary>
public interface IHotCampaignDbContext
{
    DbSet<ContentItem> ContentItems { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<FamilyWheelCfg> FamilyWheelCfgs { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<HotEventRec> HotEvents { get; }
    DbSet<HotSentRec> HotSent { get; }
    DbSet<LuckyWheelDoc> LuckyWheels { get; }
    DbSet<Stage> Stages { get; }
    DbSet<User> Users { get; }
    DbSet<WheelSpinRec> WheelSpins { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
