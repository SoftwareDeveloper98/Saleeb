using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class GamiCategoryConfiguration : IEntityTypeConfiguration<GamiCategory>
{
    public void Configure(EntityTypeBuilder<GamiCategory> e)
    {
        e.Property(x => x.NameAr).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
    }
}
