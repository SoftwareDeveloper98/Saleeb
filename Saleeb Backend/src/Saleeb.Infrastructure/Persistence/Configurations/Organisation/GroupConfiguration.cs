using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class GroupConfiguration : IEntityTypeConfiguration<Group>
{
    public void Configure(EntityTypeBuilder<Group> e)
    {
        e.Property(x => x.Status).HasMaxLength(20).HasDefaultValue("active");
        e.Property(x => x.Name).HasMaxLength(200).IsRequired();
        e.Property(x => x.NameEn).HasMaxLength(200);
        e.HasOne<Stage>().WithMany().HasForeignKey(x => x.StageId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.FamilyId, x.StageId });
    }
}
