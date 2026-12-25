using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;

namespace Saleeb.Application.Modules.Identity;

/// <summary>The narrow persistence surface used by the Identity and permissions module.</summary>
public interface IIdentityDbContext
{
    DbSet<User> Users { get; }
    DbSet<FootballTeam> FootballTeams { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<Stage> Stages { get; }
    DbSet<StageAssignment> StageAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<RefreshToken> RefreshTokens { get; }
    DbSet<PermissionGrant> PermissionGrants { get; }
    DbSet<AuditLog> AuditLogs { get; }
    DbSet<UserConsent> UserConsents { get; }
    DbSet<AppSetting> AppSettings { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
    DbSet<PasswordResetEvent> PasswordResetEvents { get; }
    DbSet<PasswordResetRequest> PasswordResetRequests { get; }
}
