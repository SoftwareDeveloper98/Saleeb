using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class GamiTargetConfiguration : IEntityTypeConfiguration<GamiTarget>
{
    public void Configure(EntityTypeBuilder<GamiTarget> e)
    {
        e.Property(x => x.Kind).HasMaxLength(20); e.HasIndex(x => new { x.TargetId, x.GroupId }); e.HasIndex(x => new { x.TargetId, x.StudentId });
    }
}
