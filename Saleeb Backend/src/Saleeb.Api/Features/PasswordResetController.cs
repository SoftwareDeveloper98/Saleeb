using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Saleeb.Application.Features;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity;

namespace Saleeb.Api.Features;

/// <summary>Forgotten-password requests: anyone files one (the answer is always the same); the people above the account in the chain process it.</summary>
[ApiController, Route("api/v1/password-resets"), Produces("application/json")]
public sealed class PasswordResetController : ControllerBase
{
    private readonly IMessenger _m;

    public PasswordResetController(IMessenger m) => _m = m;

    /// <summary>Files a request. Always 202, whether or not the account exists or matches the form (no account enumeration).</summary>
    [HttpPost, AllowAnonymous, EnableRateLimiting("auth")]
    public async Task<IActionResult> Submit(ResetSubmit r, CancellationToken ct) { await _m.Send(new PasswordResetSubmitAsyncRequest(r), ct); return Accepted(); }

    [HttpGet, Authorize] public async Task<JsonArray> List([FromQuery] string? status, [FromQuery] string? q, CancellationToken ct) => await _m.Send(new PasswordResetListAsyncRequest(status, q), ct);
    [HttpGet("pending-count"), Authorize] public async Task<object> Pending(CancellationToken ct) => new { count = await _m.Send(new PasswordResetPendingCountAsyncRequest(), ct) };
    [HttpGet("{id:guid}"), Authorize] public async Task<JsonObject> Detail(Guid id, CancellationToken ct) => await _m.Send(new PasswordResetDetailAsyncRequest(id), ct);
    [HttpGet("{id:guid}/history"), Authorize] public async Task<JsonArray> History(Guid id, CancellationToken ct) => await _m.Send(new PasswordResetHistoryAsyncRequest(id), ct);
    [HttpPost("{id:guid}/review"), Authorize] public async Task<IActionResult> Review(Guid id, CancellationToken ct) => (await _m.Send(new PasswordResetStartReviewAsyncRequest(id), ct)).ToActionResult();
    [HttpPost("{id:guid}/approve"), Authorize] public async Task<IActionResult> Approve(Guid id, CancellationToken ct) => (await _m.Send(new PasswordResetApproveAsyncRequest(id), ct)).ToActionResult();
    [HttpPost("{id:guid}/reject"), Authorize] public async Task<IActionResult> Reject(Guid id, ResetReject r, CancellationToken ct) => (await _m.Send(new PasswordResetRejectAsyncRequest(id, r.Note), ct)).ToActionResult();
    [HttpPost("{id:guid}/cancel"), Authorize] public async Task<IActionResult> Cancel(Guid id, CancellationToken ct) => (await _m.Send(new PasswordResetCancelAsyncRequest(id), ct)).ToActionResult();
    [HttpPost("{id:guid}/notes"), Authorize] public async Task<IActionResult> Note(Guid id, ResetNoteRequest r, CancellationToken ct) => (await _m.Send(new PasswordResetAddNoteAsyncRequest(id, r.Text), ct)).ToActionResult();
    [HttpPost("{id:guid}/set-password"), Authorize, EnableRateLimiting("auth")] public async Task<IActionResult> SetPassword(Guid id, ResetSetPassword r, CancellationToken ct) => (await _m.Send(new PasswordResetSetPasswordAsyncRequest(id, r.Password), ct)).ToActionResult();
    /// <summary>Generates a temporary password and returns it ONCE (it is never stored in clear text).</summary>
    [HttpPost("{id:guid}/temporary"), Authorize, EnableRateLimiting("auth")] public async Task<object> Temporary(Guid id, CancellationToken ct) => new { password = await _m.Send(new PasswordResetGenerateTemporaryAsyncRequest(id), ct) };
}
