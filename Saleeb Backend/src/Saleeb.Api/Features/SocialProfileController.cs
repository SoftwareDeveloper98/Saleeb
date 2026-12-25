using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Saleeb.Api.Common;
using Saleeb.Application.Features;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity;
using Saleeb.Application.Modules.SocialProfile;

namespace Saleeb.Api.Features;

/// <summary>The signed-in person's own profile and the public profile of someone in the same family.</summary>
[ApiController, Route("api/v1"), Authorize, Produces("application/json")]
public sealed class ProfileController : ControllerBase
{
    private readonly IMessenger _m;

    public ProfileController(IMessenger m) => _m = m;

    /// <summary>My profile (name, bio, confession, talents, family/stage/group, friend count).</summary>
    [HttpGet("me/profile"), ProducesResponseType(typeof(MyProfileDto), 200)]
    public async Task<MyProfileDto> Me(CancellationToken ct) => await _m.Send(new SocialProfileMeRequest(), ct);

    /// <summary>Staff edit account fields here. Students edit only their own bio and hobbies through the dedicated bio route.</summary>
    [HttpPut("me/profile"), ProducesResponseType(typeof(MyProfileDto), 200)]
    public async Task<MyProfileDto> UpdateMe(MyProfileWrite w, CancellationToken ct) => await _m.Send(new SocialProfileUpdateMeRequest(w), ct);

    /// <summary>Updates a student's own selected bio statements and hobbies immediately; other account fields remain protected.</summary>
    [HttpPut("me/profile/bio")]
    public async Task<IActionResult> UpdateStudentProfile(StudentBioWrite w, CancellationToken ct) => (await _m.Send(new SocialProfileUpdateStudentProfileRequest(w), ct)).ToActionResult();

    /// <summary>A student submits a new profile picture for assigned-servant approval.</summary>
    [HttpPost("me/profile/avatar-request")]
    public async Task<IActionResult> RequestAvatar(AvatarRequestWrite w, CancellationToken ct) => (await _m.Send(new SocialProfileRequestAvatarRequest(w), ct)).ToActionResult();

    /// <summary>Self-service account deletion. Requires the current password; revokes every session and de-identifies personal data. Returns 204.</summary>
    [HttpPost("me/account-deletion"), EnableRateLimiting("write")]
    public async Task<IActionResult> DeleteOwnAccount(DeleteAccountRequest w, CancellationToken ct) => (await _m.Send(new AccountDeletionDeleteOwnAccountRequest(w), ct)).ToActionResult();

    /// <summary>Profile pictures awaiting review for students in the caller's assigned scope.</summary>
    [HttpGet("profile/avatar-requests"), ProducesResponseType(typeof(List<PendingAvatarReviewDto>), 200)]
    public async Task<List<PendingAvatarReviewDto>> PendingAvatars(CancellationToken ct) => await _m.Send(new SocialProfilePendingAvatarsRequest(), ct);

    /// <summary>Approves or rejects a student's pending profile picture.</summary>
    [HttpPost("profile/avatar-requests/{studentId:guid}/review")]
    public async Task<IActionResult> ReviewAvatar(Guid studentId, AvatarReviewRequest r, CancellationToken ct) => (await _m.Send(new SocialProfileReviewAvatarRequest(studentId, r.Approve), ct)).ToActionResult();

    /// <summary>Someone's public profile (same family only; admin: anyone).</summary>
    [HttpGet("users/{id:guid}/profile"), ProducesResponseType(typeof(PublicProfileDto), 200)]
    public async Task<PublicProfileDto> Profile(Guid id, CancellationToken ct) => await _m.Send(new SocialProfileProfileRequest(id), ct);

    /// <summary>The published My-Account layout of a family (any member).</summary>
    [HttpGet("families/{familyId:guid}/profile-layout"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> Layout(Guid familyId, CancellationToken ct) => await _m.Send(new SocialProfileLayoutRequest(familyId), ct);

    [HttpGet("families/{familyId:guid}/profile-layout/draft"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> Draft(Guid familyId, CancellationToken ct) => await _m.Send(new SocialProfileLayoutDraftRequest(familyId), ct);

    [HttpPut("families/{familyId:guid}/profile-layout/draft"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> SaveDraft(Guid familyId, ProfileLayoutWrite w, CancellationToken ct) => await _m.Send(new SocialProfileSaveLayoutDraftRequest(familyId, w), ct);

    [HttpPost("families/{familyId:guid}/profile-layout/publish"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> Publish(Guid familyId, CancellationToken ct) => await _m.Send(new SocialProfilePublishLayoutRequest(familyId), ct);

    [HttpDelete("families/{familyId:guid}/profile-layout/draft")]
    public async Task<IActionResult> Discard(Guid familyId, CancellationToken ct) => (await _m.Send(new SocialProfileDiscardLayoutDraftRequest(familyId), ct)).ToActionResult();
}

/// <summary>Friendships between active members of the same family.</summary>
[ApiController, Route("api/v1/social"), Authorize, Produces("application/json")]
public sealed class SocialController : ControllerBase
{
    private readonly IMessenger _m;

    public SocialController(IMessenger m) => _m = m;

    [HttpGet("overview"), ProducesResponseType(typeof(FriendsOverviewDto), 200)]
    public async Task<FriendsOverviewDto> Overview(CancellationToken ct) => await _m.Send(new SocialProfileOverviewRequest(), ct);

    [HttpGet("search"), ProducesResponseType(typeof(List<PersonDto>), 200)]
    public async Task<List<PersonDto>> Search([FromQuery] string? q, CancellationToken ct) => await _m.Send(new SocialProfileSearchRequest(q), ct);

    [HttpGet("mutual/{userId:guid}"), ProducesResponseType(typeof(List<PersonDto>), 200)]
    public async Task<List<PersonDto>> Mutual(Guid userId, CancellationToken ct) => await _m.Send(new SocialProfileMutualRequest(userId), ct);

    [HttpPost("requests/{userId:guid}")]
    // `new` hides ControllerBase.Request (the HttpRequest property); the route/operation id stays "Request".
    public new async Task<IActionResult> Request(Guid userId, CancellationToken ct) => (await _m.Send(new SocialProfileRequestRequest(userId), ct)).ToActionResult();

    [HttpDelete("requests/{userId:guid}")]
    public async Task<IActionResult> Cancel(Guid userId, CancellationToken ct) => (await _m.Send(new SocialProfileCancelRequest(userId), ct)).ToActionResult();

    [HttpPost("requests/{userId:guid}/accept")]
    public async Task<IActionResult> Accept(Guid userId, CancellationToken ct) => (await _m.Send(new SocialProfileAcceptRequest(userId), ct)).ToActionResult();

    [HttpPost("requests/{userId:guid}/decline")]
    public async Task<IActionResult> Decline(Guid userId, CancellationToken ct) => (await _m.Send(new SocialProfileDeclineRequest(userId), ct)).ToActionResult();

    [HttpDelete("friends/{userId:guid}")]
    public async Task<IActionResult> Unfriend(Guid userId, CancellationToken ct) => (await _m.Send(new SocialProfileUnfriendRequest(userId), ct)).ToActionResult();
}
