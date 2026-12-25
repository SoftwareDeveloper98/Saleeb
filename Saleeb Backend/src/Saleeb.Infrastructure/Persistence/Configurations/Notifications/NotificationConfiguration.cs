using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Notifications;

public sealed class NotificationConfiguration : IEntityTypeConfiguration<Notification>
{
    public void Configure(EntityTypeBuilder<Notification> e)
    {
        e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.Type).HasMaxLength(32); e.Property(x => x.Link).HasMaxLength(300); e.Property(x => x.DeduplicationKey).HasMaxLength(160); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade); e.HasIndex(x => new { x.UserId, x.CreatedAt }); e.HasIndex(x => new { x.UserId, x.CreatedAt }, "IX_Notifications_UserId_CreatedAt_Unread").HasFilter("[ReadAt] IS NULL"); e.HasIndex(x => new { x.UserId, x.DeduplicationKey }).IsUnique().HasFilter("[DeduplicationKey] IS NOT NULL");
    }
}
