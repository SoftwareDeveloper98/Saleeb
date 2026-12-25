using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class StudentFamilyAssignmentConfiguration : IEntityTypeConfiguration<StudentFamilyAssignment>
{
    public void Configure(EntityTypeBuilder<StudentFamilyAssignment> e)
    {
        e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.ToTable(t => t.HasCheckConstraint("CK_StudentFamilyAssignments_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
        e.HasIndex(x => x.StudentId).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
        e.HasIndex(x => new { x.StudentId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => x.FamilyId);
    }
}
