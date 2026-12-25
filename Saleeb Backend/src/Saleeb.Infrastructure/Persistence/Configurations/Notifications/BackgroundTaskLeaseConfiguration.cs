using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Notifications;

public sealed class BackgroundTaskLeaseConfiguration : IEntityTypeConfiguration<BackgroundTaskLease>
{
    public void Configure(EntityTypeBuilder<BackgroundTaskLease> e)
    {
        e.Property(x => x.Key).HasMaxLength(100).IsRequired();
        e.Property(x => x.Owner).HasMaxLength(64);
        e.HasIndex(x => x.Key).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
