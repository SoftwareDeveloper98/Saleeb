using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class LegacyChallengeProgressConfiguration : IEntityTypeConfiguration<LegacyChallengeProgress>
{
    public void Configure(EntityTypeBuilder<LegacyChallengeProgress> e)
    {
        e.HasOne<Challenge>().WithMany().HasForeignKey(x => x.ChallengeId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.ChallengeId, x.StudentId }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
