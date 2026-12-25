using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class StudentServantAssignmentConfiguration : IEntityTypeConfiguration<StudentServantAssignment>
{
    public void Configure(EntityTypeBuilder<StudentServantAssignment> e)
    {
        e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Servant>().WithMany().HasForeignKey(x => x.ServantId).OnDelete(DeleteBehavior.Restrict);
        e.ToTable(t => t.HasCheckConstraint("CK_StudentServantAssignments_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
        e.HasIndex(x => new { x.StudentId, x.ServantId }).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
        e.HasIndex(x => new { x.StudentId, x.ServantId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => x.ServantId);
    }
}
