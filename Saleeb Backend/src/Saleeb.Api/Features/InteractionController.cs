using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Community;
using Saleeb.Application.Modules.Interaction;

namespace Saleeb.Api.Features;

/// <summary>Community interaction rules: settings, who may publish (+ audit), reactions, saves, predefined comments and their management.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/community"), Authorize, Produces("application/json")]
public sealed class InteractionController : ControllerBase
{
    private readonly IMessenger _m;

    public InteractionController(IMessenger m) => _m = m;

    // ------------------------------------------------------------------ settings
    /// <summary>The family's interaction switches and reaction catalogue (defaults when never saved).</summary>
    [HttpGet("interaction/settings")] public async Task<JsonObject> Settings(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionSettingsRequest(familyId), ct);

    /// <summary>Saves them (community.manage_settings; changing grantRoles is admin only).</summary>
    [HttpPut("interaction/settings")] public async Task<JsonObject> SaveSettings(Guid familyId, JsonObject body, CancellationToken ct) => await _m.Send(new InteractionSaveSettingsRequest(familyId, body), ct);

    // ------------------------------------------------------------------ publishing
    /// <summary>Per student: effective community / reels / profile publishing and whether they have their own record (staff management view).</summary>
    [HttpGet("publish-state")] public async Task<List<PublishStateDto>> PublishState(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionPublishStateRequest(familyId), ct);

    /// <summary>The signed-in student's own effective Community/Reels publishing switches, for hiding unavailable create controls.</summary>
    [HttpGet("publish-self")] public async Task<OwnPublishingDto> OwnPublishing(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionOwnPublishingRequest(familyId), ct);

    /// <summary>Sets any of community / reels / profileContent for one student.</summary>
    [HttpPut("publish-state/{studentId:guid}")] public async Task<IActionResult> SetPublishing(Guid familyId, Guid studentId, PublishSet w, CancellationToken ct) => (await _m.Send(new InteractionSetStudentPublishingRequest(familyId, studentId, w), ct)).ToActionResult();

    /// <summary>The family-wide default (applies to students without their own record).</summary>
    [HttpGet("publish-default")] public async Task<JsonObject> PublishDefault(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionFamilyDefaultRequest(familyId), ct);

    /// <summary>Sets the family default (admin or secretary).</summary>
    [HttpPut("publish-default")] public async Task<IActionResult> SetPublishDefault(Guid familyId, PublishSet w, CancellationToken ct) => (await _m.Send(new InteractionSetFamilyDefaultRequest(familyId, w), ct)).ToActionResult();

    /// <summary>Who changed which publishing switch, newest first.</summary>
    [HttpGet("publish-audit")] public async Task<List<PublishAuditDto>> PublishAudit(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionPublishAuditRequest(familyId), ct);

    // ------------------------------------------------------------------ reactions, saves, predefined comments
    /// <summary>Sets (or clears with null) the caller's reaction on a post.</summary>
    [HttpPut("interaction/{kind}/{contentId:guid}/reaction"), ProducesResponseType(typeof(ReactionState), 200)]
    public async Task<ReactionState> React(Guid familyId, string kind, Guid contentId, ReactionWrite w, CancellationToken ct) => await _m.Send(new InteractionReactRequest(familyId, kind, contentId, w.Reaction), ct);

    /// <summary>Removes the caller's reaction.</summary>
    [HttpDelete("interaction/{kind}/{contentId:guid}/reaction")]
    public async Task<ReactionState> Unreact(Guid familyId, string kind, Guid contentId, CancellationToken ct) => await _m.Send(new InteractionReactRequest(familyId, kind, contentId, null), ct);

    /// <summary>Saves or un-saves the item for the caller; returns the new state.</summary>
    [HttpPost("interaction/{kind}/{contentId:guid}/save")]
    public async Task<SaveState> ToggleSave(Guid familyId, string kind, Guid contentId, CancellationToken ct) => await _m.Send(new InteractionToggleSaveRequest(familyId, kind, contentId), ct);

    /// <summary>Counts one share of a post/reel (kind community|reel) and returns the new total.</summary>
    [HttpPost("interaction/{kind}/{contentId:guid}/share")]
    public async Task<ShareState> Share(Guid familyId, string kind, Guid contentId, CancellationToken ct) => await _m.Send(new InteractionShareRequest(familyId, kind, contentId), ct);

    /// <summary>The caller's saved items (own only), newest first.</summary>
    [HttpGet("interaction/saved")] public async Task<List<SavedDto>> Saved(Guid familyId, [FromQuery] string? kind, CancellationToken ct) => await _m.Send(new InteractionSavedRequest(familyId, kind), ct);

    /// <summary>The predefined comments offered on this item (active categories of its scope with at least one active comment).</summary>
    [HttpGet("interaction/{kind}/{contentId:guid}/comment-choices")]
    public async Task<List<ChoicesDto>> Choices(Guid familyId, string kind, Guid contentId, CancellationToken ct) => await _m.Send(new InteractionChoicesRequest(familyId, kind, contentId), ct);

    /// <summary>Posts a predefined comment and may mention one accepted friend.</summary>
    [HttpPost("interaction/{kind}/{contentId:guid}/comments/predefined"), ProducesResponseType(typeof(CommentDto), 201)]
    public async Task<IActionResult> Predefined(Guid familyId, string kind, Guid contentId, PredefinedWrite w, CancellationToken ct) => (await _m.Send(new InteractionSubmitPredefinedRequest(familyId, kind, contentId, w.TemplateId, w.MentionUserId), ct)).ToActionResult();

    // ------------------------------------------------------------------ management
    [HttpGet("comment-categories")] public async Task<List<CommentCategoryDto>> Categories(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionCategoriesRequest(familyId), ct);
    [HttpPost("comment-categories"), ProducesResponseType(typeof(CommentCategoryDto), 200)] public async Task<CommentCategoryDto> CreateCategory(Guid familyId, CommentCategoryWrite w, CancellationToken ct) => await _m.Send(new InteractionSaveCategoryRequest(familyId, null, w), ct);
    [HttpPut("comment-categories/{id:guid}")] public async Task<CommentCategoryDto> UpdateCategory(Guid familyId, Guid id, CommentCategoryWrite w, CancellationToken ct) => await _m.Send(new InteractionSaveCategoryRequest(familyId, id, w), ct);
    [HttpDelete("comment-categories/{id:guid}")] public async Task<IActionResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new InteractionDeleteCategoryRequest(familyId, id), ct)).ToActionResult();
    [HttpPut("comment-categories/order")] public async Task<IActionResult> ReorderCategories(Guid familyId, [FromBody] List<Guid> ids, CancellationToken ct) => (await _m.Send(new InteractionReorderCategoriesRequest(familyId, ids), ct)).ToActionResult();

    [HttpGet("comment-templates")] public async Task<List<CommentTemplateDto>> Templates(Guid familyId, CancellationToken ct) => await _m.Send(new InteractionTemplatesRequest(familyId), ct);
    [HttpPost("comment-templates")] public async Task<CommentTemplateDto> CreateTemplate(Guid familyId, CommentTemplateWrite w, CancellationToken ct) => await _m.Send(new InteractionSaveTemplateRequest(familyId, null, w), ct);
    [HttpPut("comment-templates/{id:guid}")] public async Task<CommentTemplateDto> UpdateTemplate(Guid familyId, Guid id, CommentTemplateWrite w, CancellationToken ct) => await _m.Send(new InteractionSaveTemplateRequest(familyId, id, w), ct);
    [HttpDelete("comment-templates/{id:guid}")] public async Task<IActionResult> DeleteTemplate(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new InteractionDeleteTemplateRequest(familyId, id), ct)).ToActionResult();
    [HttpPut("comment-categories/{categoryId:guid}/templates/order")] public async Task<IActionResult> ReorderTemplates(Guid familyId, Guid categoryId, [FromBody] List<Guid> ids, CancellationToken ct) => (await _m.Send(new InteractionReorderTemplatesRequest(familyId, categoryId, ids), ct)).ToActionResult();

    /// <summary>What a student would see for this kind right now.</summary>
    [HttpGet("comment-preview")] public async Task<List<ChoicesDto>> Preview(Guid familyId, [FromQuery] string kind, CancellationToken ct) => await _m.Send(new InteractionPreviewRequest(familyId, kind), ct);
}

/// <summary>Family-less comment removal (the caller only has the comment id).</summary>
[ApiController, Route("api/v1/community/comments"), Authorize, Produces("application/json")]
public sealed class CommunityCommentsController : ControllerBase
{
    private readonly IMessenger _m;

    public CommunityCommentsController(IMessenger m) => _m = m;

    /// <summary>Likes / un-likes a comment for the caller.</summary>
    [HttpPost("{commentId:guid}/like"), ProducesResponseType(typeof(CommentLikeState), 200)]
    public async Task<CommentLikeState> Like(Guid commentId, CancellationToken ct) => await _m.Send(new ModerationToggleCommentLikeRequest(commentId), ct);

    /// <summary>Deletes a comment: its author, or a moderator (community.manage_comments) of the post's family.</summary>
    [HttpDelete("{commentId:guid}")] public async Task<IActionResult> Remove(Guid commentId, CancellationToken ct) => (await _m.Send(new InteractionRemoveCommentRequest(commentId), ct)).ToActionResult();
}


/// <summary>Per-user blocking: the blocker stops seeing the other user's posts and comments.</summary>
[ApiController, Route("api/v1/community/blocks"), Authorize, Produces("application/json")]
public sealed class CommunityBlocksController : ControllerBase
{
    private readonly IMessenger _m;

    public CommunityBlocksController(IMessenger m) => _m = m;

    [HttpPut("{userId:guid}")] public async Task<BlockState> Block(Guid userId, CancellationToken ct) => await _m.Send(new ModerationBlockRequest(userId, true), ct);
    [HttpDelete("{userId:guid}")] public async Task<BlockState> Unblock(Guid userId, CancellationToken ct) => await _m.Send(new ModerationBlockRequest(userId, false), ct);
}
