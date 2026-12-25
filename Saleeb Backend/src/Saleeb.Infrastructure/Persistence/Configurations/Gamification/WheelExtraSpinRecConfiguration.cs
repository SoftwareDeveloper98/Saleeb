using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class WheelExtraSpinRecConfiguration : IEntityTypeConfiguration<WheelExtraSpinRec>
{
    public void Configure(EntityTypeBuilder<WheelExtraSpinRec> e)
    {
        e.Property(x => x.IdemKey).HasMaxLength(100); e.Property(x => x.Status).HasMaxLength(10); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.IdemKey }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => new { x.UserId, x.WheelId, x.Status });
    }
}
