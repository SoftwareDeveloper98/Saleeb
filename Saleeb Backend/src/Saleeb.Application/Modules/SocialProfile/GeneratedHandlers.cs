using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using Saleeb.Application.Modules.SocialProfile;

namespace Saleeb.Application.Modules.SocialProfile;

public sealed record SocialProfileMeRequest : IRequest<MyProfileDto>;
public sealed class SocialProfileMeHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileMeRequest, MyProfileDto>
{
    public Task<MyProfileDto> Handle(SocialProfileMeRequest request, CancellationToken ct) => ops.Me(ct);
}

public sealed record SocialProfileUpdateMeRequest(MyProfileWrite w) : IRequest<MyProfileDto>;
public sealed class SocialProfileUpdateMeHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileUpdateMeRequest, MyProfileDto>
{
    public Task<MyProfileDto> Handle(SocialProfileUpdateMeRequest request, CancellationToken ct) => ops.UpdateMe(request.w, ct);
}

public sealed record SocialProfileUpdateStudentProfileRequest(StudentBioWrite w) : IRequest<ApiResult>;
public sealed class SocialProfileUpdateStudentProfileHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileUpdateStudentProfileRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileUpdateStudentProfileRequest request, CancellationToken ct) => ops.UpdateStudentProfile(request.w, ct);
}

public sealed record SocialProfileRequestAvatarRequest(AvatarRequestWrite w) : IRequest<ApiResult>;
public sealed class SocialProfileRequestAvatarHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileRequestAvatarRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileRequestAvatarRequest request, CancellationToken ct) => ops.RequestAvatar(request.w, ct);
}

public sealed record SocialProfilePendingAvatarsRequest : IRequest<List<PendingAvatarReviewDto>>;
public sealed class SocialProfilePendingAvatarsHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfilePendingAvatarsRequest, List<PendingAvatarReviewDto>>
{
    public Task<List<PendingAvatarReviewDto>> Handle(SocialProfilePendingAvatarsRequest request, CancellationToken ct) => ops.PendingAvatars(ct);
}

public sealed record SocialProfileReviewAvatarRequest(Guid studentId, bool approve) : IRequest<ApiResult>;
public sealed class SocialProfileReviewAvatarHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileReviewAvatarRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileReviewAvatarRequest request, CancellationToken ct) => ops.ReviewAvatar(request.studentId, request.approve, ct);
}

public sealed record SocialProfileProfileRequest(Guid userId) : IRequest<PublicProfileDto>;
public sealed class SocialProfileProfileHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileProfileRequest, PublicProfileDto>
{
    public Task<PublicProfileDto> Handle(SocialProfileProfileRequest request, CancellationToken ct) => ops.Profile(request.userId, ct);
}

public sealed record SocialProfileOverviewRequest : IRequest<FriendsOverviewDto>;
public sealed class SocialProfileOverviewHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileOverviewRequest, FriendsOverviewDto>
{
    public Task<FriendsOverviewDto> Handle(SocialProfileOverviewRequest request, CancellationToken ct) => ops.Overview(ct);
}

public sealed record SocialProfileSearchRequest(string? q) : IRequest<List<PersonDto>>;
public sealed class SocialProfileSearchHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileSearchRequest, List<PersonDto>>
{
    public Task<List<PersonDto>> Handle(SocialProfileSearchRequest request, CancellationToken ct) => ops.Search(request.q, ct);
}

public sealed record SocialProfileMutualRequest(Guid userId) : IRequest<List<PersonDto>>;
public sealed class SocialProfileMutualHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileMutualRequest, List<PersonDto>>
{
    public Task<List<PersonDto>> Handle(SocialProfileMutualRequest request, CancellationToken ct) => ops.Mutual(request.userId, ct);
}

public sealed record SocialProfileRequestRequest(Guid userId) : IRequest<ApiResult>;
public sealed class SocialProfileRequestHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileRequestRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileRequestRequest request, CancellationToken ct) => ops.Request(request.userId, ct);
}

public sealed record SocialProfileCancelRequest(Guid userId) : IRequest<ApiResult>;
public sealed class SocialProfileCancelHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileCancelRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileCancelRequest request, CancellationToken ct) => ops.Cancel(request.userId, ct);
}

public sealed record SocialProfileAcceptRequest(Guid userId) : IRequest<ApiResult>;
public sealed class SocialProfileAcceptHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileAcceptRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileAcceptRequest request, CancellationToken ct) => ops.Accept(request.userId, ct);
}

public sealed record SocialProfileDeclineRequest(Guid userId) : IRequest<ApiResult>;
public sealed class SocialProfileDeclineHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileDeclineRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileDeclineRequest request, CancellationToken ct) => ops.Decline(request.userId, ct);
}

public sealed record SocialProfileUnfriendRequest(Guid userId) : IRequest<ApiResult>;
public sealed class SocialProfileUnfriendHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileUnfriendRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileUnfriendRequest request, CancellationToken ct) => ops.Unfriend(request.userId, ct);
}

public sealed record SocialProfileLayoutRequest(Guid familyId) : IRequest<ProfileLayoutDto>;
public sealed class SocialProfileLayoutHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileLayoutRequest, ProfileLayoutDto>
{
    public Task<ProfileLayoutDto> Handle(SocialProfileLayoutRequest request, CancellationToken ct) => ops.Layout(request.familyId, ct);
}

public sealed record SocialProfileLayoutDraftRequest(Guid familyId) : IRequest<ProfileLayoutDto>;
public sealed class SocialProfileLayoutDraftHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileLayoutDraftRequest, ProfileLayoutDto>
{
    public Task<ProfileLayoutDto> Handle(SocialProfileLayoutDraftRequest request, CancellationToken ct) => ops.LayoutDraft(request.familyId, ct);
}

public sealed record SocialProfileSaveLayoutDraftRequest(Guid familyId, ProfileLayoutWrite w) : IRequest<ProfileLayoutDto>;
public sealed class SocialProfileSaveLayoutDraftHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileSaveLayoutDraftRequest, ProfileLayoutDto>
{
    public Task<ProfileLayoutDto> Handle(SocialProfileSaveLayoutDraftRequest request, CancellationToken ct) => ops.SaveLayoutDraft(request.familyId, request.w, ct);
}

public sealed record SocialProfilePublishLayoutRequest(Guid familyId) : IRequest<ProfileLayoutDto>;
public sealed class SocialProfilePublishLayoutHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfilePublishLayoutRequest, ProfileLayoutDto>
{
    public Task<ProfileLayoutDto> Handle(SocialProfilePublishLayoutRequest request, CancellationToken ct) => ops.PublishLayout(request.familyId, ct);
}

public sealed record SocialProfileDiscardLayoutDraftRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class SocialProfileDiscardLayoutDraftHandler(SocialProfileOperations ops) : IRequestHandler<SocialProfileDiscardLayoutDraftRequest, ApiResult>
{
    public Task<ApiResult> Handle(SocialProfileDiscardLayoutDraftRequest request, CancellationToken ct) => ops.DiscardLayoutDraft(request.familyId, ct);
}
