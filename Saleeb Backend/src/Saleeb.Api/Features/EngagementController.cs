using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Api.Common;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Shop.Contracts;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Engagement;

namespace Saleeb.Api.Features;

/// <summary>
/// Legacy engagement endpoints the old Flutter engagement models use
/// (achievements, challenges, daily spin, offers, rewards, redemptions).
/// Backed by the gamification and shop tables; see <see cref="LegacyEngagementOperations"/>.
/// </summary>
[ApiController, Route("api/v1/engagement"), Authorize, Produces("application/json")]
public sealed class EngagementController : ControllerBase
{
    private readonly IMessenger _m;

    public EngagementController(IMessenger m) => _m = m;

    /// <summary>Achievement definitions of the family with the caller's earned flag.</summary>
    [StudentAbility("self.view_achievements")]
    [HttpGet("achievements"), ProducesResponseType(typeof(List<LegacyAchievementDto>), 200)]
    public async Task<List<LegacyAchievementDto>> Achievements([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new LegacyEngagementAchievementsRequest(familyId), ct);

    /// <summary>Active challenges offered to the caller with joined/completed flags.</summary>
    [StudentAbility("self.view_challenges")]
    [HttpGet("challenges"), ProducesResponseType(typeof(List<LegacyChallengeDto>), 200)]
    public async Task<List<LegacyChallengeDto>> Challenges([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new LegacyEngagementChallengesRequest(familyId), ct);

    /// <summary>Joins an active challenge (student; idempotent).</summary>
    [StudentAbility("self.join_challenges")]
    [HttpPost("challenges/{id:guid}/join")]
    public async Task<IActionResult> Join(Guid id, CancellationToken ct) => (await _m.Send(new LegacyEngagementJoinChallengeRequest(id), ct)).ToActionResult();

    /// <summary>Completes a joined challenge once and credits its points (student).</summary>
    [StudentAbility("self.submit_evidence")]
    [HttpPost("challenges/{id:guid}/complete"), ProducesResponseType(typeof(LegacyCompleteDto), 200)]
    public async Task<LegacyCompleteDto> Complete(Guid id, CancellationToken ct) => await _m.Send(new LegacyEngagementCompleteChallengeRequest(id), ct);

    /// <summary>Daily spin state: wheel segments, whether the student may spin today and when the next spin opens.</summary>
    [HttpGet("spin/status"), ProducesResponseType(typeof(LegacySpinStatusDto), 200)]
    public async Task<LegacySpinStatusDto> SpinStatus([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new LegacyEngagementSpinStatusRequest(familyId), ct);

    /// <summary>Performs today's spin once and credits the drawn points (student).</summary>
    [HttpPost("spin"), ProducesResponseType(typeof(LegacySpinResultDto), 200)]
    public async Task<LegacySpinResultDto> Spin([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new LegacyEngagementSpinRequest(familyId), ct);

    /// <summary>Live shop offers mapped to the legacy offer shape (one product reward each).</summary>
    [HttpGet("offers"), ProducesResponseType(typeof(List<LegacyOfferDto>), 200)]
    public async Task<List<LegacyOfferDto>> Offers([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new LegacyEngagementOffersRequest(familyId), ct);

    /// <summary>One active reward (shop product) in the legacy reward shape.</summary>
    [HttpGet("rewards/{id:guid}"), ProducesResponseType(typeof(ProductDto), 200)]
    public async Task<ProductDto> Reward([FromQuery] Guid? familyId, Guid id, CancellationToken ct) => await _m.Send(new LegacyEngagementRewardRequest(familyId, id), ct);

    /// <summary>The caller's paid shop orders as legacy reward coupons (newest first).</summary>
    [HttpGet("redemptions"), ProducesResponseType(typeof(List<LegacyRedemptionDto>), 200)]
    public async Task<List<LegacyRedemptionDto>> Redemptions([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new LegacyEngagementRedemptionsRequest(familyId), ct);

    /// <summary>One paid shop order as a legacy redemption coupon.</summary>
    [HttpGet("redemptions/{id:guid}"), ProducesResponseType(typeof(LegacyRedemptionDto), 200)]
    public async Task<LegacyRedemptionDto> Redemption([FromQuery] Guid? familyId, Guid id, CancellationToken ct) => await _m.Send(new LegacyEngagementRedemptionRequest(familyId, id), ct);
}
