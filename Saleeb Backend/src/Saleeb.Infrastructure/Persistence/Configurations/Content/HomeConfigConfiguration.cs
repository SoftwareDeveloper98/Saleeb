using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class HomeConfigConfiguration : IEntityTypeConfiguration<HomeConfig>
{
    public void Configure(EntityTypeBuilder<HomeConfig> e)
    {
        e.Property(x => x.Status).HasMaxLength(16); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Status }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
