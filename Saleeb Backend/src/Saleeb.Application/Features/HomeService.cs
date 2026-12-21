using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Saleeb.Application.Features;

public interface IHomeService
{
    Task<StudentHomeDto> Me(Guid familyId, CancellationToken ct);
    Task<HomeConfigDto> Draft(Guid familyId, CancellationToken ct);
    Task<HomeConfigDto> SaveDraft(Guid familyId, HomeWrite w, CancellationToken ct);
    Task<HomeConfigDto> Publish(Guid familyId, CancellationToken ct);
    Task<PagedResult<HomeHistoryDto>> History(Guid familyId, PageQuery p, CancellationToken ct);
    Task<HomeConfigDto> Restore(Guid familyId, Guid id, CancellationToken ct);
    Task<HomeHistoryDto> HistoryItem(Guid familyId, Guid id, CancellationToken ct);
    Task<HomeWorkflowDto> Workflow(Guid familyId, CancellationToken ct);
    Task<HomeWorkflowDto> Submit(Guid familyId, CancellationToken ct);
    Task<HomeWorkflowDto> Review(Guid familyId, string decision, string? comment, CancellationToken ct);
    Task<HomeWorkflowDto> PublishAt(Guid familyId, DateTime? at, CancellationToken ct);
    Task<HomeWorkflowDto> CancelSchedule(Guid familyId, CancellationToken ct);
    Task<HomeWorkflowDto> Unpublish(Guid familyId, CancellationToken ct);
    Task<HomeConfigDto> ResetToDefault(Guid familyId, CancellationToken ct);
    Task<HomeConfigDto> CopyFrom(Guid toFamilyId, Guid fromFamilyId, CancellationToken ct);
    Task<List<HomeRefOptionDto>> Options(string source, CancellationToken ct);
    Task<HomeResolvedDto?> Resolve(string source, string refId, CancellationToken ct);
}

public sealed class HomeService : ServiceBase, IHomeService
{
    private const int MaxJsonBytes = 256 * 1024;

    private readonly IAppDbContext _db;
 private readonly IAccessService _a;
 private readonly IClock _clock;
    private readonly ContentAccess _acc; private readonly ContentStore _store;

    public HomeService(IAppDbContext db, IAccessService a, IClock c, ContentAccess acc, ContentStore store) { _db = db; _a = a; _clock = c; _acc = acc; _store = store; }


    private static JsonElement Parse(string json) => JsonDocument.Parse(json).RootElement.Clone();

    private static string Validate(JsonElement sections)
    {
        if (sections.ValueKind != JsonValueKind.Array) throw ApiException.Validation("sections", "Sections must be a JSON array.");
        var raw = sections.GetRawText();
        if (raw.Length > MaxJsonBytes) throw ApiException.Validation("sections", "Sections payload is too large.");
        if (sections.GetArrayLength() > 100) throw ApiException.Validation("sections", "Too many sections (max 100).");
        return raw;
    }

    public async Task<StudentHomeDto> Me(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await SettleAsync(familyId, ct); var s = await _a.ScopeAsync(ct); var me = s.UserId; var now = _clock.UtcNow; var gs = s.GroupIds;
        var pub = await _db.HomeConfigs.Where(h => h.FamilyId == familyId && h.Status == "published").Select(h => h.SectionsJson).FirstOrDefaultAsync(ct) ?? "[]";
        var events = await _db.Events.Where(e => e.FamilyId == familyId && e.Published && (e.EndsAt ?? e.StartsAt) >= now).OrderBy(e => e.StartsAt).Take(3)
            .Select(e => new EventDto(e.Id, e.FamilyId, e.Title, e.Description, e.Location, e.Image, e.StartsAt, e.EndsAt, e.Capacity, e.Published, _db.EventRegistrations.Count(r => r.EventId == e.Id), _db.EventRegistrations.Any(r => r.EventId == e.Id && r.UserId == me), false, 0, e.TitleEn, e.DescriptionEn, e.LocationEn)).ToListAsync(ct);
        var next = await _db.AttendanceSessions.Where(x => x.FamilyId == familyId && x.ScheduledAt >= now && gs.Contains(x.GroupId)).OrderBy(x => x.ScheduledAt).Select(x => new { x.ScheduledAt, x.Title, x.TitleEn }).FirstOrDefaultAsync(ct);
        return new StudentHomeDto(Parse(pub),
            await _db.CurrencyTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me).SumAsync(t => (int?)t.Amount, ct) ?? 0,
            await _db.PointsTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me).SumAsync(t => (int?)t.Amount, ct) ?? 0,
            await _db.Challenges.CountAsync(c => c.FamilyId == familyId && c.Status == "active" && c.StartsAt <= now && c.EndsAt > now && (c.GroupId == null || gs.Contains(c.GroupId.Value)), ct),
            await _db.Competitions.CountAsync(c => c.FamilyId == familyId && c.Status == "active" && c.StartsAt <= now && c.EndsAt > now && (c.GroupId == null || gs.Contains(c.GroupId.Value)), ct),
            await _db.Notifications.CountAsync(n => n.UserId == me && n.ReadAt == null, ct), events, next?.ScheduledAt, next?.Title, next?.TitleEn);
    }

    public async Task<HomeConfigDto> Draft(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.view", familyId, ct);
        var d = await _db.HomeConfigs.FirstOrDefaultAsync(h => h.FamilyId == familyId && h.Status == "draft", ct);
        if (d == null)
        {
            var pub = await _db.HomeConfigs.Where(h => h.FamilyId == familyId && h.Status == "published").Select(h => h.SectionsJson).FirstOrDefaultAsync(ct) ?? "[]";
            d = new HomeConfig { FamilyId = familyId, Status = "draft", SectionsJson = pub, CreatedBy = _a.UserId };
            _db.HomeConfigs.Add(d); await _db.SaveChangesAsync(ct);
        }
        return new HomeConfigDto(familyId, d.Status, Parse(d.SectionsJson), d.PublishedAt, d.UpdatedAt ?? d.CreatedAt);
    }

    public async Task<HomeConfigDto> SaveDraft(Guid familyId, HomeWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.edit", familyId, ct);
        var raw = Validate(w.Sections);
        var d = await _db.HomeConfigs.FirstOrDefaultAsync(h => h.FamilyId == familyId && h.Status == "draft", ct);
        if (d == null) { d = new HomeConfig { FamilyId = familyId, Status = "draft", CreatedBy = _a.UserId }; _db.HomeConfigs.Add(d); }
        d.SectionsJson = raw; d.UpdatedBy = _a.UserId;
        var wf = await Wf(familyId, ct); var admin = (await _a.ScopeAsync(ct)).IsAdmin;
        var after = ContentWorkflow.AfterEdit(wf.Status, await _store.PolicyAsync(familyId, ct), admin);
        if (after == "published") after = "draft"; // the draft now differs from what is live
        if (after != wf.Status) { wf = wf with { Status = after, Step = 0 }; await SaveWf(familyId, wf, ct); }
        await _db.SaveChangesAsync(ct);
        return new HomeConfigDto(familyId, d.Status, Parse(d.SectionsJson), d.PublishedAt, d.UpdatedAt ?? d.CreatedAt);
    }

    public async Task<HomeConfigDto> Publish(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.publish", familyId, ct);
        await SettleAsync(familyId, ct);
        var dto = await PublishAt(familyId, null, ct);
        var live = await _db.HomeConfigs.FirstAsync(h => h.FamilyId == familyId && h.Status == "published", ct);
        return new HomeConfigDto(familyId, "published", Parse(live.SectionsJson), live.PublishedAt, live.PublishedAt ?? _clock.UtcNow);
    }

    // ---------------------------------------------------------------- workflow (same state machine as the other managed content)
    private sealed record Wfs(string Status, int Step, string? SubmittedBy, JsonArray Notes);

    private async Task<Wfs> Wf(Guid familyId, CancellationToken ct)
    {
        var o = await _store.SettingAsync(familyId, "home.workflow", ct);
        return new(o["status"]?.GetValue<string>() ?? "draft", o["step"]?.GetValue<int>() ?? 0, o["submittedBy"]?.GetValue<string>(), o["notes"] as JsonArray ?? new JsonArray());
    }

    private Task SaveWf(Guid familyId, Wfs w, CancellationToken ct) =>
        _store.SetSettingAsync(familyId, "home.workflow", new JsonObject { ["status"] = w.Status, ["step"] = w.Step, ["submittedBy"] = w.SubmittedBy, ["notes"] = JsonNode.Parse(w.Notes.ToJsonString()) }, ct);

    private async Task<HomeWorkflowDto> Dto(Guid familyId, CancellationToken ct)
    {
        var w = await Wf(familyId, ct); var sch = await _store.SettingAsync(familyId, "home.scheduled", ct);
        DateTime? at = sch["at"] is JsonValue v && v.TryGetValue<string>(out var t) && DateTime.TryParse(t, null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var d) ? d : null;
        var notes = w.Notes.OfType<JsonObject>().Select(n => new HomeNoteDto(n["byId"]?.GetValue<string>() ?? "", DateTime.TryParse(n["at"]?.GetValue<string>(), null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var x) ? x : default, n["decision"]?.GetValue<string>() ?? "", n["text"]?.GetValue<string>() ?? "")).ToList();
        return new HomeWorkflowDto(w.Status, w.Step, w.SubmittedBy, notes, at);
    }

    /// <summary>Promotes a due scheduled layout, so every device agrees without a timer.</summary>
    private async Task SettleAsync(Guid familyId, CancellationToken ct)
    {
        var sch = await _store.SettingAsync(familyId, "home.scheduled", ct);
        if (sch["at"] == null || !DateTime.TryParse(sch["at"]!.GetValue<string>(), null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var at) || at > _clock.UtcNow) return;
        var json = sch["sections"]!.ToJsonString();
        await PublishJson(familyId, json, ct, at);
        await _store.SetSettingAsync(familyId, "home.scheduled", new JsonObject(), ct);
        var w = await Wf(familyId, ct);
        if (w.Status == "scheduled") await SaveWf(familyId, w with { Status = "published" }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, "home_publish", "scheduled", "published", "scheduled publish");
        await _db.SaveChangesAsync(ct);
    }

    public async Task<HomeWorkflowDto> Workflow(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _acc.RequireAsync(ContentAccess.Home, "view", familyId, ct); await SettleAsync(familyId, ct);
        return await Dto(familyId, ct);
    }

    private async Task<(HomeConfig draft, Wfs wf)> DraftAndWf(Guid familyId, CancellationToken ct)
    {
        var d = await _db.HomeConfigs.FirstOrDefaultAsync(h => h.FamilyId == familyId && h.Status == "draft", ct);
        if (d == null) { await Draft(familyId, ct); d = await _db.HomeConfigs.FirstAsync(h => h.FamilyId == familyId && h.Status == "draft", ct); }
        return (d, await Wf(familyId, ct));
    }

    public async Task<HomeWorkflowDto> Submit(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _acc.RequireAsync(ContentAccess.Home, "submit", familyId, ct);
        var (_, w) = await DraftAndWf(familyId, ct); var policy = await _store.PolicyAsync(familyId, ct);
        var r = ContentWorkflow.Apply(w.Status, WorkflowAction.Submit, policy, w.Step, (await _a.ScopeAsync(ct)).IsAdmin, true, true);
        if (!r.Ok) throw ApiException.Validation("status", r.ErrorKey!);
        await SaveWf(familyId, w with { Status = r.Status!, Step = 0, SubmittedBy = _a.UserId.ToString() }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, "home_submit", w.Status, r.Status);
        await _db.SaveChangesAsync(ct); return await Dto(familyId, ct);
    }

    public async Task<HomeWorkflowDto> Review(Guid familyId, string decision, string? comment, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _acc.RequireAsync(ContentAccess.Home, "review", familyId, ct);
        var act = decision switch { "approve" => WorkflowAction.Approve, "reject" => WorkflowAction.Reject, "requestChanges" => WorkflowAction.RequestChanges, _ => throw ApiException.Validation("decision", "Decision must be approve, reject or requestChanges.") };
        var (_, w) = await DraftAndWf(familyId, ct); var admin = (await _a.ScopeAsync(ct)).IsAdmin; var me = _a.UserId; var policy = await _store.PolicyAsync(familyId, ct);
        if (!admin && w.SubmittedBy == me.ToString()) throw ApiException.Validation("status", "content.err.ownSubmission");
        var wanted = policy.RoleAt(w.Step);
        var r = ContentWorkflow.Apply(w.Status, act, policy, w.Step, admin, true, wanted == null || wanted == _a.Role);
        if (!r.Ok) throw ApiException.Validation("status", r.ErrorKey!);
        var txt = (comment ?? "").Trim(); if (txt.Length > 1000) txt = txt[..1000];
        w.Notes.Add(new JsonObject { ["byId"] = me.ToString(), ["at"] = _clock.UtcNow.ToString("O"), ["decision"] = decision, ["text"] = txt });
        await SaveWf(familyId, w with { Status = r.Status!, Step = r.Step }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, "home_review_" + decision, w.Status, r.Status);
        await _db.SaveChangesAsync(ct); return await Dto(familyId, ct);
    }

    public async Task<HomeWorkflowDto> PublishAt(Guid familyId, DateTime? at, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.publish", familyId, ct);
        var later = at != null && at.Value.ToUniversalTime() > _clock.UtcNow;
        if (later) await _acc.RequireAsync(ContentAccess.Home, "schedule", familyId, ct);
        var (d, w) = await DraftAndWf(familyId, ct);
        var admin = (await _a.ScopeAsync(ct)).IsAdmin; var policy = await _store.PolicyAsync(familyId, ct);
        var from = w.Status is "published" or "scheduled" ? "approved" : w.Status; // already-approved content may be published again
        var r = ContentWorkflow.Apply(from, WorkflowAction.Publish, policy, w.Step, admin, !later, true);
        if (!r.Ok) throw ApiException.Validation("status", r.ErrorKey!);
        Validate(Parse(d.SectionsJson));
        if (later)
        {
            await _store.SetSettingAsync(familyId, "home.scheduled", new JsonObject { ["at"] = at!.Value.ToUniversalTime().ToString("O"), ["sections"] = JsonNode.Parse(d.SectionsJson), ["by"] = _a.UserId.ToString() }, ct);
        }
        else
        {
            await PublishJson(familyId, d.SectionsJson, ct);
            await _store.SetSettingAsync(familyId, "home.scheduled", new JsonObject(), ct);
        }
        await SaveWf(familyId, w with { Status = r.Status!, Step = 0 }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, later ? "home_schedule" : "home_publish", w.Status, r.Status, later ? at!.Value.ToString("O") : "");
        await _db.SaveChangesAsync(ct); return await Dto(familyId, ct);
    }

    public async Task<HomeWorkflowDto> CancelSchedule(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.publish", familyId, ct);
        await _store.SetSettingAsync(familyId, "home.scheduled", new JsonObject(), ct);
        var w = await Wf(familyId, ct);
        if (w.Status == "scheduled") await SaveWf(familyId, w with { Status = "approved" }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, "home_unschedule");
        await _db.SaveChangesAsync(ct); return await Dto(familyId, ct);
    }

    public async Task<HomeWorkflowDto> Unpublish(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.publish", familyId, ct);
        var live = await _db.HomeConfigs.FirstOrDefaultAsync(h => h.FamilyId == familyId && h.Status == "published", ct);
        if (live != null) { live.SectionsJson = "[]"; live.PublishedAt = null; live.PublishedBy = null; }
        await _store.SetSettingAsync(familyId, "home.scheduled", new JsonObject(), ct);
        var w = await Wf(familyId, ct);
        await SaveWf(familyId, w with { Status = "draft", Step = 0 }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, "home_unpublish", w.Status, "draft");
        await _db.SaveChangesAsync(ct); return await Dto(familyId, ct);
    }

    public async Task<HomeConfigDto> ResetToDefault(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _acc.RequireAsync(ContentAccess.Home, "edit", familyId, ct); await _acc.RequireAsync(ContentAccess.Home, "manage_layout", familyId, ct);
        // the shipped default is stored as the raw sections array
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == "home.default", ct);
        var json = row?.Json ?? "[]";
        var dto = await SaveDraft(familyId, new HomeWrite(Parse(json)), ct);
        await SaveWf(familyId, (await Wf(familyId, ct)) with { Status = "draft", Step = 0 }, ct);
        await _store.LogAsync("homeLayout", "layout", familyId, "home_reset");
        await _db.SaveChangesAsync(ct); return dto;
    }

    public async Task<HomeConfigDto> CopyFrom(Guid toFamilyId, Guid fromFamilyId, CancellationToken ct)
    {
        if (!(await _a.ScopeAsync(ct)).IsAdmin) throw ApiException.Forbidden();
        if (toFamilyId == fromFamilyId || !await _db.Families.AnyAsync(f => f.Id == toFamilyId, ct) || !await _db.Families.AnyAsync(f => f.Id == fromFamilyId, ct)) throw ApiException.Validation("fromFamilyId", "Pick another existing family.");
        var live = await _db.HomeConfigs.Where(h => h.FamilyId == fromFamilyId && h.Status == "published").Select(h => h.SectionsJson).FirstOrDefaultAsync(ct) ?? "[]";
        // new independent draft in the target; nothing is shared, nothing goes live
        var dto = await SaveDraft(toFamilyId, new HomeWrite(Parse(live)), ct);
        await SaveWf(toFamilyId, (await Wf(toFamilyId, ct)) with { Status = "draft", Step = 0 }, ct);
        await _store.LogAsync("homeLayout", "layout", toFamilyId, "home_copy", detail: "from " + fromFamilyId);
        await _db.SaveChangesAsync(ct); return dto;
    }

    private static string Clip(string? t) { t ??= ""; return t.Length <= 60 ? t : t[..58] + "…"; }

    /// <summary>What can be featured: the caller's own family (the administrator: every family).</summary>
    public async Task<List<HomeRefOptionDto>> Options(string source, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden();
        var fams = s.IsAdmin ? await _db.Families.Select(f => f.Id).ToListAsync(ct) : s.FamilyIds.ToList();
        foreach (var f in fams.ToList()) if (!await _acc.CanAsync(ContentAccess.Home, "view", f, ct)) fams.Remove(f);
        if (fams.Count == 0 && source != "families") throw ApiException.Forbidden();
        switch (source)
        {
            case "posts":
                return (await (from p in _db.Posts join u in _db.Users on p.AuthorId equals u.Id where fams.Contains(p.FamilyId) && p.Status == "published" orderby p.CreatedAt descending select new { p.Id, p.Text, Name = u.DisplayName ?? u.FullName }).Take(100).ToListAsync(ct)).Select(x => new HomeRefOptionDto(x.Id.ToString(), Clip(x.Text), x.Name)).ToList();
            case "events":
                return (await _db.Events.Where(e => fams.Contains(e.FamilyId) && e.Published && !e.Archived).OrderBy(e => e.StartsAt).Take(100).Select(e => new { e.Id, e.Title, e.Location }).ToListAsync(ct)).Select(e => new HomeRefOptionDto(e.Id.ToString(), e.Title, e.Location ?? "")).ToList();
            case "users":
                return (await (from m in _db.FamilyMembers join u in _db.Users on m.UserId equals u.Id where fams.Contains(m.FamilyId) && u.Status == "active" orderby u.FullName select new { u.Id, Name = u.DisplayName ?? u.FullName, m.RoleInFamily }).Take(300).ToListAsync(ct)).Select(u => new HomeRefOptionDto(u.Id.ToString(), u.Name, u.RoleInFamily == Roles.Student ? "student" : "staff")).ToList();
            case "families":
                return (await _db.Families.Where(f => f.Enabled).OrderBy(f => f.Name).Select(f => new { f.Id, f.Name, f.Tagline }).ToListAsync(ct)).Select(f => new HomeRefOptionDto(f.Id.ToString(), f.Name, f.Tagline ?? "")).ToList();
            default: throw ApiException.Validation("source", "Source must be posts, events, users or families.");
        }
    }

    /// <summary>Resolves a featured reference from live data. The family comes from the item itself and must be one the caller may see.</summary>
    public async Task<HomeResolvedDto?> Resolve(string source, string refId, CancellationToken ct)
    {
        if (!Guid.TryParse(refId, out var id)) return null;
        var scope = await _a.ScopeAsync(ct);
        bool Seen(Guid fam) => scope.IsAdmin || scope.FamilyIds.Contains(fam);
        switch (source)
        {
            case "posts":
                var p = await (from x in _db.Posts join u in _db.Users on x.AuthorId equals u.Id where x.Id == id && x.Status == "published" select new { x.FamilyId, x.Text, x.MediaUrl, Name = u.DisplayName ?? u.FullName }).FirstOrDefaultAsync(ct);
                return p == null || !Seen(p.FamilyId) ? null : new(Clip(p.Text), p.Name, p.MediaUrl, $"/shared/community/post/{id}");
            case "events":
                var e = await _db.Events.Where(x => x.Id == id && x.Published && !x.Archived).Select(x => new { x.FamilyId, x.Title, x.Location, x.Image }).FirstOrDefaultAsync(ct);
                return e == null || !Seen(e.FamilyId) ? null : new(e.Title, e.Location ?? "", e.Image, $"/shared/events/{id}");
            case "users":
                var fams = await _db.FamilyMembers.Where(m => m.UserId == id).Select(m => m.FamilyId).ToListAsync(ct);
                if (!fams.Any(Seen)) return null;
                var u2 = await _db.Users.Where(u => u.Id == id).Select(u => new { Name = u.DisplayName ?? u.FullName, u.Avatar }).FirstOrDefaultAsync(ct);
                return u2 == null ? null : new(u2.Name, "", u2.Avatar, $"/shared/profile/{id}");
            case "families":
                var f = await _db.Families.Where(x => x.Id == id && x.Enabled).Select(x => new { x.Name, x.Tagline, x.Logo }).FirstOrDefaultAsync(ct);
                return f == null ? null : new(f.Name, f.Tagline ?? "", f.Logo, null);
            default: return null;
        }
    }


    private async Task<HomeConfigDto> PublishJson(Guid familyId, string json, CancellationToken ct, DateTime? at = null)
    {
        var now = at ?? _clock.UtcNow; var me = _a.UserId;
        var live = await _db.HomeConfigs.FirstOrDefaultAsync(h => h.FamilyId == familyId && h.Status == "published", ct);
        if (live == null) { live = new HomeConfig { FamilyId = familyId, Status = "published", CreatedBy = me }; _db.HomeConfigs.Add(live); }
        live.SectionsJson = json; live.PublishedAt = now; live.PublishedBy = me;
        _db.HomePublications.Add(new HomePublication { FamilyId = familyId, SectionsJson = json, PublishedBy = me, PublishedAt = now, CreatedBy = me });
        await _db.SaveChangesAsync(ct);
        return new HomeConfigDto(familyId, "published", Parse(json), now, now);
    }

    public async Task<PagedResult<HomeHistoryDto>> History(Guid familyId, PageQuery p, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.view_audit", familyId, ct);
        return await _db.HomePublications.Where(h => h.FamilyId == familyId).OrderByDescending(h => h.PublishedAt).ToPagedAsync(p, h => new HomeHistoryDto(h.Id, h.PublishedAt, h.PublishedBy, null), ct);
    }

    public async Task<HomeHistoryDto> HistoryItem(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.view_audit", familyId, ct);
        var h = await _db.HomePublications.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("History entry");
        return new HomeHistoryDto(h.Id, h.PublishedAt, h.PublishedBy, Parse(h.SectionsJson));
    }

    public async Task<HomeConfigDto> Restore(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("home_page.edit", familyId, ct);
        var h = await _db.HomePublications.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("History entry");
        return await SaveDraft(familyId, new HomeWrite(Parse(h.SectionsJson)), ct);
    }
}
