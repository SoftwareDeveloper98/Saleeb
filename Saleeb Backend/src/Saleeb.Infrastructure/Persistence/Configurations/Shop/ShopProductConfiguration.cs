using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Shop;

public sealed class ShopProductConfiguration : IEntityTypeConfiguration<ShopProduct>
{
    public void Configure(EntityTypeBuilder<ShopProduct> e)
    {
        e.Property(x => x.NameAr).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Image).HasMaxLength(500); e.Property(x => x.Status).HasMaxLength(16);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<ShopCategory>().WithMany().HasForeignKey(x => x.CategoryId).OnDelete(DeleteBehavior.Restrict);
        e.Property(x => x.RowVersion).IsRowVersion();
        e.HasIndex(x => new { x.FamilyId, x.Status });
        e.ToTable(t => t.HasCheckConstraint("CK_ShopProducts_Stock", "[Stock] >= 0"));
        e.ToTable(t => t.HasCheckConstraint("CK_ShopProducts_Price", "[Price] >= 0"));
    }
}
