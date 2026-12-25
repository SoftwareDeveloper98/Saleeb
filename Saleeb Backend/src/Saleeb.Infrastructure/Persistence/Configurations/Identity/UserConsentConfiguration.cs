using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Identity;

public sealed class UserConsentConfiguration : IEntityTypeConfiguration<UserConsent>
{
    public void Configure(EntityTypeBuilder<UserConsent> e)
    {
        e.Property(x => x.DocumentKey).HasMaxLength(40); e.Property(x => x.Version).HasMaxLength(32); e.Property(x => x.Source).HasMaxLength(24); e.Property(x => x.GuardianName).HasMaxLength(200); e.Property(x => x.GuardianPhone).HasMaxLength(32); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.DocumentKey, x.Version }); e.HasIndex(x => new { x.DocumentKey, x.Version });
    }
}
