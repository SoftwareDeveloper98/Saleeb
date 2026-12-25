using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class FamilyConfiguration : IEntityTypeConfiguration<Family>
{
    public void Configure(EntityTypeBuilder<Family> e)
    {
        e.Property(x => x.Name).HasMaxLength(200).IsRequired(); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Tagline).HasMaxLength(300); e.Property(x => x.TaglineEn).HasMaxLength(300); e.Property(x => x.DescriptionEn).HasMaxLength(2000); e.Property(x => x.Logo).HasMaxLength(500);
        e.HasOne<Church>().WithMany().HasForeignKey(x => x.ChurchId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => x.Name);
    }
}
