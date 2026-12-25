using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class WheelSpinRecConfiguration : IEntityTypeConfiguration<WheelSpinRec>
{
    public void Configure(EntityTypeBuilder<WheelSpinRec> e)
    {
        e.Property(x => x.PrizeId).HasMaxLength(64); e.Property(x => x.PrizeNameAr).HasMaxLength(200); e.Property(x => x.PrizeNameEn).HasMaxLength(200); e.Property(x => x.Category).HasMaxLength(24); e.Property(x => x.SpinType).HasMaxLength(10); e.Property(x => x.IdemKey).HasMaxLength(100);
                   /* WheelId points at a wheel OR a hot campaign, so there is no FK */ e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
                   e.HasIndex(x => new { x.WheelId, x.UserId, x.At }); e.HasIndex(x => new { x.FamilyId, x.At }); e.HasIndex(x => new { x.UserId, x.IdemKey }).IsUnique().HasFilter("[IsDeleted] = 0 AND [IdemKey] IS NOT NULL");
    }
}
