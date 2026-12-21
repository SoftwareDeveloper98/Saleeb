using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Api.Common;
using Saleeb.Application.Features;

namespace Saleeb.Api.Features;

/// <summary>The signed-in person's own profile and the public profile of someone in the same family.</summary>
[ApiController, Route("api/v1"), Authorize, Produces("application/json")]
public sealed class ProfileController : ControllerBase
{
    private readonly ISocialProfileService _svc;
    public ProfileController(ISocialProfileService svc) => _svc = svc;

    /// <summary>My profile (name, bio, confession, talents, family/stage/group, friend count).</summary>
    [HttpGet("me/profile"), ProducesResponseType(typeof(MyProfileDto), 200)]
    public async Task<MyProfileDto> Me(CancellationToken ct) => await _svc.Me(ct);

    /// <summary>Edits my profile. For students the family's published layout decides which fields are editable.</summary>
    [StudentAbility("self.edit_profile")]
    [HttpPut("me/profile"), ProducesResponseType(typeof(MyProfileDto), 200)]
    public async Task<MyProfileDto> UpdateMe(MyProfileWrite w, CancellationToken ct) => await _svc.UpdateMe(w, ct);

    /// <summary>Someone's public profile (same family only; admin: anyone).</summary>
    [HttpGet("users/{id:guid}/profile"), ProducesResponseType(typeof(PublicProfileDto), 200)]
    public async Task<PublicProfileDto> Profile(Guid id, CancellationToken ct) => await _svc.Profile(id, ct);

    /// <summary>The published My-Account layout of a family (any member).</summary>
    [HttpGet("families/{familyId:guid}/profile-layout"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> Layout(Guid familyId, CancellationToken ct) => await _svc.Layout(familyId, ct);

    [HttpGet("families/{familyId:guid}/profile-layout/draft"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> Draft(Guid familyId, CancellationToken ct) => await _svc.LayoutDraft(familyId, ct);

    [HttpPut("families/{familyId:guid}/profile-layout/draft"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> SaveDraft(Guid familyId, ProfileLayoutWrite w, CancellationToken ct) => await _svc.SaveLayoutDraft(familyId, w, ct);

    [HttpPost("families/{familyId:guid}/profile-layout/publish"), ProducesResponseType(typeof(ProfileLayoutDto), 200)]
    public async Task<ProfileLayoutDto> Publish(Guid familyId, CancellationToken ct) => await _svc.PublishLayout(familyId, ct);

    [HttpDelete("families/{familyId:guid}/profile-layout/draft")]
    public async Task<IActionResult> Discard(Guid familyId, CancellationToken ct) => (await _svc.DiscardLayoutDraft(familyId, ct)).ToActionResult();
}

/// <summary>Friends between students of the same family.</summary>
[ApiController, Route("api/v1/social"), Authorize, Produces("application/json")]
public sealed class SocialController : ControllerBase
{
    private readonly ISocialProfileService _svc;
    public SocialController(ISocialProfileService svc) => _svc = svc;

    [HttpGet("overview"), ProducesResponseType(typeof(FriendsOverviewDto), 200)]
    public async Task<FriendsOverviewDto> Overview(CancellationToken ct) => await _svc.Overview(ct);

    [HttpGet("search"), ProducesResponseType(typeof(List<PersonDto>), 200)]
    public async Task<List<PersonDto>> Search([FromQuery] string? q, CancellationToken ct) => await _svc.Search(q, ct);

    [HttpGet("mutual/{userId:guid}"), ProducesResponseType(typeof(List<PersonDto>), 200)]
    public async Task<List<PersonDto>> Mutual(Guid userId, CancellationToken ct) => await _svc.Mutual(userId, ct);

    [HttpPost("requests/{userId:guid}")]
    // `new` hides ControllerBase.Request (the HttpRequest property); the route/operation id stays "Request".
    public new async Task<IActionResult> Request(Guid userId, CancellationToken ct) => (await _svc.Request(userId, ct)).ToActionResult();

    [HttpDelete("requests/{userId:guid}")]
    public async Task<IActionResult> Cancel(Guid userId, CancellationToken ct) => (await _svc.Cancel(userId, ct)).ToActionResult();

    [HttpPost("requests/{userId:guid}/accept")]
    public async Task<IActionResult> Accept(Guid userId, CancellationToken ct) => (await _svc.Accept(userId, ct)).ToActionResult();

    [HttpPost("requests/{userId:guid}/decline")]
    public async Task<IActionResult> Decline(Guid userId, CancellationToken ct) => (await _svc.Decline(userId, ct)).ToActionResult();

    [HttpDelete("friends/{userId:guid}")]
    public async Task<IActionResult> Unfriend(Guid userId, CancellationToken ct) => (await _svc.Unfriend(userId, ct)).ToActionResult();
}
