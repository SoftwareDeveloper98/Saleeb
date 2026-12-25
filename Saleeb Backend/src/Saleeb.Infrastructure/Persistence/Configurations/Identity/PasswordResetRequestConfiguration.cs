using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Identity;

public sealed class PasswordResetRequestConfiguration : IEntityTypeConfiguration<PasswordResetRequest>
{
    public void Configure(EntityTypeBuilder<PasswordResetRequest> e)
    {
        e.Property(x => x.Status).HasMaxLength(12); e.Property(x => x.IdentifierType).HasMaxLength(12); e.Property(x => x.Resolution).HasMaxLength(24); e.HasIndex(x => new { x.TargetUserId, x.Status }); e.HasIndex(x => new { x.FamilyId, x.Status });
    }
}
