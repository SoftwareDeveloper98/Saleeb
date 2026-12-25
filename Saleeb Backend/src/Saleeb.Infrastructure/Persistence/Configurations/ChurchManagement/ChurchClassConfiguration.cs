using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class ChurchClassConfiguration : IEntityTypeConfiguration<ChurchClass>
{
    public void Configure(EntityTypeBuilder<ChurchClass> e)
    {
        e.Property(x => x.Name).HasMaxLength(100).IsRequired();
        e.Property(x => x.Description).HasMaxLength(1000);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Grade>().WithMany().HasForeignKey(x => x.GradeId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.FamilyId, x.GradeId, x.Name }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => x.FamilyId);
        e.HasIndex(x => x.GradeId);
    }
}
