using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class AboutEntryConfiguration : IEntityTypeConfiguration<AboutEntry>
{
    public void Configure(EntityTypeBuilder<AboutEntry> e)
    {
        e.Property(x => x.Key).HasMaxLength(100); e.HasIndex(x => x.Key).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
