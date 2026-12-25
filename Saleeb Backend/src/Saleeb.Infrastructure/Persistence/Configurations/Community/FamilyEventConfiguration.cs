using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class FamilyEventConfiguration : IEntityTypeConfiguration<FamilyEvent>
{
    public void Configure(EntityTypeBuilder<FamilyEvent> e)
    {
        e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.DescriptionEn).HasMaxLength(2000); e.Property(x => x.Location).HasMaxLength(300); e.Property(x => x.LocationEn).HasMaxLength(300); e.Property(x => x.Image).HasMaxLength(500); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.StartsAt });
    }
}
