using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class HotEventRecConfiguration : IEntityTypeConfiguration<HotEventRec>
{
    public void Configure(EntityTypeBuilder<HotEventRec> e)
    {
        e.Property(x => x.Event).HasMaxLength(20); e.HasIndex(x => new { x.CampaignId, x.Event });
    }
}
