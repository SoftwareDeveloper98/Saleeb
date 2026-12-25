using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Shop;

public sealed class ShopOrderConfiguration : IEntityTypeConfiguration<ShopOrder>
{
    public void Configure(EntityTypeBuilder<ShopOrder> e)
    {
        e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.IdempotencyKey).HasMaxLength(64).IsRequired(); e.Property(x => x.NoteEn).HasMaxLength(500);
        e.HasOne<ShopProduct>().WithMany().HasForeignKey(x => x.ProductId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.StudentId, x.IdempotencyKey }).IsUnique();
        e.HasIndex(x => new { x.FamilyId, x.Status, x.CreatedAt });
    }
}
