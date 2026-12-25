using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class ContentShareConfiguration : IEntityTypeConfiguration<ContentShare>
{
    public void Configure(EntityTypeBuilder<ContentShare> e)
    {
        e.Property(x => x.Kind).HasMaxLength(20); e.HasIndex(x => new { x.Kind, x.ContentId }); e.HasIndex(x => x.ContentId);
    }
}
