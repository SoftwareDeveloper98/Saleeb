using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class GamiExtraConfiguration : IEntityTypeConfiguration<GamiExtra>
{
    public void Configure(EntityTypeBuilder<GamiExtra> e)
    {
        e.Property(x => x.Kind).HasMaxLength(20); e.HasIndex(x => new { x.TargetId }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
