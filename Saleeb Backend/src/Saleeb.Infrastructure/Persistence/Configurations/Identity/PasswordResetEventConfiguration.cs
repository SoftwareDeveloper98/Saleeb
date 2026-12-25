using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Identity;

public sealed class PasswordResetEventConfiguration : IEntityTypeConfiguration<PasswordResetEvent>
{
    public void Configure(EntityTypeBuilder<PasswordResetEvent> e)
    {
        e.Property(x => x.Action).HasMaxLength(24); e.Property(x => x.Detail).HasMaxLength(1000); e.HasIndex(x => x.RequestId);
    }
}
