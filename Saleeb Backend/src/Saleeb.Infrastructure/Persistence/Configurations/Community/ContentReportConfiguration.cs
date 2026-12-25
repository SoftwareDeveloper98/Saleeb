using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class ContentReportConfiguration : IEntityTypeConfiguration<ContentReport>
{
    public void Configure(EntityTypeBuilder<ContentReport> e)
    {
        e.Property(x => x.MediaUrl).HasMaxLength(500);

        e.Property(x => x.TargetType).HasMaxLength(16); e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.Reason).HasMaxLength(500); e.Property(x => x.ReasonEn).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.Status });
    }
}
