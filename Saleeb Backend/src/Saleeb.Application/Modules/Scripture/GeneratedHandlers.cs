using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features.Scripture;
using Microsoft.Extensions.Options;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;
using Saleeb.Application.Modules.Scripture;

namespace Saleeb.Application.Modules.Scripture;

public sealed record AgpeyaHoursRequest : IRequest<IReadOnlyList<AgpeyaHourDto>>;
public sealed class AgpeyaHoursHandler(AgpeyaService ops) : IRequestHandler<AgpeyaHoursRequest, IReadOnlyList<AgpeyaHourDto>>
{
    public Task<IReadOnlyList<AgpeyaHourDto>> Handle(AgpeyaHoursRequest request, CancellationToken ct) => Task.FromResult(ops.Hours());
}

public sealed record AgpeyaPrayerRequest(string hourId) : IRequest<AgpeyaPrayerDto?>;
public sealed class AgpeyaPrayerHandler(AgpeyaService ops) : IRequestHandler<AgpeyaPrayerRequest, AgpeyaPrayerDto?>
{
    public Task<AgpeyaPrayerDto?> Handle(AgpeyaPrayerRequest request, CancellationToken ct) => Task.FromResult(ops.Prayer(request.hourId));
}

public sealed record BibleBooksRequest(string edition) : IRequest<IReadOnlyList<BibleBookDto>>;
public sealed class BibleBooksHandler(BibleOperations ops) : IRequestHandler<BibleBooksRequest, IReadOnlyList<BibleBookDto>>
{
    public Task<IReadOnlyList<BibleBookDto>> Handle(BibleBooksRequest request, CancellationToken ct) => ops.Books(request.edition, ct);
}

public sealed record BibleChaptersRequest(string edition, string book) : IRequest<IReadOnlyList<int>>;
public sealed class BibleChaptersHandler(BibleOperations ops) : IRequestHandler<BibleChaptersRequest, IReadOnlyList<int>>
{
    public Task<IReadOnlyList<int>> Handle(BibleChaptersRequest request, CancellationToken ct) => ops.Chapters(request.edition, request.book, ct);
}

public sealed record BibleChapterByEditionRequest(string edition, string book, int number) : IRequest<BibleChapterDto?>;
public sealed class BibleChapterByEditionHandler(BibleOperations ops) : IRequestHandler<BibleChapterByEditionRequest, BibleChapterDto?>
{
    public Task<BibleChapterDto?> Handle(BibleChapterByEditionRequest request, CancellationToken ct) => ops.ChapterByEdition(request.edition, request.book, request.number, ct);
}

public sealed record BibleEnsureCanImportAsyncRequest : IRequest<bool>;
public sealed class BibleEnsureCanImportAsyncHandler(BibleOperations ops) : IRequestHandler<BibleEnsureCanImportAsyncRequest, bool>
{
    public async Task<bool> Handle(BibleEnsureCanImportAsyncRequest request, CancellationToken ct) { await ops.EnsureCanImportAsync(ct); return true; }
}

public sealed record BibleImportRequest(BibleChapterInput input) : IRequest<bool>;
public sealed class BibleImportHandler(BibleOperations ops) : IRequestHandler<BibleImportRequest, bool>
{
    public async Task<bool> Handle(BibleImportRequest request, CancellationToken ct) { await ops.Import(request.input, ct); return true; }
}

public sealed record BibleHomeRequest(Guid userId) : IRequest<BibleHomeDto>;
public sealed class BibleHomeHandler(BibleOperations ops) : IRequestHandler<BibleHomeRequest, BibleHomeDto>
{
    public Task<BibleHomeDto> Handle(BibleHomeRequest request, CancellationToken ct) => ops.Home(request.userId, ct);
}

public sealed record BibleChapterRequest(ChapterRequest input) : IRequest<BibleChapterResponse>;
public sealed class BibleChapterHandler(BibleOperations ops) : IRequestHandler<BibleChapterRequest, BibleChapterResponse>
{
    public Task<BibleChapterResponse> Handle(BibleChapterRequest request, CancellationToken ct) => ops.Chapter(request.input, ct);
}

public sealed record BibleSearchRequest(string? query, int? page) : IRequest<IReadOnlyList<BibleSearchHit>>;
public sealed class BibleSearchHandler(BibleOperations ops) : IRequestHandler<BibleSearchRequest, IReadOnlyList<BibleSearchHit>>
{
    public Task<IReadOnlyList<BibleSearchHit>> Handle(BibleSearchRequest request, CancellationToken ct) => ops.Search(request.query, request.page, ct);
}

public sealed record BibleBookmarksRequest(Guid userId) : IRequest<IReadOnlyList<BibleBookmarkDto>>;
public sealed class BibleBookmarksHandler(BibleOperations ops) : IRequestHandler<BibleBookmarksRequest, IReadOnlyList<BibleBookmarkDto>>
{
    public Task<IReadOnlyList<BibleBookmarkDto>> Handle(BibleBookmarksRequest request, CancellationToken ct) => ops.Bookmarks(request.userId, ct);
}

public sealed record BibleIsBookmarkedRequest(Guid userId, string? bookCode, int chapter, int verse) : IRequest<bool>;
public sealed class BibleIsBookmarkedHandler(BibleOperations ops) : IRequestHandler<BibleIsBookmarkedRequest, bool>
{
    public Task<bool> Handle(BibleIsBookmarkedRequest request, CancellationToken ct) => ops.IsBookmarked(request.userId, request.bookCode, request.chapter, request.verse, ct);
}

public sealed record BibleToggleBookmarkRequest(Guid userId, BookmarkInput input) : IRequest<bool>;
public sealed class BibleToggleBookmarkHandler(BibleOperations ops) : IRequestHandler<BibleToggleBookmarkRequest, bool>
{
    public async Task<bool> Handle(BibleToggleBookmarkRequest request, CancellationToken ct) { await ops.ToggleBookmark(request.userId, request.input, ct); return true; }
}

public sealed record BibleMarkReadRequest(Guid userId, ChapterRequest input) : IRequest<bool>;
public sealed class BibleMarkReadHandler(BibleOperations ops) : IRequestHandler<BibleMarkReadRequest, bool>
{
    public async Task<bool> Handle(BibleMarkReadRequest request, CancellationToken ct) { await ops.MarkRead(request.userId, request.input, ct); return true; }
}
