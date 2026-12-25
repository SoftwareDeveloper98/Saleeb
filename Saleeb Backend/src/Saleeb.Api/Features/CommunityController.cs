using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Community;

namespace Saleeb.Api.Features;



/// <summary>Community feed: posts (text/photo/video), comments, likes, reports and moderation, student publishing grants.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/community"), Authorize, Produces("application/json")]
public sealed class CommunityController : ControllerBase
{
    private readonly IMessenger _m;

    public CommunityController(IMessenger m) => _m = m;


    /// <summary>Feed, pinned first then newest. kind=reel (or reels) returns photo/video posts newest-first for the Reels player; aroundId centers the first page on a reel for shared links. Other kind filters are text|photo|video. Hidden posts are visible only to their author and moderators.</summary>
    [HttpGet("posts"), ProducesResponseType(typeof(PagedResult<PostDto>), 200)]
    public async Task<PagedResult<PostDto>> Posts(Guid familyId, [FromQuery] PageQuery p, [FromQuery] string? kind, [FromQuery] Guid? authorId, [FromQuery] Guid? aroundId, CancellationToken ct) => await _m.Send(new CommunityPostsRequest(familyId, p, kind, authorId, aroundId), ct);


    /// <summary>One post (hidden posts only for their author and moderators).</summary>
    [HttpGet("posts/{id:guid}"), ProducesResponseType(typeof(PostDto), 200)]
    public async Task<PostDto> GetPost(Guid familyId, Guid id, CancellationToken ct) => await _m.Send(new CommunityGetPostRequest(familyId, id), ct);


    /// <summary>Creates a post. Text posts require community.create; photo/video posts (Reels) require community.reels_create for staff or the student's independent Reels publishing grant.</summary>
    [HttpPost("posts"), ProducesResponseType(typeof(PostDto), 201)]
    public async Task<IActionResult> Create(Guid familyId, PostWrite w, CancellationToken ct) => (await _m.Send(new CommunityCreateRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Edits a post: author with community.edit_own (students: always their own), or community.edit_any.</summary>
    [HttpPut("posts/{id:guid}"), ProducesResponseType(typeof(PostDto), 200)]
    public async Task<PostDto> Update(Guid familyId, Guid id, PostWrite w, CancellationToken ct) => await _m.Send(new CommunityUpdateRequest(familyId, id, w), ct);


    /// <summary>Deletes (soft) a post: author (community.delete_own; students own) or community.delete_any.</summary>
    [HttpDelete("posts/{id:guid}")]
    public async Task<IActionResult> Delete(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new CommunityDeleteRequest(familyId, id), ct)).ToActionResult();


    /// <summary>Pins/unpins (community.publish) or hides/unhides (community.manage_comments) a post. op = pin|unpin|hide|unhide.</summary>
    [HttpPost("posts/{id:guid}/{op:regex(^(pin|unpin|hide|unhide)$)}")]
    public async Task<IActionResult> Moderate(Guid familyId, Guid id, string op, CancellationToken ct) => (await _m.Send(new CommunityModerateRequest(familyId, id, op), ct)).ToActionResult();


    // ---- reactions
    /// <summary>Likes a post (idempotent).</summary>
    [HttpPut("posts/{id:guid}/like"), ProducesResponseType(typeof(ReactionState), 200)]
    public async Task<ReactionState> Like(Guid familyId, Guid id, CancellationToken ct) => await _m.Send(new CommunityLikeRequest(familyId, id), ct);


    /// <summary>Removes the caller's like (idempotent).</summary>
    [HttpDelete("posts/{id:guid}/like"), ProducesResponseType(typeof(ReactionState), 200)]
    public async Task<ReactionState> Unlike(Guid familyId, Guid id, CancellationToken ct) => await _m.Send(new CommunityUnlikeRequest(familyId, id), ct);


    // ---- comments
    /// <summary>Comments of a post, oldest first.</summary>
    [HttpGet("posts/{id:guid}/comments"), ProducesResponseType(typeof(PagedResult<CommentDto>), 200)]
    public async Task<PagedResult<CommentDto>> Comments(Guid familyId, Guid id, [FromQuery] PageQuery p, CancellationToken ct) => await _m.Send(new CommunityCommentsRequest(familyId, id, p), ct);


    /// <summary>Adds a comment (any family member). A reply's parent must belong to the same post.</summary>
    [HttpPost("posts/{id:guid}/comments"), ProducesResponseType(typeof(CommentDto), 201)]
    public async Task<IActionResult> Comment(Guid familyId, Guid id, CommentWrite w, CancellationToken ct) => (await _m.Send(new CommunityCommentRequest(familyId, id, w), ct)).ToActionResult();


    /// <summary>Deletes a comment: its author, or community.manage_comments.</summary>
    [HttpDelete("posts/{id:guid}/comments/{commentId:guid}")]
    public async Task<IActionResult> DeleteComment(Guid familyId, Guid id, Guid commentId, CancellationToken ct) => (await _m.Send(new CommunityDeleteCommentRequest(familyId, id, commentId), ct)).ToActionResult();


    // ---- reports
    /// <summary>Reports a post (any family member). One open report per user per post.</summary>
    [HttpPost("posts/{id:guid}/report"), ProducesResponseType(typeof(MessageDto), 201)]
    public async Task<IActionResult> Report(Guid familyId, Guid id, ReportWrite w, CancellationToken ct) => (await _m.Send(new ModerationReportRequest(familyId, "post", id, w.Reason, null, ct, w.ReasonEn), ct)).ToActionResult();


    /// <summary>Moderation queue (community.manage_comments). Filter: status (open|resolved|dismissed).</summary>
    [HttpGet("reports"), ProducesResponseType(typeof(PagedResult<ReportDto>), 200)]
    public async Task<PagedResult<ReportDto>> Reports(Guid familyId, [FromQuery] PageQuery p, [FromQuery] string? status, CancellationToken ct) => await _m.Send(new ModerationReportsRequest(familyId, p, status), ct);


    /// <summary>Resolves a report: action dismiss | hide (hides the post) | delete (deletes the post).</summary>
    [HttpPost("reports/{reportId:guid}/resolve"), ProducesResponseType(typeof(ReportDto), 200)]
    public async Task<ReportDto> Resolve(Guid familyId, Guid reportId, ResolveReport w, CancellationToken ct) => await _m.Send(new ModerationResolveRequest(familyId, reportId, w), ct);


    /// <summary>Reports a post, comment, profile or photo (any family member). One open report per user per target.</summary>
    [HttpPost("reports"), ProducesResponseType(typeof(MessageDto), 201)]
    public async Task<IActionResult> CreateReport(Guid familyId, ReportCreate w, CancellationToken ct) => (await _m.Send(new ModerationReportRequest(familyId, w.TargetType, w.TargetId, w.Reason, w.MediaUrl, ct, w.ReasonEn), ct)).ToActionResult();


    /// <summary>Adds a moderator note to a report (reports.add_notes).</summary>
    [HttpPost("reports/{reportId:guid}/notes"), ProducesResponseType(typeof(ReportDto), 200)]
    public async Task<ReportDto> AddNote(Guid familyId, Guid reportId, ReportNoteWrite w, CancellationToken ct) => await _m.Send(new ModerationAddNoteRequest(familyId, reportId, w.Text), ct);


    /// <summary>Moderation log: reviews, removals, warnings, notes (reports.view_history), newest first.</summary>
    [HttpGet("moderation-log"), ProducesResponseType(typeof(List<ModerationLogDto>), 200)]
    public async Task<List<ModerationLogDto>> ModerationLog(Guid familyId, CancellationToken ct) => await _m.Send(new ModerationHistoryRequest(familyId), ct);


    // ---- student publish grants
    /// <summary>Students allowed to publish in the community (community.students_community_create). Only students in the caller's scope.</summary>
    [HttpGet("publish-grants"), ProducesResponseType(typeof(List<PublishGrantDto>), 200)]
    public async Task<List<PublishGrantDto>> Grants(Guid familyId, CancellationToken ct) => await _m.Send(new CommunityGrantsRequest(familyId), ct);


    /// <summary>Allows a student (in scope) to publish.</summary>
    [HttpPut("publish-grants"), ProducesResponseType(typeof(PublishGrantDto), 200)]
    public async Task<PublishGrantDto> Grant(Guid familyId, GrantWrite w, CancellationToken ct) => await _m.Send(new CommunityGrantRequest(familyId, w), ct);


    /// <summary>Revokes a student's publishing right.</summary>
    [HttpDelete("publish-grants/{studentId:guid}")]
    public async Task<IActionResult> Revoke(Guid familyId, Guid studentId, [FromQuery] string kind = "community", CancellationToken ct = default) => (await _m.Send(new CommunityRevokeRequest(familyId, studentId, kind), ct)).ToActionResult();
}
