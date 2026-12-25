using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Modules.Community;

namespace Saleeb.Application.Modules.Community;

public sealed record CommunityPostsRequest(Guid familyId, PageQuery p, string? kind, Guid? authorId, Guid? aroundId) : IRequest<PagedResult<PostDto>>;
public sealed class CommunityPostsHandler(CommunityOperations ops) : IRequestHandler<CommunityPostsRequest, PagedResult<PostDto>>
{
    public Task<PagedResult<PostDto>> Handle(CommunityPostsRequest request, CancellationToken ct) => ops.Posts(request.familyId, request.p, request.kind, request.authorId, request.aroundId, ct);
}

public sealed record CommunityGetPostRequest(Guid familyId, Guid id) : IRequest<PostDto>;
public sealed class CommunityGetPostHandler(CommunityOperations ops) : IRequestHandler<CommunityGetPostRequest, PostDto>
{
    public Task<PostDto> Handle(CommunityGetPostRequest request, CancellationToken ct) => ops.GetPost(request.familyId, request.id, ct);
}

public sealed record CommunityCreateRequest(Guid familyId, PostWrite w) : IRequest<ApiResult>;
public sealed class CommunityCreateHandler(CommunityOperations ops) : IRequestHandler<CommunityCreateRequest, ApiResult>
{
    public Task<ApiResult> Handle(CommunityCreateRequest request, CancellationToken ct) => ops.Create(request.familyId, request.w, ct);
}

public sealed record CommunityUpdateRequest(Guid familyId, Guid id, PostWrite w) : IRequest<PostDto>;
public sealed class CommunityUpdateHandler(CommunityOperations ops) : IRequestHandler<CommunityUpdateRequest, PostDto>
{
    public Task<PostDto> Handle(CommunityUpdateRequest request, CancellationToken ct) => ops.Update(request.familyId, request.id, request.w, ct);
}

public sealed record CommunityDeleteRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class CommunityDeleteHandler(CommunityOperations ops) : IRequestHandler<CommunityDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(CommunityDeleteRequest request, CancellationToken ct) => ops.Delete(request.familyId, request.id, ct);
}

public sealed record CommunityModerateRequest(Guid familyId, Guid id, string op) : IRequest<ApiResult>;
public sealed class CommunityModerateHandler(CommunityOperations ops) : IRequestHandler<CommunityModerateRequest, ApiResult>
{
    public Task<ApiResult> Handle(CommunityModerateRequest request, CancellationToken ct) => ops.Moderate(request.familyId, request.id, request.op, ct);
}

public sealed record CommunityLikeRequest(Guid familyId, Guid id) : IRequest<ReactionState>;
public sealed class CommunityLikeHandler(CommunityOperations ops) : IRequestHandler<CommunityLikeRequest, ReactionState>
{
    public Task<ReactionState> Handle(CommunityLikeRequest request, CancellationToken ct) => ops.Like(request.familyId, request.id, ct);
}

public sealed record CommunityUnlikeRequest(Guid familyId, Guid id) : IRequest<ReactionState>;
public sealed class CommunityUnlikeHandler(CommunityOperations ops) : IRequestHandler<CommunityUnlikeRequest, ReactionState>
{
    public Task<ReactionState> Handle(CommunityUnlikeRequest request, CancellationToken ct) => ops.Unlike(request.familyId, request.id, ct);
}

public sealed record CommunityCommentsRequest(Guid familyId, Guid id, PageQuery p) : IRequest<PagedResult<CommentDto>>;
public sealed class CommunityCommentsHandler(CommunityOperations ops) : IRequestHandler<CommunityCommentsRequest, PagedResult<CommentDto>>
{
    public Task<PagedResult<CommentDto>> Handle(CommunityCommentsRequest request, CancellationToken ct) => ops.Comments(request.familyId, request.id, request.p, ct);
}

public sealed record CommunityCommentRequest(Guid familyId, Guid id, CommentWrite w) : IRequest<ApiResult>;
public sealed class CommunityCommentHandler(CommunityOperations ops) : IRequestHandler<CommunityCommentRequest, ApiResult>
{
    public Task<ApiResult> Handle(CommunityCommentRequest request, CancellationToken ct) => ops.Comment(request.familyId, request.id, request.w, ct);
}

public sealed record CommunityDeleteCommentRequest(Guid familyId, Guid id, Guid commentId) : IRequest<ApiResult>;
public sealed class CommunityDeleteCommentHandler(CommunityOperations ops) : IRequestHandler<CommunityDeleteCommentRequest, ApiResult>
{
    public Task<ApiResult> Handle(CommunityDeleteCommentRequest request, CancellationToken ct) => ops.DeleteComment(request.familyId, request.id, request.commentId, ct);
}

public sealed record CommunityGrantsRequest(Guid familyId) : IRequest<List<PublishGrantDto>>;
public sealed class CommunityGrantsHandler(CommunityOperations ops) : IRequestHandler<CommunityGrantsRequest, List<PublishGrantDto>>
{
    public Task<List<PublishGrantDto>> Handle(CommunityGrantsRequest request, CancellationToken ct) => ops.Grants(request.familyId, ct);
}

public sealed record CommunityGrantRequest(Guid familyId, GrantWrite w) : IRequest<PublishGrantDto>;
public sealed class CommunityGrantHandler(CommunityOperations ops) : IRequestHandler<CommunityGrantRequest, PublishGrantDto>
{
    public Task<PublishGrantDto> Handle(CommunityGrantRequest request, CancellationToken ct) => ops.Grant(request.familyId, request.w, ct);
}

public sealed record CommunityRevokeRequest(Guid familyId, Guid studentId, string kind = "community") : IRequest<ApiResult>;
public sealed class CommunityRevokeHandler(CommunityOperations ops) : IRequestHandler<CommunityRevokeRequest, ApiResult>
{
    public Task<ApiResult> Handle(CommunityRevokeRequest request, CancellationToken ct) => ops.Revoke(request.familyId, request.studentId, request.kind, ct);
}

public sealed record ModerationReportRequest(Guid familyId, string targetType, Guid targetId, string reason, string? mediaUrl, CancellationToken ct, string? reasonEn = null) : IRequest<ApiResult>;
public sealed class ModerationReportHandler(ModerationOperations ops) : IRequestHandler<ModerationReportRequest, ApiResult>
{
    public Task<ApiResult> Handle(ModerationReportRequest request, CancellationToken ct) => ops.Report(request.familyId, request.targetType, request.targetId, request.reason, request.mediaUrl, request.ct, request.reasonEn);
}

public sealed record ModerationReportsRequest(Guid familyId, PageQuery p, string? status) : IRequest<PagedResult<ReportDto>>;
public sealed class ModerationReportsHandler(ModerationOperations ops) : IRequestHandler<ModerationReportsRequest, PagedResult<ReportDto>>
{
    public Task<PagedResult<ReportDto>> Handle(ModerationReportsRequest request, CancellationToken ct) => ops.Reports(request.familyId, request.p, request.status, ct);
}

public sealed record ModerationResolveRequest(Guid familyId, Guid reportId, ResolveReport w) : IRequest<ReportDto>;
public sealed class ModerationResolveHandler(ModerationOperations ops) : IRequestHandler<ModerationResolveRequest, ReportDto>
{
    public Task<ReportDto> Handle(ModerationResolveRequest request, CancellationToken ct) => ops.Resolve(request.familyId, request.reportId, request.w, ct);
}

public sealed record ModerationAddNoteRequest(Guid familyId, Guid reportId, string text) : IRequest<ReportDto>;
public sealed class ModerationAddNoteHandler(ModerationOperations ops) : IRequestHandler<ModerationAddNoteRequest, ReportDto>
{
    public Task<ReportDto> Handle(ModerationAddNoteRequest request, CancellationToken ct) => ops.AddNote(request.familyId, request.reportId, request.text, ct);
}

public sealed record ModerationHistoryRequest(Guid familyId) : IRequest<List<ModerationLogDto>>;
public sealed class ModerationHistoryHandler(ModerationOperations ops) : IRequestHandler<ModerationHistoryRequest, List<ModerationLogDto>>
{
    public Task<List<ModerationLogDto>> Handle(ModerationHistoryRequest request, CancellationToken ct) => ops.History(request.familyId, ct);
}

public sealed record ModerationBlockRequest(Guid userId, bool block) : IRequest<BlockState>;
public sealed class ModerationBlockHandler(ModerationOperations ops) : IRequestHandler<ModerationBlockRequest, BlockState>
{
    public Task<BlockState> Handle(ModerationBlockRequest request, CancellationToken ct) => ops.Block(request.userId, request.block, ct);
}

public sealed record ModerationToggleCommentLikeRequest(Guid commentId) : IRequest<CommentLikeState>;
public sealed class ModerationToggleCommentLikeHandler(ModerationOperations ops) : IRequestHandler<ModerationToggleCommentLikeRequest, CommentLikeState>
{
    public Task<CommentLikeState> Handle(ModerationToggleCommentLikeRequest request, CancellationToken ct) => ops.ToggleCommentLike(request.commentId, ct);
}
