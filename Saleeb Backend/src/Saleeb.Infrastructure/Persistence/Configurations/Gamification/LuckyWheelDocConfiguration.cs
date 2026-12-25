using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class LuckyWheelDocConfiguration : IEntityTypeConfiguration<LuckyWheelDoc>
{
    public void Configure(EntityTypeBuilder<LuckyWheelDoc> e)
    {
        e.Property(x => x.Version).IsConcurrencyToken(); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Published });
    }
}
