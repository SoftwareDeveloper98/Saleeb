using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public sealed record PublishStateDto(Guid StudentId, string Name, bool Community, bool Reels, bool ProfileContent, bool Explicit);
public sealed record OwnPublishingDto(bool Community, bool Reels);
public sealed record PublishSet(bool? Community, bool? Reels, bool? ProfileContent);
public sealed record PublishAuditDto(Guid Id, string StudentId, Guid FamilyId, string Permission, bool Previous, bool Next, Guid ById, string Scope, DateTime At);
public sealed record ShareState(int Shares);
public sealed record SavedDto(string Kind, Guid ContentId, DateTime SavedAt);
public sealed record SaveState(bool Saved);
public sealed record ReactionWrite(string? Reaction);
public sealed record PredefinedWrite(Guid TemplateId, Guid? MentionUserId = null);
public sealed record CommentCategoryDto(Guid Id, Guid FamilyId, string NameAr, string NameEn, string Emoji, int DisplayOrder, bool IsActive, string AvailabilityScope);
public sealed record CommentCategoryWrite(string? NameAr, string? NameEn, string? Emoji, bool IsActive = true, string AvailabilityScope = "both");
public sealed record CommentTemplateDto(Guid Id, Guid FamilyId, Guid CategoryId, string TextAr, string TextEn, string Emoji, int DisplayOrder, bool IsActive);
public sealed record CommentTemplateWrite(Guid CategoryId, string? TextAr, string? TextEn, string? Emoji, bool IsActive = true);
public sealed record ChoicesDto(CommentCategoryDto Category, List<CommentTemplateDto> Comments);

/// <summary>The effective "may this student publish?" rule: own switch, else the family default, else no.</summary>
public static class PublishPolicy
{
    public static async Task<bool> StudentMayAsync(IAppDbContext db, Guid familyId, Guid studentId, string kind, CancellationToken ct)
    {
        var own = await db.StudentPublishGrants.Where(g => g.FamilyId == familyId && g.StudentId == studentId && g.Kind == kind).OrderByDescending(g => g.CreatedAt).Select(g => (bool?)g.Allowed).FirstOrDefaultAsync(ct);
        if (own != null) return own.Value;
        var row = await db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == InteractionService.DefaultKey, ct);
        return row != null && JsonNode.Parse(row.Json) is JsonObject o && o[kind] is JsonValue v && v.TryGetValue<bool>(out var b) && b;
    }
}

public interface IInteractionService
{
    Task<JsonObject> Settings(Guid familyId, CancellationToken ct);
    Task<JsonObject> SaveSettings(Guid familyId, JsonObject body, CancellationToken ct);
    Task<List<PublishStateDto>> PublishState(Guid familyId, CancellationToken ct);
    Task<OwnPublishingDto> OwnPublishing(Guid familyId, CancellationToken ct);
    Task<ApiResult> SetStudentPublishing(Guid familyId, Guid studentId, PublishSet w, CancellationToken ct);
    Task<JsonObject> FamilyDefault(Guid familyId, CancellationToken ct);
    Task<ApiResult> SetFamilyDefault(Guid familyId, PublishSet w, CancellationToken ct);
    Task<List<PublishAuditDto>> PublishAudit(Guid familyId, CancellationToken ct);
    Task<ReactionState> React(Guid familyId, string kind, Guid contentId, string? reaction, CancellationToken ct);
    Task<SaveState> ToggleSave(Guid familyId, string kind, Guid contentId, CancellationToken ct);
    Task<ShareState> Share(Guid familyId, string kind, Guid contentId, CancellationToken ct);
    Task<List<SavedDto>> Saved(Guid familyId, string? kind, CancellationToken ct);
    Task<List<ChoicesDto>> Choices(Guid familyId, string kind, Guid contentId, CancellationToken ct);
    Task<ApiResult> SubmitPredefined(Guid familyId, string kind, Guid contentId, Guid templateId, Guid? mentionUserId, CancellationToken ct);
    Task<ApiResult> RemoveComment(Guid commentId, CancellationToken ct);
    Task<List<CommentCategoryDto>> Categories(Guid familyId, CancellationToken ct);
    Task<List<CommentTemplateDto>> Templates(Guid familyId, CancellationToken ct);
    Task<CommentCategoryDto> SaveCategory(Guid familyId, Guid? id, CommentCategoryWrite w, CancellationToken ct);
    Task<ApiResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> ReorderCategories(Guid familyId, List<Guid> ids, CancellationToken ct);
    Task<CommentTemplateDto> SaveTemplate(Guid familyId, Guid? id, CommentTemplateWrite w, CancellationToken ct);
    Task<ApiResult> DeleteTemplate(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> ReorderTemplates(Guid familyId, Guid categoryId, List<Guid> ids, CancellationToken ct);
    Task<List<ChoicesDto>> Preview(Guid familyId, string kind, CancellationToken ct);
}

/// <summary>Student-facing interaction rules of the community: reactions, saves, predefined comments, settings and who may publish.</summary>
public sealed class InteractionService : ServiceBase, IInteractionService
{
    internal const string SettingsKey = "interaction.settings";
    internal const string DefaultKey = "interaction.publishDefault";
    private static readonly string[] Kinds = { "community", "reel" };
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IClock _clock; private readonly INotifier _notify;
    public InteractionService(IAppDbContext db, IAccessService a, IClock c, INotifier notify) { _db = db; _a = a; _clock = c; _notify = notify; }

    private static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    private static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    private static void KindOk(string kind) { if (!Kinds.Contains(kind)) throw ApiException.Validation("kind", "Kind must be community or reel."); }
    private static string Perm(string kind) => kind == "reels" ? "students_reels_create" : "students_community_create";

    private static JsonObject DefaultSettings(Guid fam)
    {
        var rx = new (string, string, string, string)[] { ("like", "👍", "إعجاب", "Like"), ("love", "❤️", "حب", "Love"), ("happy", "😊", "فرحان", "Happy"), ("laugh", "😂", "ضحك", "Laugh"), ("sad", "😢", "زعلان", "Sad"), ("angry", "😡", "غضبان", "Angry"), ("pray", "🙏", "صلاة", "Pray"), ("clap", "👏", "تشجيع", "Clap") };
        var o = new JsonObject { ["familyId"] = fam.ToString(), ["grantRoles"] = new JsonArray("secretary", "assistant_secretary") };
        foreach (var k in new[] { "communityReact", "communityShare", "communitySave", "communityComment", "reelsReact", "reelsShare", "reelsSave", "reelsComment" }) o[k] = true;
        var arr = new JsonArray(); var i = 0;
        foreach (var (id, e, ar, en) in rx) arr.Add(new JsonObject { ["id"] = id, ["emoji"] = e, ["nameAr"] = ar, ["nameEn"] = en, ["active"] = true, ["order"] = i++ });
        o["reactions"] = arr; return o;
    }

    private async Task<JsonObject> Load(Guid fam, CancellationToken ct)
    {
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == fam && c.Key == SettingsKey, ct);
        var def = DefaultSettings(fam);
        if (row != null && JsonNode.Parse(row.Json) is JsonObject saved) foreach (var kv in saved.ToList()) def[kv.Key] = kv.Value?.DeepClone();
        def["familyId"] = fam.ToString(); return def;
    }

    private void Audit(Guid fam, string kind, string id, string action, string detail) => _db.ContentAudits.Add(new ContentAuditRec { Kind = kind, ContentId = id, FamilyId = fam, ActorId = _a.UserId, Action = action, Detail = detail, CreatedBy = _a.UserId });

    // ------------------------------------------------------------ settings
    public async Task<JsonObject> Settings(Guid familyId, CancellationToken ct) { await _a.EnsureFamilyAsync(familyId, ct); return await Load(familyId, ct); }

    public async Task<JsonObject> SaveSettings(Guid familyId, JsonObject body, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_settings", familyId, ct);
        var cur = await Load(familyId, ct);
        var reactions = body["reactions"] as JsonArray ?? (JsonArray)cur["reactions"]!;
        var parsed = reactions.OfType<JsonObject>().ToList();
        if (parsed.Count(r => B(r["active"], true)) == 0) throw ApiException.Validation("reactions", "At least one reaction must stay active.");
        if (parsed.Any(r => S(r["id"]).Trim().Length == 0 || S(r["emoji"]).Trim().Length == 0)) throw ApiException.Validation("reactions", "Every reaction needs an id and an emoji.");
        if (parsed.Select(r => S(r["id"])).Distinct().Count() != parsed.Count) throw ApiException.Validation("reactions", "Reaction ids must be unique.");
        var roles = (body["grantRoles"] as JsonArray)?.Select(x => S(x)).ToList() ?? (cur["grantRoles"] as JsonArray)!.Select(x => S(x)).ToList();
        var oldRoles = (cur["grantRoles"] as JsonArray)!.Select(x => S(x)).OrderBy(x => x).ToList();
        if (roles.Any(r => r is not ("secretary" or "assistant_secretary" or "servant"))) throw ApiException.Validation("grantRoles", "Only secretary, assistant_secretary or servant can be given the right.");
        if (!oldRoles.SequenceEqual(roles.OrderBy(x => x)) && (await _a.ScopeAsync(ct)).Role != Roles.Admin) throw ApiException.Forbidden("Only the admin decides which roles may grant publishing.");
        var next = new JsonObject { ["familyId"] = familyId.ToString(), ["grantRoles"] = new JsonArray(roles.Select(r => (JsonNode?)JsonValue.Create(r)).ToArray()), ["reactions"] = JsonNode.Parse(reactions.ToJsonString()) };
        foreach (var k in new[] { "communityReact", "communityShare", "communitySave", "communityComment", "reelsReact", "reelsShare", "reelsSave", "reelsComment" }) next[k] = B(body[k], B(cur[k], true));
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == SettingsKey, ct);
        if (row == null) { row = new ContentSetting { FamilyId = familyId, Key = SettingsKey, CreatedBy = _a.UserId }; _db.ContentSettings.Add(row); }
        row.Json = next.ToJsonString(); row.UpdatedBy = _a.UserId; Audit(familyId, "interaction", familyId.ToString(), "settings.save", ""); await _db.SaveChangesAsync(ct);
        return await Load(familyId, ct);
    }

    // ------------------------------------------------------------ publishing
    private async Task<bool> RoleMayGrantAsync(Guid familyId, CancellationToken ct)
    {
        var role = (await _a.ScopeAsync(ct)).Role; if (role == Roles.Admin) return true;
        return (await Load(familyId, ct))["grantRoles"] is JsonArray a && a.Any(x => S(x) == role);
    }

    public async Task<List<PublishStateDto>> PublishState(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden("Staff only.");
        if (!await RoleMayGrantAsync(familyId, ct)) return new();
        if (!await _a.CanPermitAsync("community.students_community_create", familyId, ct)) await _a.RequirePermissionAsync("community.students_reels_create", familyId, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var users = await _db.Users.Where(u => ids.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName }).ToListAsync(ct);
        var grants = await _db.StudentPublishGrants.Where(g => g.FamilyId == familyId && ids.Contains(g.StudentId)).ToListAsync(ct);
        var def = await FamilyDefault(familyId, ct);
        bool Eff(Guid sid, string k) => grants.Where(g => g.StudentId == sid && g.Kind == k).OrderByDescending(g => g.CreatedAt).Select(g => (bool?)g.Allowed).FirstOrDefault() ?? B(def[k], false);
        return users.OrderBy(u => u.Name).Select(u => new PublishStateDto(u.Id, u.Name, Eff(u.Id, "community"), Eff(u.Id, "reels"), Eff(u.Id, "profile"), grants.Any(g => g.StudentId == u.Id))).ToList();
    }

    public async Task<OwnPublishingDto> OwnPublishing(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsStudent) throw ApiException.Forbidden("This endpoint is for student accounts.");
        var community = await PublishPolicy.StudentMayAsync(_db, familyId, scope.UserId, "community", ct);
        var reels = await PublishPolicy.StudentMayAsync(_db, familyId, scope.UserId, "reels", ct);
        return new OwnPublishingDto(community, reels);
    }

    private async Task SetOne(Guid fam, Guid student, string kind, bool allowed, string scope, CancellationToken ct)
    {
        var before = await PublishPolicy.StudentMayAsync(_db, fam, student, kind, ct);
        var rows = await _db.StudentPublishGrants.Where(g => g.FamilyId == fam && g.StudentId == student && g.Kind == kind).ToListAsync(ct);
        if (rows.Count == 0) _db.StudentPublishGrants.Add(new StudentPublishGrant { FamilyId = fam, StudentId = student, Kind = kind, Allowed = allowed, GrantedBy = _a.UserId, CreatedBy = _a.UserId });
        else { rows[0].Allowed = allowed; rows[0].GrantedBy = _a.UserId; rows[0].UpdatedBy = _a.UserId; foreach (var extra in rows.Skip(1)) extra.IsDeleted = true; }
        if (before != allowed) Audit(fam, "publishing", student.ToString(), "publish." + kind, $"{before}|{allowed}|{scope}");
    }

    public async Task<ApiResult> SetStudentPublishing(Guid familyId, Guid studentId, PublishSet w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden("Staff only.");
        await _a.EnsureStudentAsync(studentId, familyId, ct);
        if (!await RoleMayGrantAsync(familyId, ct)) throw ApiException.Forbidden("Your role may not grant publishing in this family.");
        if (w.Community != null) await _a.RequirePermissionAsync("community.students_community_create", familyId, ct);
        if (w.ProfileContent != null) await _a.RequirePermissionAsync("community.students_community_create", familyId, ct);
        if (w.Reels != null) await _a.RequirePermissionAsync("community.students_reels_create", familyId, ct);
        var scope = s.Role is "admin" or "secretary" ? "family" : "student";
        // a first record starts from what the student effectively has, so one switch never flips another
        if (w.Community != null) await SetOne(familyId, studentId, "community", w.Community.Value, scope, ct);
        if (w.Reels != null) await SetOne(familyId, studentId, "reels", w.Reels.Value, scope, ct);
        if (w.ProfileContent != null) await SetOne(familyId, studentId, "profile", w.ProfileContent.Value, scope, ct);
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<JsonObject> FamilyDefault(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == DefaultKey, ct);
        var o = row != null && JsonNode.Parse(row.Json) is JsonObject j ? j : new JsonObject();
        return new JsonObject { ["community"] = B(o["community"], false), ["reels"] = B(o["reels"], false), ["profile"] = B(o["profile"], false) };
    }

    public async Task<ApiResult> SetFamilyDefault(Guid familyId, PublishSet w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (s.IsStudent || s.Role is not ("admin" or "secretary")) throw ApiException.Forbidden("Only the admin or a secretary sets the family default.");
        if (!await RoleMayGrantAsync(familyId, ct)) throw ApiException.Forbidden("Your role may not grant publishing in this family.");
        if (w.Community != null || w.ProfileContent != null) await _a.RequirePermissionAsync("community.students_community_create", familyId, ct);
        if (w.Reels != null) await _a.RequirePermissionAsync("community.students_reels_create", familyId, ct);
        var cur = await FamilyDefault(familyId, ct);
        void Change(string key, bool? v) { if (v == null) return; var before = B(cur[key], false); if (before != v) Audit(familyId, "publishing", "*", "publish." + key, $"{before}|{v}|family"); cur[key] = v; }
        Change("community", w.Community); Change("reels", w.Reels); Change("profile", w.ProfileContent);
        var row = await _db.ContentSettings.FirstOrDefaultAsync(c => c.FamilyId == familyId && c.Key == DefaultKey, ct);
        if (row == null) { row = new ContentSetting { FamilyId = familyId, Key = DefaultKey, CreatedBy = _a.UserId }; _db.ContentSettings.Add(row); }
        row.Json = cur.ToJsonString(); row.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<List<PublishAuditDto>> PublishAudit(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden("Staff only.");
        await _a.RequirePermissionAsync("community.view", familyId, ct);
        var rows = await _db.ContentAudits.Where(r => r.FamilyId == familyId && r.Kind == "publishing").OrderByDescending(r => r.CreatedAt).Take(300).ToListAsync(ct);
        return rows.Select(r =>
        {
            var p = r.Detail.Split('|'); var perm = r.Action.Replace("publish.", "");
            return new PublishAuditDto(r.Id, r.ContentId, familyId, perm == "profile" ? "profileContent" : perm, p.Length > 0 && p[0] == "True", p.Length > 1 && p[1] == "True", r.ActorId, p.Length > 2 ? p[2] : "student", r.CreatedAt);
        }).ToList();
    }

    // ------------------------------------------------------------ content (posts today; reels once that module is on the API)
    private async Task EnsureContent(Guid familyId, string kind, Guid id, CancellationToken ct)
    {
        KindOk(kind); await _a.EnsureFamilyAsync(familyId, ct);
        var post = kind == "community" ? await _db.Posts.Where(p => p.Id == id && p.FamilyId == familyId).Select(p => new { p.Status, p.AuthorId }).FirstOrDefaultAsync(ct)
            : await _db.Posts.Where(p => p.Id == id && p.FamilyId == familyId && (p.Kind == "video" || p.Kind == "photo")).Select(p => new { p.Status, p.AuthorId }).FirstOrDefaultAsync(ct);   // a reel is a video/photo post
        if (post == null) throw ApiException.NotFound("Content");
        if (post.Status == "hidden" && post.AuthorId != _a.UserId && !await _a.CanPermitAsync("community.manage_comments", familyId, ct)) throw ApiException.NotFound("Content");
    }

    private async Task GateAsync(Guid familyId, string kind, string what, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (!s.IsStudent) return;
        var cfg = await Load(familyId, ct); var key = (kind == "community" ? "community" : "reels") + char.ToUpper(what[0]) + what[1..];
        if (!B(cfg[key], true)) throw new ApiException(403, "interaction_disabled", "This interaction is switched off for students in your family.");
    }

    public async Task<ReactionState> React(Guid familyId, string kind, Guid contentId, string? reaction, CancellationToken ct)
    {
        await EnsureContent(familyId, kind, contentId, ct); var me = _a.UserId;
        if (reaction != null)
        {
            await GateAsync(familyId, kind, "react", ct);
            var cfg = await Load(familyId, ct);
            if (!(cfg["reactions"] as JsonArray)!.OfType<JsonObject>().Any(r => S(r["id"]) == reaction && B(r["active"], true))) throw ApiException.Validation("reaction", "That reaction is not available.");
        }
        var rows = await _db.PostReactions.Where(r => r.PostId == contentId && r.UserId == me).ToListAsync(ct);
        if (reaction == null) { foreach (var r in rows) r.IsDeleted = true; }
        else if (rows.Count == 0) _db.PostReactions.Add(new PostReaction { PostId = contentId, UserId = me, Reaction = reaction, CreatedBy = me });
        else rows[0].Reaction = reaction;
        try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { _db.ChangeTracker.Clear(); }
        return new ReactionState(await _db.PostReactions.CountAsync(r => r.PostId == contentId, ct), reaction != null);
    }

    public async Task<SaveState> ToggleSave(Guid familyId, string kind, Guid contentId, CancellationToken ct)
    {
        await EnsureContent(familyId, kind, contentId, ct); await GateAsync(familyId, kind, "save", ct); var me = _a.UserId;
        var rows = await _db.ContentSaves.Where(x => x.UserId == me && x.Kind == kind && x.ContentId == contentId).ToListAsync(ct);
        if (rows.Count > 0) { foreach (var r in rows) r.IsDeleted = true; await _db.SaveChangesAsync(ct); return new SaveState(false); }
        _db.ContentSaves.Add(new ContentSave { FamilyId = familyId, UserId = me, Kind = kind, ContentId = contentId, CreatedBy = me });
        try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { _db.ChangeTracker.Clear(); }
        return new SaveState(true);
    }

    public async Task<ShareState> Share(Guid familyId, string kind, Guid contentId, CancellationToken ct)
    {
        await EnsureContent(familyId, kind, contentId, ct); await GateAsync(familyId, kind, "share", ct); var me = _a.UserId;
        _db.ContentShares.Add(new ContentShare { FamilyId = familyId, UserId = me, Kind = kind, ContentId = contentId, CreatedBy = me });
        await _db.SaveChangesAsync(ct);
        return new ShareState(await _db.ContentShares.CountAsync(x => x.ContentId == contentId, ct));
    }

    public async Task<List<SavedDto>> Saved(Guid familyId, string? kind, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var me = _a.UserId;
        if (kind != null) KindOk(kind);
        var rows = await _db.ContentSaves.AsNoTracking().Where(x => x.UserId == me && x.FamilyId == familyId && (kind == null || x.Kind == kind)).OrderByDescending(x => x.CreatedAt).ToListAsync(ct);
        var postIds = rows.Select(r => r.ContentId).ToList();
        var live = await _db.Posts.AsNoTracking().Where(p => postIds.Contains(p.Id) && p.Status == "published").Select(p => p.Id).ToListAsync(ct);
        return rows.Where(r => live.Contains(r.ContentId)).Select(r => new SavedDto(r.Kind, r.ContentId, r.CreatedAt)).ToList();
    }

    // ------------------------------------------------------------ predefined comments
    private static CommentCategoryDto Dto(CommentCategory c) => new(c.Id, c.FamilyId, c.NameAr, c.NameEn, c.Emoji, c.DisplayOrder, c.IsActive, c.Scope);
    private static CommentTemplateDto Dto(CommentTemplate t) => new(t.Id, t.FamilyId, t.CategoryId, t.TextAr, t.TextEn, t.Emoji, t.DisplayOrder, t.IsActive);
    private static bool Includes(string scope, string kind) => scope == "both" || (scope == "community" && kind == "community") || (scope == "reels" && kind == "reel");

    private async Task<List<ChoicesDto>> ChoicesFor(Guid familyId, string kind, CancellationToken ct)
    {
        var cats = await _db.CommentCategories.Where(c => c.FamilyId == familyId && c.IsActive).OrderBy(c => c.DisplayOrder).ThenBy(c => c.Id).ToListAsync(ct);
        var temps = await _db.CommentTemplates.Where(t => t.FamilyId == familyId && t.IsActive).OrderBy(t => t.DisplayOrder).ThenBy(t => t.Id).ToListAsync(ct);
        return cats.Where(c => Includes(c.Scope, kind)).Select(c => new ChoicesDto(Dto(c), temps.Where(t => t.CategoryId == c.Id).Select(Dto).ToList())).Where(x => x.Comments.Count > 0).ToList();
    }

    public async Task<List<ChoicesDto>> Choices(Guid familyId, string kind, Guid contentId, CancellationToken ct) { await EnsureContent(familyId, kind, contentId, ct); return await ChoicesFor(familyId, kind, ct); }

    public async Task<ApiResult> SubmitPredefined(Guid familyId, string kind, Guid contentId, Guid templateId, Guid? mentionUserId, CancellationToken ct)
    {
        await EnsureContent(familyId, kind, contentId, ct); await GateAsync(familyId, kind, "comment", ct); var me = _a.UserId;
        var t = (await ChoicesFor(familyId, kind, ct)).SelectMany(c => c.Comments).FirstOrDefault(x => x.Id == templateId) ?? throw ApiException.Validation("templateId", "That comment is not offered right now.");
        string? mentionName = null;
        if (mentionUserId is { } targetId)
        {
            var target = await _db.Users.Where(u => u.Id == targetId && u.Status == "active" && _db.FamilyMembers.Any(m => m.UserId == targetId && m.FamilyId == familyId))
                .Select(u => new { Name = u.DisplayName ?? u.FullName }).FirstOrDefaultAsync(ct) ?? throw ApiException.NotFound("Friend");
            var areFriends = await _db.Friendships.AnyAsync(f => f.Status == "accepted" &&
                ((f.RequesterId == me && f.ReceiverId == targetId) || (f.RequesterId == targetId && f.ReceiverId == me)), ct);
            if (!areFriends) throw ApiException.Validation("mentionUserId", "You can mention friends only.");
            mentionName = target.Name;
        }
        string Snap(string text) => string.Join(' ', new[] { text, t.Emoji, mentionName == null ? null : $"@{mentionName}" }.Where(x => !string.IsNullOrWhiteSpace(x))).Trim();
        var ar = Snap(t.TextAr.Length > 0 ? t.TextAr : t.TextEn); var en = Snap(t.TextEn.Length > 0 ? t.TextEn : t.TextAr);
        var c = new PostComment { PostId = contentId, AuthorId = me, Text = en.Length > 0 ? en : ar, TextAr = ar, TextEn = en, PredefinedId = templateId, CreatedBy = me };
        _db.PostComments.Add(c); await _db.SaveChangesAsync(ct);
        var author = await _db.Users.Where(u => u.Id == me).Select(u => new { Name = u.DisplayName ?? u.FullName, u.Role }).FirstAsync(ct);
        if (mentionUserId is { } notifiedUserId && mentionName != null)
        {
            var titleAr = "تم ذكرك في تعليق";
            var titleEn = "You were mentioned in a comment";
            await _notify.SendAsync(
                notifiedUserId,
                titleAr,
                $"{author.Name} ذكرك في تعليق: {ar}",
                "mention",
                ct,
                kind == "community" ? $"/shared/community/post/{contentId}" : $"/shared/reels/{contentId}",
                titleEn,
                $"{author.Name} mentioned you in a comment: {en}",
                $"comment-mention:{c.Id}");
        }
        return Created("", new CommentDto(c.Id, contentId, me, author.Name, null, c.Text, c.CreatedAt, true, ar, en, templateId, AuthorRole: author.Role));
    }

    public async Task<ApiResult> RemoveComment(Guid commentId, CancellationToken ct)
    {
        var c = await _db.PostComments.FirstOrDefaultAsync(x => x.Id == commentId, ct) ?? throw ApiException.NotFound("Comment");
        var post = await _db.Posts.FirstAsync(p => p.Id == c.PostId, ct);
        await _a.EnsureFamilyAsync(post.FamilyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (c.AuthorId != s.UserId && (s.IsStudent || !await _a.CanPermitAsync("community.manage_comments", post.FamilyId, ct))) throw ApiException.Forbidden("You cannot delete this comment.");
        c.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    // ------------------------------------------------------------ management
    private async Task EnsureSeeConfig(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden("Staff only.");
        foreach (var k in new[] { "community.manage_comment_categories", "community.manage_comment_templates", "community.view" }) if (await _a.CanPermitAsync(k, familyId, ct)) return;
        throw ApiException.Forbidden("Missing permission.");
    }

    public async Task<List<CommentCategoryDto>> Categories(Guid familyId, CancellationToken ct) { await EnsureSeeConfig(familyId, ct); return (await _db.CommentCategories.Where(c => c.FamilyId == familyId).OrderBy(c => c.DisplayOrder).ThenBy(c => c.Id).ToListAsync(ct)).Select(Dto).ToList(); }
    public async Task<List<CommentTemplateDto>> Templates(Guid familyId, CancellationToken ct) { await EnsureSeeConfig(familyId, ct); return (await _db.CommentTemplates.Where(c => c.FamilyId == familyId).OrderBy(c => c.DisplayOrder).ThenBy(c => c.Id).ToListAsync(ct)).Select(Dto).ToList(); }
    public async Task<List<ChoicesDto>> Preview(Guid familyId, string kind, CancellationToken ct) { KindOk(kind); await EnsureSeeConfig(familyId, ct); return await ChoicesFor(familyId, kind, ct); }

    public async Task<CommentCategoryDto> SaveCategory(Guid familyId, Guid? id, CommentCategoryWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comment_categories", familyId, ct);
        var ar = (w.NameAr ?? "").Trim(); var en = (w.NameEn ?? "").Trim();
        if (ar.Length == 0 && en.Length == 0) throw ApiException.Validation("name", "The category needs a name.");
        if (ar.Length > 40 || en.Length > 40) throw ApiException.Validation("name", "Name is too long (40).");
        if (w.AvailabilityScope is not ("both" or "community" or "reels")) throw ApiException.Validation("availabilityScope", "Scope must be both, community or reels.");
        CommentCategory c;
        if (id == null) { c = new CommentCategory { FamilyId = familyId, DisplayOrder = await _db.CommentCategories.CountAsync(x => x.FamilyId == familyId, ct), CreatedBy = _a.UserId }; _db.CommentCategories.Add(c); }
        else c = await _db.CommentCategories.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Category");
        c.NameAr = ar; c.NameEn = en; c.Emoji = (w.Emoji ?? "").Trim(); c.IsActive = w.IsActive; c.Scope = w.AvailabilityScope; c.UpdatedBy = _a.UserId;
        Audit(familyId, "interaction", c.Id.ToString(), id == null ? "category.create" : "category.edit", en); await _db.SaveChangesAsync(ct); return Dto(c);
    }

    public async Task<ApiResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comment_categories", familyId, ct);
        var c = await _db.CommentCategories.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Category");
        foreach (var t in await _db.CommentTemplates.Where(t => t.CategoryId == id).ToListAsync(ct)) t.IsDeleted = true;   // published comments keep their snapshot
        c.IsDeleted = true; Audit(familyId, "interaction", id.ToString(), "category.delete", ""); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> ReorderCategories(Guid familyId, List<Guid> ids, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comment_categories", familyId, ct);
        var rows = await _db.CommentCategories.Where(c => c.FamilyId == familyId).ToListAsync(ct);
        if (ids.Distinct().Count() != ids.Count || ids.Any(i => rows.All(r => r.Id != i))) throw ApiException.Validation("ids", "Ids must be distinct categories of this family.");
        var n = 0; foreach (var i in ids) rows.First(r => r.Id == i).DisplayOrder = n++;
        foreach (var r in rows.Where(r => !ids.Contains(r.Id)).OrderBy(r => r.DisplayOrder)) r.DisplayOrder = n++;
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<CommentTemplateDto> SaveTemplate(Guid familyId, Guid? id, CommentTemplateWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comment_templates", familyId, ct);
        if (!await _db.CommentCategories.AnyAsync(c => c.Id == w.CategoryId && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found in this family.");
        var ar = (w.TextAr ?? "").Trim(); var en = (w.TextEn ?? "").Trim();
        if (ar.Length == 0 && en.Length == 0) throw ApiException.Validation("text", "The comment needs a text.");
        if (ar.Length > 160 || en.Length > 160) throw ApiException.Validation("text", "Text is too long (160).");
        CommentTemplate t;
        if (id == null) { t = new CommentTemplate { FamilyId = familyId, DisplayOrder = await _db.CommentTemplates.CountAsync(x => x.CategoryId == w.CategoryId, ct), CreatedBy = _a.UserId }; _db.CommentTemplates.Add(t); }
        else
        {
            t = await _db.CommentTemplates.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Template");
            if (t.CategoryId != w.CategoryId) t.DisplayOrder = await _db.CommentTemplates.CountAsync(x => x.CategoryId == w.CategoryId, ct);
        }
        t.CategoryId = w.CategoryId; t.TextAr = ar; t.TextEn = en; t.Emoji = (w.Emoji ?? "").Trim(); t.IsActive = w.IsActive; t.UpdatedBy = _a.UserId;
        Audit(familyId, "interaction", t.Id.ToString(), id == null ? "template.create" : "template.edit", en); await _db.SaveChangesAsync(ct); return Dto(t);
    }

    public async Task<ApiResult> DeleteTemplate(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comment_templates", familyId, ct);
        var t = await _db.CommentTemplates.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Template");
        t.IsDeleted = true; Audit(familyId, "interaction", id.ToString(), "template.delete", ""); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> ReorderTemplates(Guid familyId, Guid categoryId, List<Guid> ids, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comment_templates", familyId, ct);
        var rows = await _db.CommentTemplates.Where(t => t.FamilyId == familyId && t.CategoryId == categoryId).ToListAsync(ct);
        if (ids.Distinct().Count() != ids.Count || ids.Any(i => rows.All(r => r.Id != i))) throw ApiException.Validation("ids", "Ids must be distinct templates of this category.");
        var n = 0; foreach (var i in ids) rows.First(r => r.Id == i).DisplayOrder = n++;
        foreach (var r in rows.Where(r => !ids.Contains(r.Id)).OrderBy(r => r.DisplayOrder)) r.DisplayOrder = n++;
        await _db.SaveChangesAsync(ct); return NoContent();
    }
}
