using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Auth;
using Saleeb.Application.Modules.Identity.Contracts;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Api.Features;



/// <summary>Authentication: login, refresh-token rotation, registration of students, change password.</summary>
[ApiController, Route("api/v1/auth"), Produces("application/json")]
public sealed class AuthController : ControllerBase
{
    private readonly IMessenger _messenger;
    public AuthController(IMessenger messenger) => _messenger = messenger;


    /// <summary>Signs in with the user's 14-digit National ID and password only.</summary>
    /// <remarks>Phone numbers, emails, usernames, and legacy account codes are not accepted for sign-in.</remarks>
    /// <remarks>Locks the account for 10 minutes after 5 consecutive failures. Rate limited per IP. Errors: 400 validation, 401 invalid credentials, 423 locked.</remarks>
    [HttpPost("login"), AllowAnonymous, EnableRateLimiting("auth")]
    [ProducesResponseType(typeof(AuthResponse), 200)]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest r, CancellationToken ct) => await _messenger.Send(new LoginCommand(r), ct);


    /// <summary>Exchanges a refresh token for a new access + refresh token (rotation). Re-use of a rotated token revokes all of the user's sessions.</summary>
    [HttpPost("refresh"), AllowAnonymous, EnableRateLimiting("auth")]
    [ProducesResponseType(typeof(AuthResponse), 200)]
    public async Task<ActionResult<AuthResponse>> Refresh(RefreshRequest r, CancellationToken ct) => await _messenger.Send(new RefreshTokenCommand(r), ct);


    /// <summary>Revokes the given refresh token (idempotent).</summary>
    [HttpPost("logout"), AllowAnonymous]
    public async Task<IActionResult> Logout(RefreshRequest r, CancellationToken ct) => (await _messenger.Send(new LogoutCommand(r), ct)).ToActionResult();


    /// <summary>Submits a student registration for review. The account remains pending and receives 202 with no access or refresh tokens until an assigned servant, assistant secretary, family secretary, or admin approves it. Development/Testing only: legacy clients that omit `groupId` still receive the old direct-activation 201 session response.</summary>
    [HttpPost("register"), AllowAnonymous, EnableRateLimiting("auth")]
    [ProducesResponseType(typeof(RegistrationSubmittedDto), 202)]
    [ProducesResponseType(typeof(AuthResponse), 201)]
    public async Task<IActionResult> Register(RegisterRequest r, CancellationToken ct) => (await _messenger.Send(new RegisterStudentCommand(r), ct)).ToActionResult();


    /// <summary>Public list of stages a new student can register in ("grades" in the Flutter app).</summary>
    [HttpGet("grades"), AllowAnonymous]
    [ProducesResponseType(typeof(List<IdName>), 200)]
    public async Task<ActionResult<List<IdName>>> Grades(CancellationToken ct) => await _messenger.Send(new GetGradesQuery(), ct);


    /// <summary>Active classes under a public-registration academic year.</summary>
    [HttpGet("grades/{gradeId:guid}/groups"), AllowAnonymous]
    [ProducesResponseType(typeof(List<GroupOption>), 200)]
    public async Task<ActionResult<List<GroupOption>>> GroupsForGrade(Guid gradeId, CancellationToken ct) => await _messenger.Send(new GetGroupsForGradeQuery(gradeId), ct);

    /// <summary>Searchable public football-club catalog for registration. `category` is `egyptian` or `international`; the international category contains a curated worldwide shortlist of 150 clubs. Each option includes an API-relative `logoUrl` served by the versioned public assets route.</summary>
    [HttpGet("teams"), AllowAnonymous]
    [ProducesResponseType(typeof(List<FootballTeamOption>), 200)]
    public async Task<ActionResult<List<FootballTeamOption>>> FootballTeams([FromQuery, Required] string category, [FromQuery] string? search, CancellationToken ct) => await _messenger.Send(new GetFootballTeamsQuery(category, search), ct);

    /// <summary>The signed-in user (equivalent of `refreshUser`/`restoreSession` in the app).</summary>
    [HttpGet("me"), Authorize]
    [ProducesResponseType(typeof(AppUserDto), 200)]
    public async Task<ActionResult<AppUserDto>> Me(CancellationToken ct) => await _messenger.Send(new GetMeQuery(), ct);


    /// <summary>Universal personal QR code for the signed-in account (any role).</summary>
    [HttpGet("me/qr"), Authorize]
    [ProducesResponseType(typeof(UserQrDto), 200)]
    public async Task<ActionResult<UserQrDto>> MeQr(CancellationToken ct) => await _messenger.Send(new GetMyQrQuery(), ct);


    /// <summary>Changes the caller's password, clears `mustChangePassword`, and revokes all other sessions.</summary>
    [HttpPost("change-password"), Authorize, EnableRateLimiting("auth")]
    [ProducesResponseType(typeof(AuthResponse), 200)]
    public async Task<ActionResult<AuthResponse>> ChangePassword(ChangePasswordRequest r, CancellationToken ct) => await _messenger.Send(new ChangePasswordCommand(r), ct);


    /// <summary>
    /// Starts a self-service password recovery: issues a 6-digit code valid for 10 minutes (5 attempts).
    /// The answer is the same for unknown accounts; `code` is only returned in demo/testing builds (always "123456"), null in production where it is delivered out of band.
    /// </summary>
    [HttpPost("password-reset/request"), AllowAnonymous, EnableRateLimiting("auth")]
    [ProducesResponseType(typeof(RecoveryCodeDto), 200)]
    public async Task<ActionResult<RecoveryCodeDto>> RequestPasswordReset(RecoveryRequestDto r, CancellationToken ct) => await _messenger.Send(new RequestPasswordResetCommand(r), ct);


    /// <summary>Completes a self-service password recovery with the 6-digit code: validates the new password, bumps the credential version (revoking all sessions) and unlocks the account. Errors: 400 validation (code field when invalid/expired).</summary>
    [HttpPost("password-reset/confirm"), AllowAnonymous, EnableRateLimiting("auth")]
    public async Task<IActionResult> ConfirmPasswordReset(RecoveryConfirmRequest r, CancellationToken ct) => (await _messenger.Send(new ConfirmPasswordResetCommand(r), ct)).ToActionResult();
}
