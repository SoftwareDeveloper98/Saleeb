using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Identity;

public sealed class AuditLogConfiguration : IEntityTypeConfiguration<AuditLog>
{
    public void Configure(EntityTypeBuilder<AuditLog> e)
    {
        e.HasKey(x => x.Id); e.Property(x => x.Action).HasMaxLength(100); e.Property(x => x.Entity).HasMaxLength(100); e.Property(x => x.EntityId).HasMaxLength(64); e.HasIndex(x => x.At); e.HasIndex(x => new { x.Entity, x.EntityId }); e.HasIndex(x => new { x.Entity, x.At });
    }
}
