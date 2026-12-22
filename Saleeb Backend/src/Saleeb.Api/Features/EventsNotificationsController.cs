using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Api.Features;



/// <summary>Family events and registrations.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/events"), Authorize, Produces("application/json")]
public sealed class EventsController : ControllerBase
{
    private readonly IEventsService _svc;
    public EventsController(IEventsService svc) => _svc = svc;


    /// <summary>Events. Students/non-managers: published only. Filters: upcoming=true|false, published (managers). Sort startsAt (default asc for upcoming).</summary>
    [HttpGet, ProducesResponseType(typeof(PagedResult<EventDto>), 200)]
    public async Task<PagedResult<EventDto>> List(Guid familyId, [FromQuery] PageQuery p, [FromQuery] bool? upcoming, [FromQuery] bool? published, CancellationToken ct) => await _svc.List(familyId, p, upcoming, published, ct);


    /// <summary>Creates a draft event (events.create).</summary>
    [HttpPost, ProducesResponseType(typeof(EventDto), 201)]
    public async Task<IActionResult> Create(Guid familyId, EventWrite w, CancellationToken ct) => (await _svc.Create(familyId, w, ct)).ToActionResult();


    /// <summary>Edits an event (events.edit).</summary>
    [HttpPut("{id:guid}"), ProducesResponseType(typeof(EventDto), 200)]
    public async Task<EventDto> Update(Guid familyId, Guid id, EventWrite w, CancellationToken ct) => await _svc.Update(familyId, id, w, ct);


    /// <summary>Publishes (events.publish) or unpublishes an event. Publishing notifies the family's students.</summary>
    [HttpPost("{id:guid}/{op:regex(^(publish|unpublish)$)}")]
    public async Task<IActionResult> Publish(Guid familyId, Guid id, string op, CancellationToken ct) => (await _svc.Publish(familyId, id, op, ct)).ToActionResult();


    /// <summary>Deletes an event (events.delete).</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid familyId, Guid id, CancellationToken ct) => (await _svc.Delete(familyId, id, ct)).ToActionResult();


    /// <summary>Registers the caller (students) for a published, not-yet-finished event. 409 when full or already registered.</summary>
    [HttpPost("{id:guid}/register"), ProducesResponseType(typeof(EventDto), 200)]
    public async Task<EventDto> Register(Guid familyId, Guid id, CancellationToken ct) => await _svc.Register(familyId, id, ct);


    /// <summary>Cancels the caller's registration (idempotent).</summary>
    [HttpDelete("{id:guid}/register")]
    public async Task<IActionResult> Unregister(Guid familyId, Guid id, CancellationToken ct) => (await _svc.Unregister(familyId, id, ct)).ToActionResult();


    /// <summary>Attendees (events.manage_registrations); staff see only those in their scope.</summary>
    [HttpGet("{id:guid}/registrations"), ProducesResponseType(typeof(PagedResult<AttendeeDto>), 200)]
    public async Task<PagedResult<AttendeeDto>> Registrations(Guid familyId, Guid id, [FromQuery] PageQuery p, CancellationToken ct) => await _svc.Registrations(familyId, id, p, ct);


    /// <summary>Archives (hides from students, closes registration) or restores an event (events.edit).</summary>
    [HttpPost("{id:guid}/archive")]
    public async Task<IActionResult> Archive(Guid familyId, Guid id, CancellationToken ct) => (await _svc.Archive(familyId, id, true, ct)).ToActionResult();


    /// <summary>Restores an archived event (events.edit).</summary>
    [HttpPost("{id:guid}/restore")]
    public async Task<IActionResult> Restore(Guid familyId, Guid id, CancellationToken ct) => (await _svc.Archive(familyId, id, false, ct)).ToActionResult();


    /// <summary>Students in the caller's scope who are not registered yet (events.manage_registrations).</summary>
    [HttpGet("{id:guid}/candidates"), ProducesResponseType(typeof(List<EventCandidateDto>), 200)]
    public async Task<List<EventCandidateDto>> Candidates(Guid familyId, Guid id, CancellationToken ct) => await _svc.Candidates(familyId, id, ct);


    /// <summary>Registers a student on their behalf (events.manage_registrations). Capacity and duplicates are enforced; the student is notified.</summary>
    [HttpPost("{id:guid}/registrations")]
    public async Task<IActionResult> AddRegistration(Guid familyId, Guid id, AddRegistrationWrite w, CancellationToken ct) => (await _svc.AddRegistration(familyId, id, w.UserId, ct)).ToActionResult();


    /// <summary>Removes a student's registration (events.manage_registrations).</summary>
    [HttpDelete("{id:guid}/registrations/{userId:guid}")]
    public async Task<IActionResult> RemoveRegistration(Guid familyId, Guid id, Guid userId, CancellationToken ct) => (await _svc.RemoveRegistration(familyId, id, userId, ct)).ToActionResult();


    /// <summary>Marks whether a registered student attended (events.track_attendance).</summary>
    [HttpPut("{id:guid}/registrations/{userId:guid}/attended")]
    public async Task<IActionResult> SetAttended(Guid familyId, Guid id, Guid userId, AttendedWrite w, CancellationToken ct) => (await _svc.SetAttended(familyId, id, userId, w.Attended, ct)).ToActionResult();


    /// <summary>Sends a message to the event's registered students in the caller's scope (events.announce). Returns the number reached.</summary>
    [HttpPost("{id:guid}/announce"), ProducesResponseType(typeof(AnnounceResult), 200)]
    public async Task<AnnounceResult> Announce(Guid familyId, Guid id, EventAnnounceWrite w, CancellationToken ct) => await _svc.Announce(familyId, id, w.Message, ct);


    /// <summary>The event's change log (events.edit), newest first.</summary>
    [HttpGet("{id:guid}/history"), ProducesResponseType(typeof(List<EventLogDto>), 200)]
    public async Task<List<EventLogDto>> History(Guid familyId, Guid id, CancellationToken ct) => await _svc.History(familyId, id, ct);
}



/// <summary>The caller's own notifications and push device tokens.</summary>
[ApiController, Route("api/v1/notifications"), Authorize, Produces("application/json")]
public sealed class NotificationsController : ControllerBase
{
    private readonly INotificationsService _svc;
    public NotificationsController(INotificationsService svc) => _svc = svc;


    /// <summary>The caller's notifications, newest first. Filter: unread=true.</summary>
    [HttpGet, ProducesResponseType(typeof(PagedResult<NotificationDto>), 200)]
    public async Task<PagedResult<NotificationDto>> List([FromQuery] PageQuery p, [FromQuery] bool? unread, CancellationToken ct) => await _svc.List(p, unread, ct);


    /// <summary>Unread count (badge).</summary>
    [HttpGet("unread-count"), ProducesResponseType(typeof(UnreadDto), 200)]
    public async Task<UnreadDto> Unread(CancellationToken ct) => await _svc.Unread(ct);


    /// <summary>Marks one notification as read (only the caller's own; others → 404).</summary>
    [HttpPost("{id:guid}/read")]
    public async Task<IActionResult> Read(Guid id, CancellationToken ct) => (await _svc.Read(id, ct)).ToActionResult();


    /// <summary>Marks all as read.</summary>
    [HttpPost("read-all")]
    public async Task<IActionResult> ReadAll(CancellationToken ct) => (await _svc.ReadAll(ct)).ToActionResult();


    /// <summary>Deletes (soft) one of the caller's notifications.</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _svc.Delete(id, ct)).ToActionResult();


    /// <summary>Registers/refreshes the device push token of the caller (upsert by token; a token moves to the current user).</summary>
    [HttpPut("device-token")]
    public async Task<IActionResult> RegisterToken(DeviceTokenWrite w, CancellationToken ct) => (await _svc.RegisterToken(w, ct)).ToActionResult();


    /// <summary>Unregisters a push token using a JSON body so tokens do not appear in URLs or access logs.</summary>
    [HttpPost("device-token/remove")]
    public async Task<IActionResult> RemoveToken(DeviceTokenDeleteWrite w, CancellationToken ct) => (await _svc.RemoveToken(w.Token, ct)).ToActionResult();

    /// <summary>Legacy query-string removal endpoint; prefer POST device-token/remove to avoid putting tokens in URLs.</summary>
    [HttpDelete("device-token")]
    public async Task<IActionResult> RemoveTokenLegacy([FromQuery, Required] string token, CancellationToken ct) => (await _svc.RemoveToken(token, ct)).ToActionResult();
}
