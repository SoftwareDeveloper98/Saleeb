using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class StudentPrivateInformationConfiguration : IEntityTypeConfiguration<StudentPrivateInformation>
{
    public void Configure(EntityTypeBuilder<StudentPrivateInformation> e)
    {
        e.ToTable("StudentPrivateInformation");
        e.Property(x => x.Address).HasMaxLength(350);
        e.Property(x => x.ConfessionFatherName).HasMaxLength(200);
        e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => x.StudentId).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
