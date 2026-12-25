using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Scripture;

public sealed class BibleVerseConfiguration : IEntityTypeConfiguration<BibleVerse>
{
    public void Configure(EntityTypeBuilder<BibleVerse> e)
    {
        e.Property(x => x.Text).HasMaxLength(4000).IsRequired();
        e.HasOne<BibleChapter>().WithMany(c => c.Verses).HasForeignKey(x => x.ChapterId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.ChapterId, x.Number }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
