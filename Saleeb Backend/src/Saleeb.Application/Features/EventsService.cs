using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IEventsService
{
    Task<PagedResult<EventDto>> List(Guid familyId, PageQuery p, bool? upcoming, bool? published, CancellationToken ct);
    Task<ApiResult> Create(Guid familyId, EventWrite w, CancellationToken ct);
    Task<EventDto> Update(Guid familyId, Guid id, EventWrite w, CancellationToken ct);
    Task<ApiResult> Publish(Guid familyId, Guid id, string op, CancellationToken ct);
    Task<ApiResult> Delete(Guid familyId, Guid id, CancellationToken ct);
    Task<EventDto> Register(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> Unregister(Guid familyId, Guid id, CancellationToken ct);
    Task<PagedResult<AttendeeDto>> Registrations(Guid familyId, Guid id, PageQuery p, CancellationToken ct);
    Task<ApiResult> Archive(Guid familyId, Guid id, bool archived, CancellationToken ct);
    Task<List<EventCandidateDto>> Candidates(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> AddRegistration(Guid familyId, Guid id, Guid userId, CancellationToken ct);
    Task<ApiResult> RemoveRegistration(Guid familyId, Guid id, Guid userId, CancellationToken ct);
    Task<ApiResult> SetAttended(Guid familyId, Guid id, Guid userId, bool attended, CancellationToken ct);
    Task<AnnounceResult> Announce(Guid familyId, Guid id, string message, CancellationToken ct);
    Task<List<EventLogDto>> History(Guid familyId, Guid id, CancellationToken ct);
}

public sealed class EventsService : ServiceBase, IEventsService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;
 private readonly INotifier _n;
 private readonly IClock _clock;

    public EventsService(IAppDbContext db, IAccessService a, INotifier n, IClock c) { _db = db; _a = a; _n = n; _clock = c; }

    public async Task<PagedResult<EventDto>> List(Guid familyId, PageQuery p, bool? upcoming, bool? published, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct); var me = s.UserId; var now = _clock.UtcNow;
        var manage = !s.IsStudent && await _a.CanPermitAsync("events.edit", familyId, ct);
        if (!s.IsStudent) await _a.RequirePermissionAsync("events.view", familyId, ct);
        var q = _db.Events.AsNoTracking().Where(e => e.FamilyId == familyId);
        if (!manage) q = q.Where(e => e.Published && !e.Archived); else if (published.HasValue) q = q.Where(e => e.Published == published);
        if (upcoming == true) q = q.Where(e => (e.EndsAt ?? e.StartsAt) >= now); else if (upcoming == false) q = q.Where(e => (e.EndsAt ?? e.StartsAt) < now);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(e => EF.Functions.Like(e.Title, Text.Like(p.Q!), "\\") || (e.TitleEn != null && EF.Functions.Like(e.TitleEn, Text.Like(p.Q!), "\\")));
        q = upcoming == false || p.Desc ? q.OrderByDescending(e => e.StartsAt) : q.OrderBy(e => e.StartsAt);
        return await q.ToPagedAsync(p, e => new EventDto(e.Id, e.FamilyId, e.Title, e.Description, e.Location, e.Image, e.StartsAt, e.EndsAt, e.Capacity, e.Published, _db.EventRegistrations.Count(r => r.EventId == e.Id), _db.EventRegistrations.Any(r => r.EventId == e.Id && r.UserId == me), e.Archived, _db.EventRegistrations.Count(r => r.EventId == e.Id && r.Attended), e.TitleEn, e.DescriptionEn, e.LocationEn), ct);
    }

    public async Task<ApiResult> Create(Guid familyId, EventWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.create", familyId, ct);
        if (w.EndsAt.HasValue && w.EndsAt <= w.StartsAt) throw ApiException.Validation("endsAt", "End must be after start.");
        var e = new FamilyEvent { FamilyId = familyId, Title = w.Title.Trim(), TitleEn = string.IsNullOrWhiteSpace(w.TitleEn) ? null : w.TitleEn.Trim(), Description = w.Description, DescriptionEn = w.DescriptionEn, Location = w.Location, LocationEn = w.LocationEn, Image = MediaReference.Validate(w.Image, "image"), StartsAt = w.StartsAt.ToUniversalTime(), EndsAt = w.EndsAt?.ToUniversalTime(), Capacity = w.Capacity, CreatedBy = _a.UserId };
        _db.Events.Add(e); Log(familyId, e.Id, "created", e.Title); await _db.SaveChangesAsync(ct);
        return Created("", new EventDto(e.Id, familyId, e.Title, e.Description, e.Location, e.Image, e.StartsAt, e.EndsAt, e.Capacity, e.Published, 0, false, e.Archived, 0, e.TitleEn, e.DescriptionEn, e.LocationEn));
    }


    private async Task<FamilyEvent> Load(Guid familyId, Guid id, CancellationToken ct) => await _db.Events.FirstOrDefaultAsync(e => e.Id == id && e.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Event");

    public async Task<EventDto> Update(Guid familyId, Guid id, EventWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.edit", familyId, ct);
        if (w.EndsAt.HasValue && w.EndsAt <= w.StartsAt) throw ApiException.Validation("endsAt", "End must be after start.");
        var e = await Load(familyId, id, ct);
        var reg = await _db.EventRegistrations.CountAsync(r => r.EventId == id, ct);
        if (w.Capacity.HasValue && w.Capacity < reg) throw ApiException.Conflict("Capacity is below the current registrations.", "capacity_too_low");
        e.Title = w.Title.Trim(); e.Description = w.Description; e.Location = w.Location; e.Image = MediaReference.Validate(w.Image, "image"); e.StartsAt = w.StartsAt.ToUniversalTime(); e.EndsAt = w.EndsAt?.ToUniversalTime(); e.Capacity = w.Capacity; e.UpdatedBy = _a.UserId;
        if (w.TitleEn != null) e.TitleEn = string.IsNullOrWhiteSpace(w.TitleEn) ? null : w.TitleEn.Trim();
        if (w.DescriptionEn != null) e.DescriptionEn = w.DescriptionEn;
        if (w.LocationEn != null) e.LocationEn = w.LocationEn;
        Log(familyId, e.Id, "edited", e.Title);
        await _db.SaveChangesAsync(ct);
        return new EventDto(e.Id, familyId, e.Title, e.Description, e.Location, e.Image, e.StartsAt, e.EndsAt, e.Capacity, e.Published, reg, false, e.Archived, 0, e.TitleEn, e.DescriptionEn, e.LocationEn);
    }

    public async Task<ApiResult> Publish(Guid familyId, Guid id, string op, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.publish", familyId, ct);
        var e = await Load(familyId, id, ct); var was = e.Published; e.Published = op == "publish"; if (was != e.Published) Log(familyId, e.Id, e.Published ? "published" : "unpublished", e.Title); await _db.SaveChangesAsync(ct);
        if (e.Published && !was)
        {
            var students = await _db.FamilyMembers.Where(m => m.FamilyId == familyId && m.RoleInFamily == Roles.Student && _db.Users.Any(u => u.Id == m.UserId && u.Status == "active")).Select(m => m.UserId).Take(5000).ToListAsync(ct);
            await _n.SendManyAsync(students.Select(u => new NotificationMessage(u, "فعالية جديدة", e.Title, "event", $"/events/{e.Id}", "New event", e.TitleEn ?? e.Title)), ct);
        }
        return NoContent();
    }

    public async Task<ApiResult> Delete(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.delete", familyId, ct);
        var e = await Load(familyId, id, ct); e.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<EventDto> Register(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var me = _a.UserId; var now = _clock.UtcNow;
        var e = await Load(familyId, id, ct);
        if (!e.Published || e.Archived) throw ApiException.NotFound("Event");
        if ((e.EndsAt ?? e.StartsAt) < now) throw ApiException.Conflict("The event is over.", "event_over");
        if (await _db.EventRegistrations.AnyAsync(r => r.EventId == id && r.UserId == me, ct)) throw ApiException.Conflict("Already registered.", "already_registered");
        if (e.Capacity.HasValue && await _db.EventRegistrations.CountAsync(r => r.EventId == id, ct) >= e.Capacity) throw ApiException.Conflict("The event is full.", "event_full");
        _db.EventRegistrations.Add(new EventRegistration { EventId = id, UserId = me, CreatedBy = me }); Log(familyId, id, "registered", me.ToString());
        try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { throw ApiException.Conflict("Already registered.", "already_registered"); }
        var n = await _db.EventRegistrations.CountAsync(r => r.EventId == id, ct);
        return new EventDto(e.Id, familyId, e.Title, e.Description, e.Location, e.Image, e.StartsAt, e.EndsAt, e.Capacity, e.Published, n, true, e.Archived, 0, e.TitleEn, e.DescriptionEn, e.LocationEn);
    }

    public async Task<ApiResult> Unregister(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await Load(familyId, id, ct); var me = _a.UserId;
        if (await _db.EventRegistrations.IgnoreQueryFilters().Where(r => r.EventId == id && r.UserId == me).ExecuteDeleteAsync(ct) > 0) { Log(familyId, id, "unregistered", me.ToString()); await _db.SaveChangesAsync(ct); }
        return NoContent();
    }

    public async Task<PagedResult<AttendeeDto>> Registrations(Guid familyId, Guid id, PageQuery p, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.manage_registrations", familyId, ct); await Load(familyId, id, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        return await _db.EventRegistrations.Where(r => r.EventId == id && ids.Contains(r.UserId)).OrderBy(r => r.CreatedAt).ToPagedAsync(p, r => new AttendeeDto(r.UserId, _db.Users.Where(u => u.Id == r.UserId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", r.CreatedAt, r.Attended), ct);
    }

    private void Log(Guid fam, Guid id, string action, string detail) => _db.ContentAudits.Add(new ContentAuditRec { Kind = "event", ContentId = id.ToString(), FamilyId = fam, ActorId = _a.UserId, Action = action, Detail = detail, CreatedBy = _a.UserId });

    public async Task<ApiResult> Archive(Guid familyId, Guid id, bool archived, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.edit", familyId, ct);
        var e = await Load(familyId, id, ct);
        if (e.Archived != archived) { e.Archived = archived; Log(familyId, id, archived ? "archived" : "restored", e.Title); await _db.SaveChangesAsync(ct); }
        return NoContent();
    }

    public async Task<List<EventCandidateDto>> Candidates(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.manage_registrations", familyId, ct); await Load(familyId, id, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var reg = _db.EventRegistrations.Where(r => r.EventId == id).Select(r => r.UserId);
        return await _db.Users.Where(u => ids.Contains(u.Id) && !reg.Contains(u.Id) && u.Status == "active").OrderBy(u => u.FullName).Select(u => new EventCandidateDto(u.Id, u.DisplayName ?? u.FullName)).Take(500).ToListAsync(ct);
    }

    public async Task<ApiResult> AddRegistration(Guid familyId, Guid id, Guid userId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.manage_registrations", familyId, ct);
        var e = await Load(familyId, id, ct);
        if (e.Archived) throw ApiException.Conflict("The event is archived.", "event_archived");
        await _a.EnsureStudentAsync(userId, familyId, ct);
        if (await _db.EventRegistrations.AnyAsync(r => r.EventId == id && r.UserId == userId, ct)) throw ApiException.Conflict("Already registered.", "already_registered");
        if (e.Capacity.HasValue && await _db.EventRegistrations.CountAsync(r => r.EventId == id, ct) >= e.Capacity) throw ApiException.Conflict("The event is full.", "event_full");
        _db.EventRegistrations.Add(new EventRegistration { EventId = id, UserId = userId, CreatedBy = _a.UserId }); Log(familyId, id, "registered", userId.ToString());
        await _db.SaveChangesAsync(ct);
        await _n.SendAsync(userId, "تم تسجيلك في فعالية", e.Title, "event", ct, $"/events/{id}", "You are registered for an event", e.TitleEn ?? e.Title);
        return NoContent();
    }

    public async Task<ApiResult> RemoveRegistration(Guid familyId, Guid id, Guid userId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.manage_registrations", familyId, ct); await Load(familyId, id, ct);
        await _a.EnsureStudentAsync(userId, familyId, ct);
        var r = await _db.EventRegistrations.FirstOrDefaultAsync(x => x.EventId == id && x.UserId == userId, ct) ?? throw ApiException.NotFound("Registration");
        r.IsDeleted = true; Log(familyId, id, "unregistered", userId.ToString());
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> SetAttended(Guid familyId, Guid id, Guid userId, bool attended, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.track_attendance", familyId, ct);
        var e = await Load(familyId, id, ct);
        await _a.EnsureStudentAsync(userId, familyId, ct);
        var r = await _db.EventRegistrations.FirstOrDefaultAsync(x => x.EventId == id && x.UserId == userId, ct) ?? throw ApiException.NotFound("Registration");
        if (r.Attended != attended) { r.Attended = attended; r.AttendedAt = attended ? _clock.UtcNow : null; Log(familyId, id, "attended", userId + ":" + (attended ? "yes" : "no")); await _db.SaveChangesAsync(ct); }
        return NoContent();
    }

    public async Task<AnnounceResult> Announce(Guid familyId, Guid id, string message, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.announce", familyId, ct);
        var e = await Load(familyId, id, ct);
        if (string.IsNullOrWhiteSpace(message)) throw ApiException.Validation("message", "The message is empty.");
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var users = await _db.EventRegistrations.Where(r => r.EventId == id && ids.Contains(r.UserId)).Select(r => r.UserId).ToListAsync(ct);
        await _n.SendManyAsync(users.Select(u => new NotificationMessage(u, e.Title, message.Trim(), "event", $"/events/{id}", e.TitleEn ?? e.Title, message.Trim())), ct);
        Log(familyId, id, "announced", message.Trim()); await _db.SaveChangesAsync(ct);
        return new AnnounceResult(users.Count);
    }

    public async Task<List<EventLogDto>> History(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("events.edit", familyId, ct); await Load(familyId, id, ct);
        var key = id.ToString();
        var rows = await _db.ContentAudits.AsNoTracking().Where(l => l.Kind == "event" && l.FamilyId == familyId && l.ContentId == key).OrderByDescending(l => l.CreatedAt).Take(500).ToListAsync(ct);
        var actors = rows.Select(l => l.ActorId).Distinct().ToList();
        var names = await _db.Users.Where(u => actors.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        return rows.Select(l => new EventLogDto(l.CreatedAt, names.GetValueOrDefault(l.ActorId, ""), l.Action, l.Detail)).ToList();
    }
}
