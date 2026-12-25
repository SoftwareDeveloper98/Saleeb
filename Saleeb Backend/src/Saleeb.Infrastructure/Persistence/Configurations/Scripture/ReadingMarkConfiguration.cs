using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Scripture;

public sealed class ReadingMarkConfiguration : IEntityTypeConfiguration<ReadingMark>
{
    public void Configure(EntityTypeBuilder<ReadingMark> e)
    {
        e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<BibleChapter>().WithMany().HasForeignKey(x => x.ChapterId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.UserId, x.ChapterId, x.Verse }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => new { x.UserId, x.MarkedAt });
    }
}
