using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Organisation;

/// <summary>Narrow persistence surface for the Organisation module, implemented by the shared AppDbContext.</summary>
public interface IOrganisationDbContext
{
    DbSet<AttendancePolicy> AttendancePolicies { get; }
    DbSet<AttendanceRecord> AttendanceRecords { get; }
    DbSet<AttendanceSession> AttendanceSessions { get; }
    DbSet<AuditLog> AuditLogs { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<PointsTransaction> PointsTransactions { get; }
    DbSet<StageAssignment> StageAssignments { get; }
    DbSet<Stage> Stages { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
