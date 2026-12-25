using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Notifications;

public sealed class PushOutboxMessageConfiguration : IEntityTypeConfiguration<PushOutboxMessage>
{
    public void Configure(EntityTypeBuilder<PushOutboxMessage> e)
    {
        e.Property(x => x.Title).HasMaxLength(200);
        e.Property(x => x.TitleEn).HasMaxLength(200);
        e.Property(x => x.Link).HasMaxLength(300);
        e.Property(x => x.Status).HasMaxLength(16).HasDefaultValue("pending");
        e.Property(x => x.LockOwner).HasMaxLength(64);
        e.Property(x => x.LastError).HasMaxLength(64);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        e.HasIndex(x => new { x.Status, x.NextAttemptAt });
        e.HasIndex(x => x.UserId);
    }
}
