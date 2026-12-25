using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class StudentGuardianConfiguration : IEntityTypeConfiguration<StudentGuardian>
{
    public void Configure(EntityTypeBuilder<StudentGuardian> e)
    {
        e.Property(x => x.Relationship).HasMaxLength(10).IsRequired();
        e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Guardian>().WithMany().HasForeignKey(x => x.GuardianId).OnDelete(DeleteBehavior.Restrict);
        e.ToTable(t => t.HasCheckConstraint("CK_StudentGuardians_Relationship", "[Relationship] IN ('Father','Mother')"));
        e.HasIndex(x => new { x.StudentId, x.Relationship }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => new { x.StudentId, x.GuardianId }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => x.GuardianId);
    }
}
