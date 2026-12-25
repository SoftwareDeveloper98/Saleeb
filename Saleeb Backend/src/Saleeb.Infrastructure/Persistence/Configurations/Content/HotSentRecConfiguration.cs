using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class HotSentRecConfiguration : IEntityTypeConfiguration<HotSentRec>
{
    public void Configure(EntityTypeBuilder<HotSentRec> e)
    {
        e.Property(x => x.Key).HasMaxLength(160); e.HasIndex(x => new { x.CampaignId, x.Key }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
