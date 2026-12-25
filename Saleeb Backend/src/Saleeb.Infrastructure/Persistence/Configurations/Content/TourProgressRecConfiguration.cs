using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class TourProgressRecConfiguration : IEntityTypeConfiguration<TourProgressRec>
{
    public void Configure(EntityTypeBuilder<TourProgressRec> e)
    {
        e.Property(x => x.CampaignId).HasMaxLength(100); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.FamilyId, x.CampaignId }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => new { x.FamilyId, x.CampaignId });
    }
}
