using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Modules.Interaction;

namespace Saleeb.Application.Modules.Interaction;

public sealed record InteractionSettingsRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class InteractionSettingsHandler(InteractionOperations ops) : IRequestHandler<InteractionSettingsRequest, JsonObject>
{
    public Task<JsonObject> Handle(InteractionSettingsRequest request, CancellationToken ct) => ops.Settings(request.familyId, ct);
}

public sealed record InteractionSaveSettingsRequest(Guid familyId, JsonObject body) : IRequest<JsonObject>;
public sealed class InteractionSaveSettingsHandler(InteractionOperations ops) : IRequestHandler<InteractionSaveSettingsRequest, JsonObject>
{
    public Task<JsonObject> Handle(InteractionSaveSettingsRequest request, CancellationToken ct) => ops.SaveSettings(request.familyId, request.body, ct);
}

public sealed record InteractionPublishStateRequest(Guid familyId) : IRequest<List<PublishStateDto>>;
public sealed class InteractionPublishStateHandler(InteractionOperations ops) : IRequestHandler<InteractionPublishStateRequest, List<PublishStateDto>>
{
    public Task<List<PublishStateDto>> Handle(InteractionPublishStateRequest request, CancellationToken ct) => ops.PublishState(request.familyId, ct);
}

public sealed record InteractionOwnPublishingRequest(Guid familyId) : IRequest<OwnPublishingDto>;
public sealed class InteractionOwnPublishingHandler(InteractionOperations ops) : IRequestHandler<InteractionOwnPublishingRequest, OwnPublishingDto>
{
    public Task<OwnPublishingDto> Handle(InteractionOwnPublishingRequest request, CancellationToken ct) => ops.OwnPublishing(request.familyId, ct);
}

public sealed record InteractionSetStudentPublishingRequest(Guid familyId, Guid studentId, PublishSet w) : IRequest<ApiResult>;
public sealed class InteractionSetStudentPublishingHandler(InteractionOperations ops) : IRequestHandler<InteractionSetStudentPublishingRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionSetStudentPublishingRequest request, CancellationToken ct) => ops.SetStudentPublishing(request.familyId, request.studentId, request.w, ct);
}

public sealed record InteractionFamilyDefaultRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class InteractionFamilyDefaultHandler(InteractionOperations ops) : IRequestHandler<InteractionFamilyDefaultRequest, JsonObject>
{
    public Task<JsonObject> Handle(InteractionFamilyDefaultRequest request, CancellationToken ct) => ops.FamilyDefault(request.familyId, ct);
}

public sealed record InteractionSetFamilyDefaultRequest(Guid familyId, PublishSet w) : IRequest<ApiResult>;
public sealed class InteractionSetFamilyDefaultHandler(InteractionOperations ops) : IRequestHandler<InteractionSetFamilyDefaultRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionSetFamilyDefaultRequest request, CancellationToken ct) => ops.SetFamilyDefault(request.familyId, request.w, ct);
}

public sealed record InteractionPublishAuditRequest(Guid familyId) : IRequest<List<PublishAuditDto>>;
public sealed class InteractionPublishAuditHandler(InteractionOperations ops) : IRequestHandler<InteractionPublishAuditRequest, List<PublishAuditDto>>
{
    public Task<List<PublishAuditDto>> Handle(InteractionPublishAuditRequest request, CancellationToken ct) => ops.PublishAudit(request.familyId, ct);
}

public sealed record InteractionReactRequest(Guid familyId, string kind, Guid contentId, string? reaction) : IRequest<ReactionState>;
public sealed class InteractionReactHandler(InteractionOperations ops) : IRequestHandler<InteractionReactRequest, ReactionState>
{
    public Task<ReactionState> Handle(InteractionReactRequest request, CancellationToken ct) => ops.React(request.familyId, request.kind, request.contentId, request.reaction, ct);
}

public sealed record InteractionToggleSaveRequest(Guid familyId, string kind, Guid contentId) : IRequest<SaveState>;
public sealed class InteractionToggleSaveHandler(InteractionOperations ops) : IRequestHandler<InteractionToggleSaveRequest, SaveState>
{
    public Task<SaveState> Handle(InteractionToggleSaveRequest request, CancellationToken ct) => ops.ToggleSave(request.familyId, request.kind, request.contentId, ct);
}

public sealed record InteractionShareRequest(Guid familyId, string kind, Guid contentId) : IRequest<ShareState>;
public sealed class InteractionShareHandler(InteractionOperations ops) : IRequestHandler<InteractionShareRequest, ShareState>
{
    public Task<ShareState> Handle(InteractionShareRequest request, CancellationToken ct) => ops.Share(request.familyId, request.kind, request.contentId, ct);
}

public sealed record InteractionSavedRequest(Guid familyId, string? kind) : IRequest<List<SavedDto>>;
public sealed class InteractionSavedHandler(InteractionOperations ops) : IRequestHandler<InteractionSavedRequest, List<SavedDto>>
{
    public Task<List<SavedDto>> Handle(InteractionSavedRequest request, CancellationToken ct) => ops.Saved(request.familyId, request.kind, ct);
}

public sealed record InteractionChoicesRequest(Guid familyId, string kind, Guid contentId) : IRequest<List<ChoicesDto>>;
public sealed class InteractionChoicesHandler(InteractionOperations ops) : IRequestHandler<InteractionChoicesRequest, List<ChoicesDto>>
{
    public Task<List<ChoicesDto>> Handle(InteractionChoicesRequest request, CancellationToken ct) => ops.Choices(request.familyId, request.kind, request.contentId, ct);
}

public sealed record InteractionSubmitPredefinedRequest(Guid familyId, string kind, Guid contentId, Guid templateId, Guid? mentionUserId) : IRequest<ApiResult>;
public sealed class InteractionSubmitPredefinedHandler(InteractionOperations ops) : IRequestHandler<InteractionSubmitPredefinedRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionSubmitPredefinedRequest request, CancellationToken ct) => ops.SubmitPredefined(request.familyId, request.kind, request.contentId, request.templateId, request.mentionUserId, ct);
}

public sealed record InteractionRemoveCommentRequest(Guid commentId) : IRequest<ApiResult>;
public sealed class InteractionRemoveCommentHandler(InteractionOperations ops) : IRequestHandler<InteractionRemoveCommentRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionRemoveCommentRequest request, CancellationToken ct) => ops.RemoveComment(request.commentId, ct);
}

public sealed record InteractionCategoriesRequest(Guid familyId) : IRequest<List<CommentCategoryDto>>;
public sealed class InteractionCategoriesHandler(InteractionOperations ops) : IRequestHandler<InteractionCategoriesRequest, List<CommentCategoryDto>>
{
    public Task<List<CommentCategoryDto>> Handle(InteractionCategoriesRequest request, CancellationToken ct) => ops.Categories(request.familyId, ct);
}

public sealed record InteractionTemplatesRequest(Guid familyId) : IRequest<List<CommentTemplateDto>>;
public sealed class InteractionTemplatesHandler(InteractionOperations ops) : IRequestHandler<InteractionTemplatesRequest, List<CommentTemplateDto>>
{
    public Task<List<CommentTemplateDto>> Handle(InteractionTemplatesRequest request, CancellationToken ct) => ops.Templates(request.familyId, ct);
}

public sealed record InteractionSaveCategoryRequest(Guid familyId, Guid? id, CommentCategoryWrite w) : IRequest<CommentCategoryDto>;
public sealed class InteractionSaveCategoryHandler(InteractionOperations ops) : IRequestHandler<InteractionSaveCategoryRequest, CommentCategoryDto>
{
    public Task<CommentCategoryDto> Handle(InteractionSaveCategoryRequest request, CancellationToken ct) => ops.SaveCategory(request.familyId, request.id, request.w, ct);
}

public sealed record InteractionDeleteCategoryRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class InteractionDeleteCategoryHandler(InteractionOperations ops) : IRequestHandler<InteractionDeleteCategoryRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionDeleteCategoryRequest request, CancellationToken ct) => ops.DeleteCategory(request.familyId, request.id, ct);
}

public sealed record InteractionReorderCategoriesRequest(Guid familyId, List<Guid> ids) : IRequest<ApiResult>;
public sealed class InteractionReorderCategoriesHandler(InteractionOperations ops) : IRequestHandler<InteractionReorderCategoriesRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionReorderCategoriesRequest request, CancellationToken ct) => ops.ReorderCategories(request.familyId, request.ids, ct);
}

public sealed record InteractionSaveTemplateRequest(Guid familyId, Guid? id, CommentTemplateWrite w) : IRequest<CommentTemplateDto>;
public sealed class InteractionSaveTemplateHandler(InteractionOperations ops) : IRequestHandler<InteractionSaveTemplateRequest, CommentTemplateDto>
{
    public Task<CommentTemplateDto> Handle(InteractionSaveTemplateRequest request, CancellationToken ct) => ops.SaveTemplate(request.familyId, request.id, request.w, ct);
}

public sealed record InteractionDeleteTemplateRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class InteractionDeleteTemplateHandler(InteractionOperations ops) : IRequestHandler<InteractionDeleteTemplateRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionDeleteTemplateRequest request, CancellationToken ct) => ops.DeleteTemplate(request.familyId, request.id, ct);
}

public sealed record InteractionReorderTemplatesRequest(Guid familyId, Guid categoryId, List<Guid> ids) : IRequest<ApiResult>;
public sealed class InteractionReorderTemplatesHandler(InteractionOperations ops) : IRequestHandler<InteractionReorderTemplatesRequest, ApiResult>
{
    public Task<ApiResult> Handle(InteractionReorderTemplatesRequest request, CancellationToken ct) => ops.ReorderTemplates(request.familyId, request.categoryId, request.ids, ct);
}

public sealed record InteractionPreviewRequest(Guid familyId, string kind) : IRequest<List<ChoicesDto>>;
public sealed class InteractionPreviewHandler(InteractionOperations ops) : IRequestHandler<InteractionPreviewRequest, List<ChoicesDto>>
{
    public Task<List<ChoicesDto>> Handle(InteractionPreviewRequest request, CancellationToken ct) => ops.Preview(request.familyId, request.kind, ct);
}
