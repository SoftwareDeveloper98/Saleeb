using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class StudentClassEnrollmentConfiguration : IEntityTypeConfiguration<StudentClassEnrollment>
{
    public void Configure(EntityTypeBuilder<StudentClassEnrollment> e)
    {
        e.HasOne<ChurchClass>().WithMany().HasForeignKey(x => x.ClassId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.ToTable(t => t.HasCheckConstraint("CK_StudentClassEnrollments_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
        e.HasIndex(x => new { x.StudentId, x.ClassId }).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
        e.HasIndex(x => new { x.StudentId, x.ClassId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => x.ClassId);
        e.HasIndex(x => x.StudentId);
    }
}
