using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class WheelAuditRecConfiguration : IEntityTypeConfiguration<WheelAuditRec>
{
    public void Configure(EntityTypeBuilder<WheelAuditRec> e)
    {
        e.Property(x => x.Action).HasMaxLength(60); e.Property(x => x.Target).HasMaxLength(100); e.Property(x => x.Detail).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.CreatedAt });
    }
}
