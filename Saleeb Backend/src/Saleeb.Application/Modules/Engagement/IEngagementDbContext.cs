using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Engagement;

/// <summary>Narrow persistence surface for the Engagement module, implemented by the shared AppDbContext.</summary>
public interface IEngagementDbContext
{
    DbSet<Achievement> Achievements { get; }
    DbSet<Challenge> Challenges { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<GamiExtra> GamiExtras { get; }
    DbSet<GamiTarget> GamiTargets { get; }
    DbSet<LegacyChallengeProgress> LegacyChallengeProgresses { get; }
    DbSet<LegacySpin> LegacySpins { get; }
    DbSet<ShopOffer> ShopOffers { get; }
    DbSet<ShopOrder> ShopOrders { get; }
    DbSet<ShopProduct> ShopProducts { get; }
    DbSet<StudentAchievement> StudentAchievements { get; }
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
