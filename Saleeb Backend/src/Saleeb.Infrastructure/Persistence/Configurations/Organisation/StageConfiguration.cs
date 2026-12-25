using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class StageConfiguration : IEntityTypeConfiguration<Stage>
{
    public void Configure(EntityTypeBuilder<Stage> e)
    {
        e.Property(x => x.Name).HasMaxLength(200).IsRequired(); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Status).HasMaxLength(20).HasDefaultValue("active"); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Order });
    }
}
