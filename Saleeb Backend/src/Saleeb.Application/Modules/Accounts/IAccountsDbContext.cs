using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Accounts;

/// <summary>Narrow persistence surface for the Accounts module, implemented by the shared AppDbContext.</summary>
public interface IAccountsDbContext
{
    DbSet<AuditLog> AuditLogs { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<RefreshToken> RefreshTokens { get; }
    DbSet<StageAssignment> StageAssignments { get; }
    DbSet<Stage> Stages { get; }
    DbSet<User> Users { get; }
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
