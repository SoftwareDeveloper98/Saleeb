using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Gamification;

/// <summary>Narrow persistence surface for the Gamification module, implemented by the shared AppDbContext.</summary>
public interface IGamificationDbContext
{
    DbSet<Achievement> Achievements { get; }
    DbSet<ChallengeSubmission> ChallengeSubmissions { get; }
    DbSet<Challenge> Challenges { get; }
    DbSet<CompetitionEntry> CompetitionEntries { get; }
    DbSet<Competition> Competitions { get; }
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<GamiCategory> GamiCategories { get; }
    DbSet<GamiExtra> GamiExtras { get; }
    DbSet<GamiTarget> GamiTargets { get; }
    DbSet<PointsTransaction> PointsTransactions { get; }
    DbSet<StudentAchievement> StudentAchievements { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
