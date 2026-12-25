using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features.Scripture;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Scripture;

namespace Saleeb.Api.Features;

/// <summary>
/// Bible catalog, reading progress and bookmarks (merged from Backend 2).
/// The route shapes mirror Backend 2's <c>/api/v1/bible</c> endpoints; user identifiers are GUIDs like the rest of this API.
/// All endpoints require a signed-in account and reading endpoints only accept the caller's own user id.
/// </summary>
[ApiController, Route("api/v1/bible"), Authorize, Produces("application/json")]
public sealed class BibleController : ControllerBase
{
    private readonly IMessenger _m;

    public BibleController(IMessenger m) => _m = m;

    /// <summary>Books of the current edition, chapters the caller completed and the last chapter read.</summary>
    [HttpGet("home/{userId:guid}")]
    public async Task<BibleHomeDto> Home(Guid userId, CancellationToken ct) => await _m.Send(new BibleHomeRequest(userId), ct);

    /// <summary>One chapter of the current edition as an ordered list of verse texts. Returns 201 like Backend 2.</summary>
    [HttpPost("chapter")]
    public async Task<ActionResult<BibleChapterResponse>> Chapter([FromBody] ChapterRequest r, CancellationToken ct)
    {
        var chapter = await _m.Send(new BibleChapterRequest(r), ct);
        return StatusCode(StatusCodes.Status201Created, chapter);
    }

    /// <summary>Full-text verse search in the current edition (50 hits per page).</summary>
    [HttpGet("search")]
    public async Task<IReadOnlyList<BibleSearchHit>> Search([FromQuery] string? query, [FromQuery] int? page, CancellationToken ct) =>
        await _m.Send(new BibleSearchRequest(query, page), ct);

    /// <summary>The caller's bookmarked verses in the current edition. Kept as POST to match Backend 2.</summary>
    [HttpPost("bookmarks/{userId:guid}")]
    public async Task<ActionResult<IReadOnlyList<BibleBookmarkDto>>> Bookmarks(Guid userId, CancellationToken ct)
    {
        var bookmarks = await _m.Send(new BibleBookmarksRequest(userId), ct);
        return StatusCode(StatusCodes.Status201Created, bookmarks);
    }

    [HttpGet("is-bookmarked/{userId:guid}")]
    public async Task<bool> IsBookmarked(Guid userId, [FromQuery] string? bookCode, [FromQuery] int chapter, [FromQuery] int verse, CancellationToken ct) =>
        await _m.Send(new BibleIsBookmarkedRequest(userId, bookCode, chapter, verse), ct);

    /// <summary>Toggles a verse bookmark (a repeated toggle undoes the previous one).</summary>
    [HttpPut("toggle-bookmark/{userId:guid}")]
    public async Task<IActionResult> ToggleBookmark(Guid userId, [FromBody] BookmarkInput input, CancellationToken ct)
    {
        await _m.Send(new BibleToggleBookmarkRequest(userId, input), ct);
        return NoContent();
    }

    /// <summary>Marks a chapter as read (idempotent upsert of the completion mark).</summary>
    [HttpPut("mark-read/{userId:guid}")]
    public async Task<IActionResult> MarkRead(Guid userId, [FromBody] ChapterRequest input, CancellationToken ct)
    {
        await _m.Send(new BibleMarkReadRequest(userId, input), ct);
        return NoContent();
    }

    // ------------------------------------------------------------ edition catalog
    [HttpGet("{edition}/books")]
    public async Task<IReadOnlyList<BibleBookDto>> Books(string edition, CancellationToken ct) => await _m.Send(new BibleBooksRequest(edition), ct);

    [HttpGet("{edition}/books/{book}/chapters")]
    public async Task<IReadOnlyList<int>> Chapters(string edition, string book, CancellationToken ct) => await _m.Send(new BibleChaptersRequest(edition, book), ct);

    [HttpGet("{edition}/books/{book}/chapters/{number:int}")]
    public async Task<ActionResult<BibleChapterDto>> ChapterByEdition(string edition, string book, int number, CancellationToken ct)
    {
        var chapter = await _m.Send(new BibleChapterByEditionRequest(edition, book, number), ct);
        return chapter is null ? NotFound() : Ok(chapter);
    }

    /// <summary>
    /// Imports one approved chapter. Restricted to <c>Scripture:ImporterUserId</c> when configured, otherwise to administrators.
    /// </summary>
    [HttpPost("import/chapters")]
    public async Task<IActionResult> Import([FromBody] BibleChapterInput input, CancellationToken ct)
    {
        await _m.Send(new BibleEnsureCanImportAsyncRequest(), ct);
        await _m.Send(new BibleImportRequest(input), ct);
        return NoContent();
    }
}
