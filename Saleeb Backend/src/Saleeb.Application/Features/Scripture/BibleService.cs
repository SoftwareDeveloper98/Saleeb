using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Features.Scripture;

public interface IBibleService
{
    // Catalog & administration
    Task<IReadOnlyList<BibleBookDto>> Books(string edition, CancellationToken ct);
    Task<IReadOnlyList<int>> Chapters(string edition, string book, CancellationToken ct);
    Task<BibleChapterDto?> ChapterByEdition(string edition, string book, int number, CancellationToken ct);
    Task EnsureCanImportAsync(CancellationToken ct);
    Task Import(BibleChapterInput input, CancellationToken ct);

    // Reading (the userId must match the signed-in caller)
    Task<BibleHomeDto> Home(Guid userId, CancellationToken ct);
    Task<BibleChapterResponse> Chapter(ChapterRequest input, CancellationToken ct);
    Task<IReadOnlyList<BibleSearchHit>> Search(string? query, int? page, CancellationToken ct);
    Task<IReadOnlyList<BibleBookmarkDto>> Bookmarks(Guid userId, CancellationToken ct);
    Task<bool> IsBookmarked(Guid userId, string? bookCode, int chapter, int verse, CancellationToken ct);
    Task ToggleBookmark(Guid userId, BookmarkInput input, CancellationToken ct);
    Task MarkRead(Guid userId, ChapterRequest input, CancellationToken ct);
}

/// <summary>
/// Bible catalog, reading progress and bookmarks. Merged from Backend 2 where this logic lived in
/// minimal-API handlers; the use cases now live in the Application layer and are transport-neutral.
/// </summary>
public sealed class BibleService : IBibleService
{
    private const int SearchPageSize = 50;
    private readonly IAppDbContext _db;
    private readonly IAccessService _access;
    private readonly IClock _clock;
    private readonly ScriptureOptions _options;

    public BibleService(IAppDbContext db, IAccessService access, IClock clock, IOptions<ScriptureOptions> options)
    {
        _db = db;
        _access = access;
        _clock = clock;
        _options = options.Value;
    }

    // ------------------------------------------------------------ catalog
    public async Task<IReadOnlyList<BibleBookDto>> Books(string edition, CancellationToken ct)
    {
        var rows = await _db.BibleBooks.AsNoTracking().Where(x => x.Edition == edition).OrderBy(x => x.CreatedAt).ThenBy(x => x.Id)
            .Select(x => new BibleBookDto(x.Code, x.Name)).ToListAsync(ct);
        return rows;
    }

    public async Task<IReadOnlyList<int>> Chapters(string edition, string book, CancellationToken ct)
    {
        var code = NormalizeCode(book);
        return await (from chapter in _db.BibleChapters
                      join item in _db.BibleBooks on chapter.BookId equals item.Id
                      where item.Edition == edition && item.Code == code
                      orderby chapter.Number
                      select chapter.Number).ToListAsync(ct);
    }

    public async Task<BibleChapterDto?> ChapterByEdition(string edition, string book, int number, CancellationToken ct)
    {
        var code = NormalizeCode(book);
        var chapterId = await (from item in _db.BibleBooks
                               join row in _db.BibleChapters on item.Id equals row.BookId
                               where item.Edition == edition && item.Code == code && row.Number == number
                               select (Guid?)row.Id).SingleOrDefaultAsync(ct);
        if (chapterId is null) return null;
        var verses = await _db.BibleVerses.AsNoTracking().Where(x => x.ChapterId == chapterId.Value).OrderBy(x => x.Number)
            .Select(x => new BibleVerseInput(x.Number, x.Text)).ToListAsync(ct);
        return new BibleChapterDto(number, verses);
    }

    // ------------------------------------------------------------ import
    public async Task EnsureCanImportAsync(CancellationToken ct)
    {
        if (!string.IsNullOrWhiteSpace(_options.ImporterUserId))
        {
            if (!Guid.TryParse(_options.ImporterUserId, out var importer) || _access.UserId != importer)
                throw ApiException.Forbidden("Only the configured scripture importer may import chapters.");
            return;
        }
        if (_access.Role != Roles.Admin) throw ApiException.Forbidden("Only an administrator or the configured scripture importer may import chapters.");
        await Task.CompletedTask;
    }

    public async Task Import(BibleChapterInput input, CancellationToken ct)
    {
        if (input is null || !Valid(input.Edition, 64) || !Valid(input.BookCode, 16) || !Valid(input.BookName, 120)
            || input.Number is < 1 or > 200 || input.Verses is null || input.Verses.Count is < 1 or > 200
            || input.Verses.Any(verse => verse is null || verse.Number <= 0 || !Valid(verse.Text, 4000))
            || input.Verses.Select(x => x.Number).Distinct().Count() != input.Verses.Count)
            throw new ApiException(400, "validation", "Provide an edition, book, chapter and a list of uniquely numbered verses.");

        var edition = input.Edition.Trim();
        var code = NormalizeCode(input.BookCode);
        var name = input.BookName.Trim();

        var book = await _db.BibleBooks.SingleOrDefaultAsync(x => x.Edition == edition && x.Code == code, ct);
        if (book is not null && book.Name != name)
            throw new ApiException(400, "validation", "The book code already has a different name in this edition.");
        if (book is not null && await _db.BibleChapters.AnyAsync(x => x.BookId == book.Id && x.Number == input.Number, ct))
            throw ApiException.Conflict("This chapter has already been imported.", "chapter_exists");

        if (book is null)
        {
            book = new BibleBook { Edition = edition, Code = code, Name = name };
            _db.BibleBooks.Add(book);
        }
        // BaseEntity pre-assigns a GUID v7, so the chapter and verses can reference the new book in one round-trip;
        // EF Core orders the INSERT statements by foreign key.
        var chapter = new BibleChapter { BookId = book.Id, Number = input.Number };
        _db.BibleChapters.Add(chapter);
        foreach (var verse in input.Verses.OrderBy(v => v.Number))
            _db.BibleVerses.Add(new BibleVerse { ChapterId = chapter.Id, Number = verse.Number, Text = verse.Text.Trim() });
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            throw ApiException.Conflict("The chapter conflicts with an existing import.", "chapter_exists");
        }
    }

    // ------------------------------------------------------------ current edition reading
    public async Task<BibleHomeDto> Home(Guid userId, CancellationToken ct)
    {
        EnsureSelf(userId);
        var edition = await ResolveEditionAsync(ct);
        if (edition is null) return new BibleHomeDto(Array.Empty<BibleBookInfoDto>(), Array.Empty<string>(),
            new Dictionary<string, IReadOnlyList<int>>(), null);

        var counts = await (from book in _db.BibleBooks.AsNoTracking()
                            where book.Edition == edition
                            join chapter in _db.BibleChapters on book.Id equals chapter.BookId into bookChapters
                            orderby book.CreatedAt, book.Id
                            select new { Book = book, Count = bookChapters.Count() }).ToListAsync(ct);
        var books = counts.Select((row, index) => Describe(row.Book, row.Count, index + 1)).OrderBy(b => b.Order).ToList();

        var read = await (from mark in _db.ReadingMarks.AsNoTracking()
                          join chapter in _db.BibleChapters on mark.ChapterId equals chapter.Id
                          join book in _db.BibleBooks on chapter.BookId equals book.Id
                          where mark.UserId == userId && mark.Verse == 0 && book.Edition == edition
                          orderby mark.MarkedAt descending, mark.Id descending
                          select new VerseRef(book.Code, chapter.Number, 1)).ToListAsync(ct);
        var readChapters = read.GroupBy(r => r.BookCode)
            .ToDictionary(g => g.Key, g => (IReadOnlyList<int>)g.Select(r => r.Chapter).OrderBy(n => n).ToList());
        return new BibleHomeDto(books, books.Select(b => b.Code).ToList(), readChapters, read.FirstOrDefault());
    }

    public async Task<BibleChapterResponse> Chapter(ChapterRequest input, CancellationToken ct)
    {
        var edition = await ResolveEditionAsync(ct);
        if (edition is null || input is null) throw ApiException.NotFound("Chapter");
        var code = NormalizeCode(input.BookCode);
        var chapter = await _db.BibleChapters.AsNoTracking().Include(c => c.Book).Include(c => c.Verses)
            .SingleOrDefaultAsync(c => c.Book != null && c.Book.Edition == edition && c.Book.Code == code && c.Number == input.Chapter, ct);
        if (chapter?.Book is null) throw ApiException.NotFound("Chapter");
        var books = await _db.BibleBooks.AsNoTracking().Where(b => b.Edition == edition).OrderBy(b => b.CreatedAt).ThenBy(b => b.Id).ToListAsync(ct);
        var index = books.FindIndex(b => b.Id == chapter.BookId);
        var count = await _db.BibleChapters.CountAsync(c => c.BookId == chapter.BookId, ct);
        var info = Describe(chapter.Book, count, index < 0 ? 1 : index + 1);
        var verses = chapter.Verses.OrderBy(v => v.Number).Select(v => v.Text).ToList();
        return new BibleChapterResponse(info, input.Chapter, verses);
    }

    public async Task<IReadOnlyList<BibleSearchHit>> Search(string? query, int? page, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(query) || query.Length > 150 || page is < 1 or > 100000)
            throw new ApiException(400, "validation", "Provide a search query (up to 150 characters) and a valid page.");
        var term = query.Trim();
        var edition = await ResolveEditionAsync(ct);
        if (edition is null) return Array.Empty<BibleSearchHit>();
        var hits = await (from verse in _db.BibleVerses.AsNoTracking()
                          join chapter in _db.BibleChapters on verse.ChapterId equals chapter.Id
                          join book in _db.BibleBooks on chapter.BookId equals book.Id
                          where book.Edition == edition && verse.Text.Contains(term)
                          orderby book.CreatedAt, book.Id, chapter.Number, verse.Number
                          select new BibleSearchHit(new VerseRef(book.Code, chapter.Number, verse.Number), verse.Text))
            .Skip(((page ?? 1) - 1) * SearchPageSize).Take(SearchPageSize).ToListAsync(ct);
        return hits;
    }

    public async Task<IReadOnlyList<BibleBookmarkDto>> Bookmarks(Guid userId, CancellationToken ct)
    {
        EnsureSelf(userId);
        var edition = await ResolveEditionAsync(ct);
        if (edition is null) return Array.Empty<BibleBookmarkDto>();
        return await (from mark in _db.ReadingMarks.AsNoTracking()
                      join chapter in _db.BibleChapters on mark.ChapterId equals chapter.Id
                      join verse in _db.BibleVerses on new { mark.ChapterId, Number = mark.Verse } equals new { verse.ChapterId, verse.Number }
                      join book in _db.BibleBooks on chapter.BookId equals book.Id
                      where mark.UserId == userId && mark.Verse > 0 && book.Edition == edition
                      orderby mark.MarkedAt descending, mark.Id descending
                      select new BibleBookmarkDto(new VerseRef(book.Code, chapter.Number, verse.Number), verse.Text, mark.MarkedAt))
            .ToListAsync(ct);
    }

    public async Task<bool> IsBookmarked(Guid userId, string? bookCode, int chapter, int verse, CancellationToken ct)
    {
        EnsureSelf(userId);
        if (!Valid(bookCode, 16) || chapter < 1 || verse < 1)
            throw new ApiException(400, "validation", "Provide bookCode, chapter and verse.");
        var chapterId = await FindChapterAsync(bookCode!, chapter, verse, ct);
        if (chapterId is null) throw ApiException.NotFound("Verse");
        return await _db.ReadingMarks.AnyAsync(m => m.ChapterId == chapterId.Value && m.Verse == verse && m.UserId == userId, ct);
    }

    public async Task ToggleBookmark(Guid userId, BookmarkInput input, CancellationToken ct)
    {
        EnsureSelf(userId);
        var reference = input?.Ref;
        if (reference is null || !Valid(reference.BookCode, 16) || reference.Chapter < 1 || reference.Verse < 1)
            throw new ApiException(400, "validation", "Provide a verse reference (bookCode, chapter, verse).");
        var chapterId = await FindChapterAsync(reference.BookCode, reference.Chapter, reference.Verse, ct);
        if (chapterId is null) throw ApiException.NotFound("Verse");

        var mark = await _db.ReadingMarks.SingleOrDefaultAsync(m => m.ChapterId == chapterId.Value && m.Verse == reference.Verse && m.UserId == userId, ct);
        if (mark is null)
            _db.ReadingMarks.Add(new ReadingMark { ChapterId = chapterId.Value, Verse = reference.Verse, UserId = userId, MarkedAt = _clock.UtcNow });
        else
            _db.ReadingMarks.Remove(mark);
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateConcurrencyException)
        {
            throw ApiException.Conflict("The bookmark was changed by another request. Reload and try again.");
        }
        catch (DbUpdateException)
        {
            // A concurrent request inserted the same bookmark: the unique index reports a conflict.
            throw ApiException.Conflict("The bookmark was changed by another request. Reload and try again.");
        }
    }

    public async Task MarkRead(Guid userId, ChapterRequest input, CancellationToken ct)
    {
        EnsureSelf(userId);
        if (input is null || !Valid(input.BookCode, 16) || input.Chapter < 1)
            throw new ApiException(400, "validation", "Provide bookCode and chapter.");
        var chapterId = await FindChapterAsync(input.BookCode, input.Chapter, 0, ct);
        if (chapterId is null) throw ApiException.NotFound("Chapter");

        var mark = await _db.ReadingMarks.SingleOrDefaultAsync(m => m.ChapterId == chapterId.Value && m.Verse == 0 && m.UserId == userId, ct);
        if (mark is null)
            _db.ReadingMarks.Add(new ReadingMark { ChapterId = chapterId.Value, Verse = 0, UserId = userId, MarkedAt = _clock.UtcNow });
        else
            mark.MarkedAt = _clock.UtcNow;
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            throw ApiException.Conflict("The reading progress was changed by another request. Reload and try again.");
        }
    }

    // ------------------------------------------------------------ helpers
    private void EnsureSelf(Guid userId)
    {
        if (_access.UserId != userId) throw ApiException.Forbidden("You may only access your own reading progress.");
    }

    private async Task<string?> ResolveEditionAsync(CancellationToken ct)
    {
        if (!string.IsNullOrWhiteSpace(_options.DefaultEdition)) return _options.DefaultEdition.Trim();
        return await _db.BibleBooks.AsNoTracking().OrderBy(b => b.CreatedAt).ThenBy(b => b.Id).Select(b => b.Edition).FirstOrDefaultAsync(ct);
    }

    private async Task<Guid?> FindChapterAsync(string bookCode, int chapter, int verse, CancellationToken ct)
    {
        var edition = await ResolveEditionAsync(ct);
        if (edition is null) return null;
        var code = NormalizeCode(bookCode);
        return await (from item in _db.BibleBooks
                      join row in _db.BibleChapters on item.Id equals row.BookId
                      where item.Edition == edition && item.Code == code && row.Number == chapter
                            && (verse == 0 || _db.BibleVerses.Any(v => v.ChapterId == row.Id && v.Number == verse))
                      select (Guid?)row.Id).SingleOrDefaultAsync(ct);
    }

    private BibleBookInfoDto Describe(BibleBook book, int chapterCount, int fallbackOrder)
    {
        var meta = _options.Books.FirstOrDefault(x => x.Key.Equals(book.Code, StringComparison.OrdinalIgnoreCase)).Value;
        return new BibleBookInfoDto(book.Code, meta?.NameAr ?? book.Name, meta?.NameEn ?? book.Name, chapterCount,
            meta?.IsOldTestament, meta?.Order ?? fallbackOrder);
    }

    private static string NormalizeCode(string? code) => (code ?? "").Trim().ToUpperInvariant();

    private static bool Valid(string? value, int max) => !string.IsNullOrWhiteSpace(value) && value.Length <= max;
}
