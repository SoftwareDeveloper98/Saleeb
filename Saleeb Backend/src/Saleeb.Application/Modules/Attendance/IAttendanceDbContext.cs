using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Attendance;

/// <summary>Narrow persistence surface for the Attendance module, implemented by the shared AppDbContext.</summary>
public interface IAttendanceDbContext
{
    DbSet<AttendancePolicy> AttendancePolicies { get; }
    DbSet<AttendanceSession> AttendanceSessions { get; }
    DbSet<AttendanceRecord> AttendanceRecords { get; }
    DbSet<Group> Groups { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<User> Users { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
