using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Shop;

public sealed class ShopOfferConfiguration : IEntityTypeConfiguration<ShopOffer>
{
    public void Configure(EntityTypeBuilder<ShopOffer> e)
    {
        e.HasOne<ShopProduct>().WithMany().HasForeignKey(x => x.ProductId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.StartsAt, x.EndsAt }); e.Property(x => x.Stored).HasMaxLength(12); e.Property(x => x.TitleAr).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.DescAr).HasMaxLength(1000); e.Property(x => x.DescEn).HasMaxLength(1000); e.Property(x => x.Image).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.CategoryId }); e.ToTable(t => t.HasCheckConstraint("CK_ShopOffers_Discount", "[DiscountPercent] BETWEEN 0 AND 100"));
    }
}
