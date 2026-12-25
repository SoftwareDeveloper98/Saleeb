using System.Text.Json.Nodes;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Content;

namespace Saleeb.Api.Features;

public sealed record VerseReviewRequest(string Decision, string? Comment);
public sealed record VerseOrderRequest(List<Guid> Ids);
public sealed record VerseCopyRequest(Guid ToFamilyId);
public sealed record VerseFallbackRequest(string Value);

/// <summary>Daily verses (family-owned content with an approval workflow). Which verse a family shows now is decided here.</summary>
[ApiController, Route("api/v1/content/verses"), Authorize, Produces("application/json")]
public sealed class DailyVerseController : ControllerBase
{
    private readonly IMessenger _m;

    public DailyVerseController(IMessenger m) => _m = m;

    [HttpGet("families/{familyId:guid}")] public async Task<JsonArray> List(Guid familyId, CancellationToken ct) => await _m.Send(new DailyVerseListRequest(familyId), ct);
    [HttpPost] public async Task<IActionResult> Create(JsonObject b, CancellationToken ct) { var v = await _m.Send(new DailyVerseCreateRequest(b), ct); return Created($"api/v1/content/verses/{v["id"]}", v); }
    [HttpPut("{id:guid}")] public async Task<JsonObject> Update(Guid id, JsonObject b, CancellationToken ct) => await _m.Send(new DailyVerseUpdateRequest(id, b), ct);
    [HttpDelete("{id:guid}")] public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _m.Send(new DailyVerseDeleteRequest(id), ct)).ToActionResult();

    [HttpPost("{id:guid}/submit")] public async Task<JsonObject> Submit(Guid id, CancellationToken ct) => await _m.Send(new DailyVerseMoveRequest(id, "submit", null, null), ct);
    [HttpPost("{id:guid}/review")] public async Task<JsonObject> Review(Guid id, VerseReviewRequest r, CancellationToken ct) => await _m.Send(new DailyVerseMoveRequest(id, r.Decision, r.Decision, r.Comment), ct);
    [HttpPost("{id:guid}/publish")] public async Task<JsonObject> Publish(Guid id, CancellationToken ct) => await _m.Send(new DailyVerseMoveRequest(id, "publish", null, null), ct);
    [HttpPost("{id:guid}/unpublish")] public async Task<JsonObject> Unpublish(Guid id, CancellationToken ct) => await _m.Send(new DailyVerseMoveRequest(id, "unpublish", null, null), ct);
    [HttpPost("{id:guid}/archive")] public async Task<JsonObject> Archive(Guid id, CancellationToken ct) => await _m.Send(new DailyVerseMoveRequest(id, "archive", null, null), ct);
    [HttpPost("{id:guid}/restore")] public async Task<JsonObject> Restore(Guid id, CancellationToken ct) => await _m.Send(new DailyVerseMoveRequest(id, "restore", null, null), ct);
    [HttpPost("{id:guid}/copy")] public async Task<JsonObject> Copy(Guid id, VerseCopyRequest r, CancellationToken ct) => await _m.Send(new DailyVerseCopyRequest(id, r.ToFamilyId), ct);

    [HttpPut("families/{familyId:guid}/order")] public async Task<IActionResult> Reorder(Guid familyId, VerseOrderRequest r, CancellationToken ct) => (await _m.Send(new DailyVerseReorderRequest(familyId, r.Ids), ct)).ToActionResult();
    [HttpGet("families/{familyId:guid}/next-free-start")] public async Task<object> NextFree(Guid familyId, CancellationToken ct) => new { at = await _m.Send(new DailyVerseNextFreeStartRequest(familyId), ct) };
    [HttpGet("families/{familyId:guid}/fallback")] public async Task<object> Fallback(Guid familyId, CancellationToken ct) => new { value = await _m.Send(new DailyVerseFallbackRequest(familyId), ct) };
    [HttpPut("families/{familyId:guid}/fallback")] public async Task<IActionResult> SetFallback(Guid familyId, VerseFallbackRequest r, CancellationToken ct) => (await _m.Send(new DailyVerseSetFallbackRequest(familyId, r.Value), ct)).ToActionResult();

    /// <summary>What the caller's family shows now (admin may preview another family).</summary>
    [HttpGet("current")] public async Task<JsonObject> Current([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new DailyVerseCurrentRequest(familyId), ct);
    [HttpGet("students/{studentId:guid}/current")] public async Task<JsonObject> ForStudent(Guid studentId, CancellationToken ct) => await _m.Send(new DailyVerseCurrentForStudentRequest(studentId), ct);
}
