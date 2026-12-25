using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Scripture;

public sealed class BibleChapterConfiguration : IEntityTypeConfiguration<BibleChapter>
{
    public void Configure(EntityTypeBuilder<BibleChapter> e)
    {
        e.HasOne(x => x.Book).WithMany().HasForeignKey(x => x.BookId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.BookId, x.Number }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
