using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class LegacySpinConfiguration : IEntityTypeConfiguration<LegacySpin>
{
    public void Configure(EntityTypeBuilder<LegacySpin> e)
    {
        e.Property(x => x.DayKey).HasMaxLength(16); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.StudentId, x.DayKey }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
