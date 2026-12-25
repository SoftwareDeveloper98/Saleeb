using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Points;

/// <summary>Narrow persistence surface for the Points module, implemented by the shared AppDbContext.</summary>
public interface IPointsDbContext
{
    DbSet<PointsTransaction> PointsTransactions { get; }
    DbSet<StudentAchievement> StudentAchievements { get; }
    DbSet<Achievement> Achievements { get; }
    DbSet<User> Users { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Competition> Competitions { get; }
    DbSet<Challenge> Challenges { get; }
    DbSet<ChallengeSubmission> ChallengeSubmissions { get; }
    DbSet<GamiCategory> GamiCategories { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
    DbSet<CurrencyTransaction> CurrencyTransactions { get; }
}
