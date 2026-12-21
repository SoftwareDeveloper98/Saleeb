using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IDailyVerseService
{
    Task<JsonArray> List(Guid familyId, CancellationToken ct);
    Task<JsonObject> Create(JsonObject body, CancellationToken ct);
    Task<JsonObject> Update(Guid id, JsonObject body, CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
    Task<JsonObject> Move(Guid id, string action, string? decision, string? comment, CancellationToken ct);
    Task<ApiResult> Reorder(Guid familyId, List<Guid> orderedIds, CancellationToken ct);
    Task<JsonObject> Copy(Guid id, Guid toFamilyId, CancellationToken ct);
    Task<JsonObject> Current(Guid? familyId, CancellationToken ct);
    Task<JsonObject> CurrentForStudent(Guid studentId, CancellationToken ct);
    Task<string> NextFreeStart(Guid familyId, CancellationToken ct);
    Task<string> Fallback(Guid familyId, CancellationToken ct);
    Task<ApiResult> SetFallback(Guid familyId, string value, CancellationToken ct);
}

/// <summary>Daily verses per family: workflow, schedule, and the one place that decides which verse a family shows now.</summary>
public sealed class DailyVerseService : ServiceBase, IDailyVerseService
{
    private const string Kind = "dailyVerse"; private const int MaxText = 600, MaxReflection = 800;
    private static readonly TimeSpan DefaultSpan = TimeSpan.FromHours(24);
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IClock _clock; private readonly ContentAccess _acc; private readonly ContentStore _store;
    public DailyVerseService(IAppDbContext db, IAccessService a, IClock c, ContentAccess acc, ContentStore store) { _db = db; _a = a; _clock = c; _acc = acc; _store = store; }

    private static readonly string[] DocFields = { "textAr", "textEn", "bookAr", "bookEn", "chapter", "verse", "reflectionAr", "reflectionEn", "attributionAr", "attributionEn", "image" };
    private static string S(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) ? s.Trim() : "";
    private static int I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var d) ? (int)d : 0) : 0;
    private static DateTime? Dt(JsonNode? n) => n is JsonValue v && v.TryGetValue<string>(out var s) && DateTime.TryParse(s, null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var d) ? DateTime.SpecifyKind(d, DateTimeKind.Utc) : null;
    private static string Iso(DateTime d) => DateTime.SpecifyKind(d, DateTimeKind.Utc).ToString("O");
    private DateTime Now => DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);
    private async Task<bool> IsAdmin(CancellationToken ct) => (await _a.ScopeAsync(ct)).IsAdmin;

    private static DateTime? EffectiveEnd(ContentItem v) => v.EndsAt ?? (v.StartsAt == null ? null : v.StartsAt.Value + DefaultSpan);
    private static bool Active(ContentItem v, DateTime now) => ContentStatuses.IsLive(v.Status) && v.StartsAt != null && now >= v.StartsAt && now < EffectiveEnd(v);
    private static bool Overlaps(ContentItem a, ContentItem b) => a.StartsAt < EffectiveEnd(b) && b.StartsAt < EffectiveEnd(a);

    private static JsonObject Json(ContentItem v)
    {
        var o = JsonNode.Parse(v.Json) as JsonObject ?? new JsonObject();
        o["id"] = v.Id.ToString(); o["familyId"] = v.FamilyId.ToString(); o["status"] = v.Status; o["step"] = v.Step; o["createdBy"] = v.CreatedBy?.ToString() ?? "";
        o["submittedBy"] = v.SubmittedBy?.ToString(); o["notes"] = JsonNode.Parse(v.NotesJson); o["updatedAt"] = Iso(v.UpdatedAt ?? v.CreatedAt);
        o["startsAt"] = v.StartsAt == null ? null : Iso(v.StartsAt.Value); o["endsAt"] = v.EndsAt == null ? null : Iso(v.EndsAt.Value);
        return o;
    }

    private static string? Validate(JsonObject d, DateTime? starts, DateTime? ends)
    {
        if (S(d["textAr"]).Length == 0 && S(d["textEn"]).Length == 0) return "verse.err.text";
        if (S(d["textAr"]).Length > MaxText || S(d["textEn"]).Length > MaxText || S(d["reflectionAr"]).Length > MaxReflection || S(d["reflectionEn"]).Length > MaxReflection) return "verse.err.tooLong";
        if ((S(d["bookAr"]).Length == 0 && S(d["bookEn"]).Length == 0) || I(d["chapter"]) <= 0 || S(d["verse"]).Length == 0) return "verse.err.reference";
        if (starts != null && ends != null && ends <= starts) return "verse.err.window";
        return null;
    }
    private static string? Validate(ContentItem v) => Validate(JsonNode.Parse(v.Json)!.AsObject(), v.StartsAt, v.EndsAt);

    private static JsonObject Doc(JsonObject body)
    {
        var d = new JsonObject();
        foreach (var f in DocFields) { var n = body[f]; d[f] = f == "chapter" ? I(n) : f == "image" ? (S(n).Length == 0 ? null : S(n)) : S(n); }
        return d;
    }

    private async Task<ContentItem> Find(Guid id, CancellationToken ct) => await _db.ContentItems.FirstOrDefaultAsync(x => x.Id == id && x.Kind == Kind, ct) ?? throw ApiException.NotFound("Verse");
    private async Task<bool> Overlap(ContentItem v, CancellationToken ct) => v.StartsAt != null && (await _db.ContentItems.Where(o => o.Kind == Kind && o.FamilyId == v.FamilyId && o.Id != v.Id && (o.Status == "scheduled" || o.Status == "published") && o.StartsAt != null).ToListAsync(ct)).Any(o => Overlaps(o, v));

    public async Task<JsonArray> List(Guid familyId, CancellationToken ct)
    {
        await _acc.RequireAsync(ContentAccess.Home, "view", familyId, ct);
        var l = (await _db.ContentItems.Where(v => v.Kind == Kind && v.FamilyId == familyId).ToListAsync(ct)).OrderByDescending(v => v.StartsAt ?? DateTime.MinValue);
        return new JsonArray(l.Select(v => (JsonNode)Json(v)).ToArray());
    }

    public async Task<JsonObject> Create(JsonObject body, CancellationToken ct)
    {
        if (!Guid.TryParse(S(body["familyId"]), out var fam) || !await _db.Families.AnyAsync(f => f.Id == fam, ct)) throw ApiException.NotFound("Family");
        if (!await _acc.CanAsync(ContentAccess.Home, "manage_verse", fam, ct)) await _acc.RequireAsync(ContentAccess.Home, "add", fam, ct);
        var starts = Dt(body["startsAt"]); var ends = Dt(body["endsAt"]);
        if ((starts != null || ends != null)) await _acc.RequireAsync(ContentAccess.Home, "schedule_verse", fam, ct);
        var doc = Doc(body); var bad = Validate(doc, starts, ends); if (bad != null) throw ApiException.Validation("verse", bad);
        var v = new ContentItem { Kind = Kind, FamilyId = fam, Json = doc.ToJsonString(), StartsAt = starts, EndsAt = ends, CreatedBy = _a.UserId };
        _db.ContentItems.Add(v); await _store.LogAsync(Kind, v.Id.ToString(), fam, "verse_create", null, v.Status);
        await _db.SaveChangesAsync(ct); return Json(v);
    }

    public async Task<JsonObject> Update(Guid id, JsonObject body, CancellationToken ct)
    {
        var v = await Find(id, ct); var admin = await IsAdmin(ct);
        // ownership comes from the stored record, never from the body
        var own = v.CreatedBy == _a.UserId && v.Status is "draft" or "rejected";
        if (!(await _acc.CanAsync(ContentAccess.Home, "edit", v.FamilyId, ct) || (own && await _acc.CanAsync(ContentAccess.Home, "manage_verse", v.FamilyId, ct)))) throw ApiException.Forbidden();
        var starts = Dt(body["startsAt"]); var ends = Dt(body["endsAt"]);
        if ((starts != v.StartsAt || ends != v.EndsAt)) await _acc.RequireAsync(ContentAccess.Home, "schedule_verse", v.FamilyId, ct);
        var doc = Doc(body); var bad = Validate(doc, starts, ends); if (bad != null) throw ApiException.Validation("verse", bad);
        var from = v.Status; v.Status = ContentWorkflow.AfterEdit(v.Status, await _store.PolicyAsync(v.FamilyId, ct), admin);
        v.Json = doc.ToJsonString(); v.StartsAt = starts; v.EndsAt = ends; v.UpdatedBy = _a.UserId;
        if (ContentStatuses.IsLive(v.Status) && await Overlap(v, ct)) throw ApiException.Validation("verse", "verse.err.overlap");
        await _store.LogAsync(Kind, v.Id.ToString(), v.FamilyId, "verse_edit", from, v.Status);
        await _db.SaveChangesAsync(ct); return Json(v);
    }

    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var v = await Find(id, ct); var admin = await IsAdmin(ct);
        var own = v.CreatedBy == _a.UserId && v.Status == "draft" && await _acc.CanAsync(ContentAccess.Home, "manage_verse", v.FamilyId, ct);
        if (!(await _acc.CanAsync(ContentAccess.Home, "delete", v.FamilyId, ct) || own)) throw ApiException.Forbidden();
        if (Active(v, Now) && !admin) throw ApiException.Validation("verse", "verse.err.deleteActive");
        v.IsDeleted = true; await _store.LogAsync(Kind, v.Id.ToString(), v.FamilyId, "verse_delete", v.Status);
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    private static readonly Dictionary<string, (WorkflowAction act, string need)> Moves = new()
    {
        ["submit"] = (WorkflowAction.Submit, "submit"), ["approve"] = (WorkflowAction.Approve, "review"), ["reject"] = (WorkflowAction.Reject, "review"), ["requestChanges"] = (WorkflowAction.RequestChanges, "review"),
        ["publish"] = (WorkflowAction.Publish, "publish_verse"), ["unpublish"] = (WorkflowAction.Unpublish, "publish_verse"), ["archive"] = (WorkflowAction.Archive, "edit"), ["restore"] = (WorkflowAction.Restore, "edit"),
    };

    public async Task<JsonObject> Move(Guid id, string action, string? decision, string? comment, CancellationToken ct)
    {
        if (!Moves.TryGetValue(action, out var m)) throw ApiException.Validation("action", "content.err.transition");
        var v = await Find(id, ct); var admin = await IsAdmin(ct); var fam = v.FamilyId; var me = _a.UserId;
        var own = v.CreatedBy == me;
        var allowed = await _acc.CanAsync(ContentAccess.Home, m.need, fam, ct) || (m.act == WorkflowAction.Submit && own && await _acc.CanAsync(ContentAccess.Home, "manage_verse", fam, ct));
        if (!allowed) throw ApiException.Forbidden();
        var policy = await _store.PolicyAsync(fam, ct); var now = Now;
        if (m.act is WorkflowAction.Approve or WorkflowAction.Reject or WorkflowAction.RequestChanges && !admin && v.SubmittedBy == me) throw ApiException.Validation("verse", "content.err.ownSubmission");
        if (m.act == WorkflowAction.Publish)
        {
            if (v.StartsAt == null) throw ApiException.Validation("verse", "verse.err.noStart");
            var bad = Validate(v); if (bad != null) throw ApiException.Validation("verse", bad);
        }
        var wanted = policy.RoleAt(v.Step);
        var r = ContentWorkflow.Apply(v.Status, m.act, policy, v.Step, admin, v.StartsAt == null || v.StartsAt <= now, wanted == null || wanted == _a.Role);
        if (!r.Ok) throw ApiException.Validation("verse", r.ErrorKey!);
        var from = v.Status; v.Status = r.Status!; v.Step = r.Step; v.UpdatedBy = me;
        if (m.act == WorkflowAction.Submit) { v.SubmittedBy = me; v.Step = 0; }
        if (m.act is WorkflowAction.Approve or WorkflowAction.Reject or WorkflowAction.RequestChanges)
        {
            var notes = JsonNode.Parse(v.NotesJson)!.AsArray(); var txt = (comment ?? "").Trim();
            notes.Add(new JsonObject { ["byId"] = me.ToString(), ["at"] = Iso(now), ["decision"] = decision ?? action, ["text"] = txt.Length > 1000 ? txt[..1000] : txt });
            v.NotesJson = notes.ToJsonString();
        }
        if (m.act == WorkflowAction.Publish && await Overlap(v, ct)) throw ApiException.Validation("verse", "verse.err.overlap");
        await _store.LogAsync(Kind, v.Id.ToString(), fam, m.act is WorkflowAction.Approve or WorkflowAction.Reject or WorkflowAction.RequestChanges ? $"verse_review_{decision ?? action}" : $"verse_{action}", from, v.Status);
        await _db.SaveChangesAsync(ct); return Json(v);
    }

    public async Task<ApiResult> Reorder(Guid familyId, List<Guid> orderedIds, CancellationToken ct)
    {
        await _acc.RequireAsync(ContentAccess.Home, "schedule_verse", familyId, ct);
        var now = Now; var all = await _db.ContentItems.Where(v => v.Kind == Kind && v.FamilyId == familyId && orderedIds.Contains(v.Id)).ToListAsync(ct);
        var picked = orderedIds.Select(i => all.FirstOrDefault(v => v.Id == i)).ToList();
        if (picked.Count == 0 || picked.Any(v => v == null || v.Status != "scheduled" || v.StartsAt == null || v.StartsAt <= now)) throw ApiException.Validation("verse", "verse.err.reorder");
        var verses = picked.Cast<ContentItem>().ToList();
        var slots = verses.Select(v => v.StartsAt!.Value).OrderBy(x => x).ToList();
        var spans = verses.Select(v => EffectiveEnd(v)!.Value - v.StartsAt!.Value).ToList(); var hadEnd = verses.Select(v => v.EndsAt != null).ToList();
        for (var i = 0; i < verses.Count; i++) { verses[i].StartsAt = slots[i]; verses[i].EndsAt = hadEnd[i] ? slots[i] + spans[i] : null; verses[i].UpdatedBy = _a.UserId; }
        await _store.LogAsync(Kind, string.Join(',', orderedIds), familyId, "verse_reorder", detail: orderedIds.Count.ToString());
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonObject> Copy(Guid id, Guid toFamilyId, CancellationToken ct)
    {
        if (!await IsAdmin(ct)) throw ApiException.Forbidden();
        var v = await Find(id, ct);
        if (toFamilyId == v.FamilyId || !await _db.Families.AnyAsync(f => f.Id == toFamilyId, ct)) throw ApiException.Validation("verse", "verse.err.copyTarget");
        var c = new ContentItem { Kind = Kind, FamilyId = toFamilyId, Json = v.Json, CreatedBy = _a.UserId }; // a new, independent draft: never shared
        _db.ContentItems.Add(c); await _store.LogAsync(Kind, c.Id.ToString(), toFamilyId, "verse_copy", detail: $"from {v.FamilyId}/{v.Id}");
        await _db.SaveChangesAsync(ct); return Json(c);
    }

    // ---------------------------------------------------------------- resolution
    private async Task<JsonObject> Resolve(Guid fam, CancellationToken ct)
    {
        var now = Now; var all = await _db.ContentItems.Where(v => v.Kind == Kind && v.FamilyId == fam && (v.Status == "scheduled" || v.Status == "published") && v.StartsAt != null).ToListAsync(ct);
        var fallback = await Fallback(fam, ct);
        var active = all.Where(v => Active(v, now)).OrderByDescending(v => v.StartsAt).ToList();
        var next = all.Where(v => v.StartsAt > now).OrderBy(v => v.StartsAt).FirstOrDefault();
        JsonObject Res(ContentItem? v, string src, DateTime? exp) => new() { ["verse"] = v == null ? null : Json(v), ["source"] = src, ["expiresAt"] = exp == null ? null : Iso(exp.Value), ["next"] = next == null ? null : Json(next) };
        if (active.Count > 0) { var v = active[0]; var end = EffectiveEnd(v)!.Value; return Res(v, "active", next != null && next.StartsAt < end ? next.StartsAt : end); }
        if (fallback == "keepLast")
        {
            var past = all.Where(v => now >= EffectiveEnd(v)).OrderByDescending(v => EffectiveEnd(v)).FirstOrDefault();
            if (past != null) return Res(past, "fallbackLast", next?.StartsAt);
        }
        return Res(null, "none", next?.StartsAt);
    }

    public async Task<JsonObject> Current(Guid? familyId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); Guid? fam;
        // The family comes from the account; only the admin may name another one (preview).
        if (s.IsAdmin) fam = familyId ?? s.FamilyIds.FirstOrDefault(); else fam = s.FamilyIds.Count > 0 ? s.FamilyIds.First() : null;
        if (s.IsAdmin && fam == Guid.Empty) fam = null;
        if (fam == null) return new JsonObject { ["verse"] = null, ["source"] = "none", ["expiresAt"] = null, ["next"] = null };
        return await Resolve(fam.Value, ct);
    }

    public async Task<JsonObject> CurrentForStudent(Guid studentId, CancellationToken ct)
    {
        await _a.EnsureStudentAsync(studentId, null, ct);
        var fam = await _db.FamilyMembers.Where(m => m.UserId == studentId).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        return fam == null ? new JsonObject { ["verse"] = null, ["source"] = "none", ["expiresAt"] = null, ["next"] = null } : await Resolve(fam.Value, ct);
    }

    public async Task<string> NextFreeStart(Guid familyId, CancellationToken ct)
    {
        await _acc.RequireAsync(ContentAccess.Home, "view", familyId, ct);
        var from = Now;
        foreach (var v in await _db.ContentItems.Where(v => v.Kind == Kind && v.FamilyId == familyId).ToListAsync(ct))
        {
            if (!ContentStatuses.IsLive(v.Status) && v.Status != "approved") continue;
            var e = EffectiveEnd(v); if (e != null && e > from) from = e.Value;
        }
        var day = CairoClock.StartOfDayUtc(from);
        return Iso(day < from ? CairoClock.StartOfNextDayUtc(from) : day);
    }

    public async Task<string> Fallback(Guid familyId, CancellationToken ct)
    {
        var o = await _store.SettingAsync(familyId, "verse_fallback", ct); return S(o["value"]) == "empty" ? "empty" : "keepLast";
    }

    public async Task<ApiResult> SetFallback(Guid familyId, string value, CancellationToken ct)
    {
        await _acc.RequireAsync(ContentAccess.Home, "schedule_verse", familyId, ct);
        if (value is not ("keepLast" or "empty")) throw ApiException.Validation("value", "verse.err.fallback");
        await _store.SetSettingAsync(familyId, "verse_fallback", new JsonObject { ["value"] = value }, ct);
        _db.ContentAudits.Add(new ContentAuditRec { Kind = Kind, ContentId = "fallback", FamilyId = familyId, ActorId = _a.UserId, Action = "verse_fallback", To = value, CreatedBy = _a.UserId });
        await _db.SaveChangesAsync(ct); return NoContent();
    }
}
