using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class PrizeRedemptionRecConfiguration : IEntityTypeConfiguration<PrizeRedemptionRec>
{
    public void Configure(EntityTypeBuilder<PrizeRedemptionRec> e)
    {
        e.Property(x => x.PrizeId).HasMaxLength(64); e.Property(x => x.PrizeNameAr).HasMaxLength(200); e.Property(x => x.PrizeNameEn).HasMaxLength(200); e.Property(x => x.Status).HasMaxLength(10); e.Property(x => x.Note).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.Status }); e.HasIndex(x => x.SpinId);
    }
}
