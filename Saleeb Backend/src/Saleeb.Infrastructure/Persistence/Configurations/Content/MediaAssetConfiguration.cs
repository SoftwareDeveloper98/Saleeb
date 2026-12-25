using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class MediaAssetConfiguration : IEntityTypeConfiguration<MediaAsset>
{
    public void Configure(EntityTypeBuilder<MediaAsset> e)
    {
        e.Property(x => x.FileName).HasMaxLength(260); e.Property(x => x.StoredName).HasMaxLength(100); e.Property(x => x.ContentType).HasMaxLength(100); e.Property(x => x.Kind).HasMaxLength(10); e.HasIndex(x => x.OwnerId);
    }
}
