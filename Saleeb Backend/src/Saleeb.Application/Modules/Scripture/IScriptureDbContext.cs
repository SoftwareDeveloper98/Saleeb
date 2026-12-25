using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Scripture;

/// <summary>Narrow persistence surface for the Scripture module, implemented by the shared AppDbContext.</summary>
public interface IScriptureDbContext
{
    DbSet<BibleBook> BibleBooks { get; }
    DbSet<BibleChapter> BibleChapters { get; }
    DbSet<BibleVerse> BibleVerses { get; }
    DbSet<ReadingMark> ReadingMarks { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
