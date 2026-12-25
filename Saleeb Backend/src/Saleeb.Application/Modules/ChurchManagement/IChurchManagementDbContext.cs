using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.ChurchManagement;

/// <summary>Narrow persistence surface for the ChurchManagement module, implemented by the shared AppDbContext.</summary>
public interface IChurchManagementDbContext
{
    DbSet<AuditLog> AuditLogs { get; }
    DbSet<ChurchClass> ChurchClasses { get; }
    DbSet<ClassServant> ClassServants { get; }
    DbSet<Family> Families { get; }
    DbSet<Grade> Grades { get; }
    DbSet<Guardian> Guardians { get; }
    DbSet<Servant> Servants { get; }
    DbSet<StudentClassEnrollment> StudentClassEnrollments { get; }
    DbSet<StudentFamilyAssignment> StudentFamilyAssignments { get; }
    DbSet<StudentGuardian> StudentGuardians { get; }
    DbSet<StudentPrivateInformation> StudentPrivateInfos { get; }
    DbSet<StudentServantAssignment> StudentServantAssignments { get; }
    DbSet<Student> Students { get; }
    DbSet<User> Users { get; }
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
