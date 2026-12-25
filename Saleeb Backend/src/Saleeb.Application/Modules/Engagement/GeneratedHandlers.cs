using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using System.Collections.Concurrent;
using System.Security.Cryptography;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Modules.Shop.Contracts;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;
using Saleeb.Application.Modules.Engagement;

namespace Saleeb.Application.Modules.Engagement;

public sealed record LegacyEngagementAchievementsRequest(Guid? familyId) : IRequest<List<LegacyAchievementDto>>;
public sealed class LegacyEngagementAchievementsHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementAchievementsRequest, List<LegacyAchievementDto>>
{
    public Task<List<LegacyAchievementDto>> Handle(LegacyEngagementAchievementsRequest request, CancellationToken ct) => ops.Achievements(request.familyId, ct);
}

public sealed record LegacyEngagementChallengesRequest(Guid? familyId) : IRequest<List<LegacyChallengeDto>>;
public sealed class LegacyEngagementChallengesHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementChallengesRequest, List<LegacyChallengeDto>>
{
    public Task<List<LegacyChallengeDto>> Handle(LegacyEngagementChallengesRequest request, CancellationToken ct) => ops.Challenges(request.familyId, ct);
}

public sealed record LegacyEngagementJoinChallengeRequest(Guid id) : IRequest<ApiResult>;
public sealed class LegacyEngagementJoinChallengeHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementJoinChallengeRequest, ApiResult>
{
    public Task<ApiResult> Handle(LegacyEngagementJoinChallengeRequest request, CancellationToken ct) => ops.JoinChallenge(request.id, ct);
}

public sealed record LegacyEngagementCompleteChallengeRequest(Guid id) : IRequest<LegacyCompleteDto>;
public sealed class LegacyEngagementCompleteChallengeHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementCompleteChallengeRequest, LegacyCompleteDto>
{
    public Task<LegacyCompleteDto> Handle(LegacyEngagementCompleteChallengeRequest request, CancellationToken ct) => ops.CompleteChallenge(request.id, ct);
}

public sealed record LegacyEngagementSpinStatusRequest(Guid? familyId) : IRequest<LegacySpinStatusDto>;
public sealed class LegacyEngagementSpinStatusHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementSpinStatusRequest, LegacySpinStatusDto>
{
    public Task<LegacySpinStatusDto> Handle(LegacyEngagementSpinStatusRequest request, CancellationToken ct) => ops.SpinStatus(request.familyId, ct);
}

public sealed record LegacyEngagementSpinRequest(Guid? familyId) : IRequest<LegacySpinResultDto>;
public sealed class LegacyEngagementSpinHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementSpinRequest, LegacySpinResultDto>
{
    public Task<LegacySpinResultDto> Handle(LegacyEngagementSpinRequest request, CancellationToken ct) => ops.Spin(request.familyId, ct);
}

public sealed record LegacyEngagementOffersRequest(Guid? familyId) : IRequest<List<LegacyOfferDto>>;
public sealed class LegacyEngagementOffersHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementOffersRequest, List<LegacyOfferDto>>
{
    public Task<List<LegacyOfferDto>> Handle(LegacyEngagementOffersRequest request, CancellationToken ct) => ops.Offers(request.familyId, ct);
}

public sealed record LegacyEngagementRewardRequest(Guid? familyId, Guid id) : IRequest<ProductDto>;
public sealed class LegacyEngagementRewardHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementRewardRequest, ProductDto>
{
    public Task<ProductDto> Handle(LegacyEngagementRewardRequest request, CancellationToken ct) => ops.Reward(request.familyId, request.id, ct);
}

public sealed record LegacyEngagementRedemptionsRequest(Guid? familyId) : IRequest<List<LegacyRedemptionDto>>;
public sealed class LegacyEngagementRedemptionsHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementRedemptionsRequest, List<LegacyRedemptionDto>>
{
    public Task<List<LegacyRedemptionDto>> Handle(LegacyEngagementRedemptionsRequest request, CancellationToken ct) => ops.Redemptions(request.familyId, ct);
}

public sealed record LegacyEngagementRedemptionRequest(Guid? familyId, Guid id) : IRequest<LegacyRedemptionDto>;
public sealed class LegacyEngagementRedemptionHandler(LegacyEngagementOperations ops) : IRequestHandler<LegacyEngagementRedemptionRequest, LegacyRedemptionDto>
{
    public Task<LegacyRedemptionDto> Handle(LegacyEngagementRedemptionRequest request, CancellationToken ct) => ops.Redemption(request.familyId, request.id, ct);
}
