using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class FamilyWheelCfgConfiguration : IEntityTypeConfiguration<FamilyWheelCfg>
{
    public void Configure(EntityTypeBuilder<FamilyWheelCfg> e)
    {
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => x.FamilyId).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
