using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class PointsTransactionConfiguration : IEntityTypeConfiguration<PointsTransaction>
{
    public void Configure(EntityTypeBuilder<PointsTransaction> e)
    {
        e.Property(x => x.Reason).HasMaxLength(300); e.Property(x => x.ReasonEn).HasMaxLength(300); e.Property(x => x.SourceType).HasMaxLength(24);
        e.Property(x => x.IdempotencyKey).HasMaxLength(200).HasDefaultValue("");
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => x.IdempotencyKey).IsUnique().HasFilter("[IdempotencyKey] <> ''");
        e.HasIndex(x => new { x.FamilyId, x.StudentId, x.CreatedAt });
        e.HasIndex(x => new { x.StudentId, x.CreatedAt });
        e.HasIndex(x => new { x.FamilyId, x.CreatedAt });
        e.HasIndex(x => new { x.SourceType, x.SourceId });
        e.HasIndex(x => x.SourceId).IsUnique().HasFilter("[SourceType] = 'registration_bonus' AND [SourceId] IS NOT NULL");
    }
}
