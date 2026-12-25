using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Scripture;

public sealed class BibleBookConfiguration : IEntityTypeConfiguration<BibleBook>
{
    public void Configure(EntityTypeBuilder<BibleBook> e)
    {
        e.Property(x => x.Edition).HasMaxLength(64).IsRequired();
        e.Property(x => x.Code).HasMaxLength(16).IsRequired();
        e.Property(x => x.Name).HasMaxLength(120).IsRequired();
        e.HasIndex(x => new { x.Edition, x.Code }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
