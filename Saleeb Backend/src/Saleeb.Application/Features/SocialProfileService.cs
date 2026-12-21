using Microsoft.EntityFrameworkCore;
using System.Text.Json;

namespace Saleeb.Application.Features;

public interface ISocialProfileService
{
    Task<MyProfileDto> Me(CancellationToken ct);
    Task<MyProfileDto> UpdateMe(MyProfileWrite w, CancellationToken ct);
    Task<PublicProfileDto> Profile(Guid userId, CancellationToken ct);
    Task<FriendsOverviewDto> Overview(CancellationToken ct);
    Task<List<PersonDto>> Search(string? q, CancellationToken ct);
    Task<List<PersonDto>> Mutual(Guid userId, CancellationToken ct);
    Task<ApiResult> Request(Guid userId, CancellationToken ct);
    Task<ApiResult> Cancel(Guid userId, CancellationToken ct);
    Task<ApiResult> Accept(Guid userId, CancellationToken ct);
    Task<ApiResult> Decline(Guid userId, CancellationToken ct);
    Task<ApiResult> Unfriend(Guid userId, CancellationToken ct);
    Task<ProfileLayoutDto> Layout(Guid familyId, CancellationToken ct);
    Task<ProfileLayoutDto> LayoutDraft(Guid familyId, CancellationToken ct);
    Task<ProfileLayoutDto> SaveLayoutDraft(Guid familyId, ProfileLayoutWrite w, CancellationToken ct);
    Task<ProfileLayoutDto> PublishLayout(Guid familyId, CancellationToken ct);
    Task<ApiResult> DiscardLayoutDraft(Guid familyId, CancellationToken ct);
}

public sealed class SocialProfileService : ServiceBase, ISocialProfileService
{
    private const int MaxJsonBytes = 128 * 1024;
    private static readonly string[] DefaultEditable = { "picture", "bio", "fullName", "birthDate", "confessionFather", "confessionChurch" };

    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;

    public SocialProfileService(IAppDbContext db, IAccessService a, IClock c) { _db = db; _a = a; _clock = c; }

    private static string NameOf(User u) => u.DisplayName ?? u.FullName;
    private static List<string> Talents(string? json) { try { return string.IsNullOrWhiteSpace(json) ? new() : JsonSerializer.Deserialize<List<string>>(json) ?? new(); } catch (JsonException) { return new(); } }

    private async Task<Guid?> FamilyOf(Guid userId, CancellationToken ct) => await _db.FamilyMembers.Where(m => m.UserId == userId).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
    private async Task<bool> SameFamily(Guid a, Guid b, CancellationToken ct) => await _db.FamilyMembers.AnyAsync(x => x.UserId == a && _db.FamilyMembers.Any(y => y.UserId == b && y.FamilyId == x.FamilyId), ct);

    private async Task<List<Guid>> FriendIds(Guid me, CancellationToken ct) =>
        await _db.Friendships.Where(f => f.Status == "accepted" && (f.RequesterId == me || f.ReceiverId == me)).Select(f => f.RequesterId == me ? f.ReceiverId : f.RequesterId).ToListAsync(ct);

    private async Task<List<PersonDto>> People(IEnumerable<Guid> ids, CancellationToken ct)
    {
        var list = ids.ToList();
        return await _db.Users.Where(u => list.Contains(u.Id)).OrderBy(u => u.DisplayName ?? u.FullName).Select(u => new PersonDto(u.Id, u.DisplayName ?? u.FullName, u.Avatar, u.Role)).ToListAsync(ct);
    }

    // ------------------------------------------------------------------ own profile
    public async Task<MyProfileDto> Me(CancellationToken ct)
    {
        var me = _a.UserId; var u = await _db.Users.FirstAsync(x => x.Id == me, ct);
        var fam = await FamilyOf(me, ct);
        var famInfo = fam == null ? null : await _db.Families.Where(f => f.Id == fam).Select(f => new { f.Name, f.NameEn }).FirstOrDefaultAsync(ct);
        var famName = famInfo?.Name ?? "";
        var place = await (from ga in _db.GroupAssignments where ga.UserId == me && ga.To == null join g in _db.Groups on ga.GroupId equals g.Id join st in _db.Stages on g.StageId equals st.Id select new { Group = g.Name, GroupEn = g.NameEn, Stage = st.Name, StageEn = st.NameEn }).FirstOrDefaultAsync(ct);
        return new MyProfileDto(u.Id, u.Role, u.FullName, NameOf(u), u.Phone, u.Avatar, u.Bio ?? "", u.BirthDate, u.ConfessionFather ?? "", u.ConfessionChurch ?? "", Talents(u.TalentsJson), fam, famName, place?.Stage ?? "", place?.Group ?? "", (await FriendIds(me, ct)).Count,
            u.BioEn, u.ConfessionFatherEn, u.ConfessionChurchEn, famInfo?.NameEn, place?.StageEn, place?.GroupEn);
    }

    public async Task<MyProfileDto> UpdateMe(MyProfileWrite w, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var u = await _db.Users.FirstAsync(x => x.Id == s.UserId, ct);
        if (s.IsStudent)
        {
            // The family's published layout decides which fields a student may change (default: the shipped set).
            var fam = await FamilyOf(u.Id, ct); var editable = DefaultEditable.ToHashSet(); var bioMax = 150;
            var json = fam == null ? null : await _db.ProfileLayouts.Where(l => l.FamilyId == fam && l.Status == "published").Select(l => l.Json).FirstOrDefaultAsync(ct);
            if (json != null)
            {
                using var doc = JsonDocument.Parse(json);
                if (doc.RootElement.TryGetProperty("editable", out var ed) && ed.ValueKind == JsonValueKind.Array) editable = ed.EnumerateArray().Select(e => e.GetString() ?? "").ToHashSet();
                if (doc.RootElement.TryGetProperty("bioMaxLength", out var bm) && bm.TryGetInt32(out var n)) bioMax = n;
            }
            void Need(bool present, string field) { if (present && !editable.Contains(field)) throw ApiException.Forbidden($"The field '{field}' is not editable in your family."); }
            Need(w.FullName != null, "fullName"); Need(w.Bio != null, "bio"); Need(w.BioEn != null, "bio"); Need(w.BirthDate != null, "birthDate"); Need(w.ConfessionFather != null, "confessionFather"); Need(w.ConfessionFatherEn != null, "confessionFather"); Need(w.ConfessionChurch != null, "confessionChurch"); Need(w.ConfessionChurchEn != null, "confessionChurch"); Need(w.Talents != null, "talents"); Need(w.Avatar != null, "picture");
            if (w.DisplayName != null) throw ApiException.Forbidden("Students cannot change the display name.");
            if (w.Bio != null && w.Bio.Trim().Length > bioMax) throw ApiException.Validation("bio", $"Bio is longer than {bioMax} characters.");
            if (w.BioEn != null && w.BioEn.Trim().Length > bioMax) throw ApiException.Validation("bioEn", $"Bio is longer than {bioMax} characters.");
            if (w.FullName != null && w.FullName.Trim().Split(' ', StringSplitOptions.RemoveEmptyEntries).Length < 2) throw ApiException.Validation("fullName", "Enter at least two names.");
        }
        if (w.BirthDate is { } b && (b > _clock.UtcNow || b < _clock.UtcNow.AddYears(-100))) throw ApiException.Validation("birthDate", "Birth date is not valid.");
        if (w.FullName != null) u.FullName = w.FullName.Trim();
        if (w.DisplayName != null) u.DisplayName = string.IsNullOrWhiteSpace(w.DisplayName) ? null : w.DisplayName.Trim();
        if (w.Bio != null) u.Bio = w.Bio.Trim();
        if (w.BioEn != null) u.BioEn = string.IsNullOrWhiteSpace(w.BioEn) ? null : w.BioEn.Trim();
        if (w.BirthDate != null) u.BirthDate = w.BirthDate;
        if (w.ConfessionFather != null) u.ConfessionFather = w.ConfessionFather.Trim();
        if (w.ConfessionFatherEn != null) u.ConfessionFatherEn = string.IsNullOrWhiteSpace(w.ConfessionFatherEn) ? null : w.ConfessionFatherEn.Trim();
        if (w.ConfessionChurch != null) u.ConfessionChurch = w.ConfessionChurch.Trim();
        if (w.ConfessionChurchEn != null) u.ConfessionChurchEn = string.IsNullOrWhiteSpace(w.ConfessionChurchEn) ? null : w.ConfessionChurchEn.Trim();
        if (w.Talents != null) u.TalentsJson = JsonSerializer.Serialize(w.Talents.Where(t => !string.IsNullOrWhiteSpace(t)).Distinct().Take(20));
        if (w.Avatar != null) u.Avatar = string.IsNullOrWhiteSpace(w.Avatar) ? null : w.Avatar;
        u.UpdatedBy = u.Id; await _db.SaveChangesAsync(ct);
        return await Me(ct);
    }

    // ------------------------------------------------------------------ public profile + friends
    private async Task<string> RelationAsync(Guid me, Guid other, CancellationToken ct)
    {
        if (me == other) return "self";
        var f = await _db.Friendships.Where(x => (x.RequesterId == me && x.ReceiverId == other) || (x.RequesterId == other && x.ReceiverId == me)).OrderByDescending(x => x.CreatedAt).FirstOrDefaultAsync(ct);
        return f == null ? "none" : f.Status == "accepted" ? "friends" : f.Status == "pending" ? (f.RequesterId == me ? "requestSent" : "requestReceived") : f.Status == "declined" ? "requestRejected" : f.Status == "cancelled" ? "requestCancelled" : "none";
    }

    /// <summary>Mirrors ChatService.CanChat so the profile only shows a chat button the server will accept.</summary>
    private async Task<bool> CanChatAsync(Guid me, Guid other, CancellationToken ct)
    {
        if (me == other) return false;
        var a = await _db.Users.Where(u => u.Id == me).Select(u => new { u.Role, u.Status }).FirstOrDefaultAsync(ct);
        var b = await _db.Users.Where(u => u.Id == other).Select(u => new { u.Role, u.Status }).FirstOrDefaultAsync(ct);
        if (a == null || b == null || a.Status != "active" || b.Status != "active") return false;
        if (a.Role == Roles.Student && b.Role == Roles.Student) return false;
        if (a.Role == Roles.Admin || b.Role == Roles.Admin) return true;
        return await SameFamily(me, other, ct);
    }

    public async Task<PublicProfileDto> Profile(Guid userId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var me = s.UserId;
        var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == userId, ct) ?? throw ApiException.NotFound("User");
        if (me != userId && s.Role != Roles.Admin && !await SameFamily(me, userId, ct)) throw ApiException.NotFound("User");
        var fam = await FamilyOf(userId, ct); var friends = await FriendIds(userId, ct);
        var mine = me == userId ? friends : await FriendIds(me, ct);
        var posts = await _db.Posts.CountAsync(p => p.AuthorId == userId && p.Status == "published", ct);
        return new PublicProfileDto(u.Id, u.Role, NameOf(u), u.Avatar, u.Bio ?? "", fam, friends.Count, posts, await RelationAsync(me, userId, ct), me == userId ? 0 : friends.Intersect(mine).Count(), await CanChatAsync(me, userId, ct), u.BioEn);
    }

    public async Task<FriendsOverviewDto> Overview(CancellationToken ct)
    {
        var me = _a.UserId;
        var friends = await People(await FriendIds(me, ct), ct);
        var incoming = await _db.Friendships.Where(f => f.ReceiverId == me && f.Status == "pending").OrderByDescending(f => f.CreatedAt).Select(f => new { f.RequesterId, f.CreatedAt }).ToListAsync(ct);
        var people = (await People(incoming.Select(i => i.RequesterId), ct)).ToDictionary(p => p.Id);
        var sent = await People(await _db.Friendships.Where(f => f.RequesterId == me && f.Status == "pending").Select(f => f.ReceiverId).ToListAsync(ct), ct);
        return new FriendsOverviewDto(friends, incoming.Where(i => people.ContainsKey(i.RequesterId)).Select(i => new FriendRequestDto(people[i.RequesterId], i.CreatedAt)).ToList(), sent);
    }

    public async Task<List<PersonDto>> Search(string? q, CancellationToken ct)
    {
        var me = _a.UserId; var fams = await _db.FamilyMembers.Where(m => m.UserId == me).Select(m => m.FamilyId).ToListAsync(ct);
        var query = _db.Users.Where(u => u.Role == Roles.Student && u.Status == "active" && u.Id != me && _db.FamilyMembers.Any(m => m.UserId == u.Id && fams.Contains(m.FamilyId)));
        if (!string.IsNullOrWhiteSpace(q)) { var like = Text.Like(q!); query = query.Where(u => EF.Functions.Like(u.FullName, like, "\\") || (u.DisplayName != null && EF.Functions.Like(u.DisplayName, like, "\\"))); }
        return await query.OrderBy(u => u.DisplayName ?? u.FullName).Take(30).Select(u => new PersonDto(u.Id, u.DisplayName ?? u.FullName, u.Avatar, u.Role)).ToListAsync(ct);
    }

    public async Task<List<PersonDto>> Mutual(Guid userId, CancellationToken ct)
    {
        var me = _a.UserId; var s = await _a.ScopeAsync(ct);
        if (me == userId || (s.Role != Roles.Admin && !await SameFamily(me, userId, ct))) return new();
        return await People((await FriendIds(me, ct)).Intersect(await FriendIds(userId, ct)), ct);
    }

    private async Task<Friendship?> Pair(Guid a, Guid b, CancellationToken ct) =>
        await _db.Friendships.Where(x => (x.RequesterId == a && x.ReceiverId == b) || (x.RequesterId == b && x.ReceiverId == a)).OrderByDescending(x => x.CreatedAt).FirstOrDefaultAsync(ct);

    public async Task<ApiResult> Request(Guid userId, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); var me = s.UserId;
        if (me == userId) throw ApiException.Validation("userId", "You cannot send a request to yourself.");
        var other = await _db.Users.FirstOrDefaultAsync(x => x.Id == userId && x.Role == Roles.Student && x.Status == "active", ct) ?? throw ApiException.NotFound("Student");
        if (!s.IsStudent) throw ApiException.Forbidden("Only students can make friends.");
        if (!await SameFamily(me, userId, ct)) throw ApiException.NotFound("Student");
        var f = await Pair(me, userId, ct);
        if (f is { Status: "accepted" }) throw ApiException.Conflict("You are already friends.", "already_friends");
        if (f is { Status: "pending" }) throw ApiException.Conflict(f.RequesterId == me ? "Request already sent." : "This student already sent you a request; accept it.", "request_exists");
        if (f != null) { f.RequesterId = me; f.ReceiverId = userId; f.Status = "pending"; f.UpdatedBy = me; }
        else _db.Friendships.Add(new Friendship { RequesterId = me, ReceiverId = userId, CreatedBy = me });
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    private async Task<Friendship> Pending(Guid me, Guid other, bool iAmReceiver, CancellationToken ct) =>
        await _db.Friendships.FirstOrDefaultAsync(x => x.Status == "pending" && (iAmReceiver ? x.ReceiverId == me && x.RequesterId == other : x.RequesterId == me && x.ReceiverId == other), ct) ?? throw ApiException.NotFound("Friend request");

    public async Task<ApiResult> Cancel(Guid userId, CancellationToken ct) { var f = await Pending(_a.UserId, userId, false, ct); f.Status = "cancelled"; f.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct); return NoContent(); }
    public async Task<ApiResult> Accept(Guid userId, CancellationToken ct) { var f = await Pending(_a.UserId, userId, true, ct); f.Status = "accepted"; f.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct); return NoContent(); }
    public async Task<ApiResult> Decline(Guid userId, CancellationToken ct) { var f = await Pending(_a.UserId, userId, true, ct); f.Status = "declined"; f.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct); return NoContent(); }

    public async Task<ApiResult> Unfriend(Guid userId, CancellationToken ct)
    {
        var me = _a.UserId; var f = await _db.Friendships.FirstOrDefaultAsync(x => x.Status == "accepted" && ((x.RequesterId == me && x.ReceiverId == userId) || (x.RequesterId == userId && x.ReceiverId == me)), ct) ?? throw ApiException.NotFound("Friendship");
        f.Status = "cancelled"; f.UpdatedBy = me; await _db.SaveChangesAsync(ct); return NoContent();
    }

    // ------------------------------------------------------------------ profile layout (My Account page)
    private static JsonElement Parse(string json) => JsonDocument.Parse(json).RootElement.Clone();
    private static string Validate(JsonElement layout)
    {
        if (layout.ValueKind != JsonValueKind.Object) throw ApiException.Validation("layout", "Layout must be a JSON object.");
        var raw = layout.GetRawText(); if (raw.Length > MaxJsonBytes) throw ApiException.Validation("layout", "Layout is too large.");
        return raw;
    }
    private static ProfileLayoutDto Dto(Guid fam, string status, string json, DateTime? pub, DateTime upd) => new(fam, status, Parse(json), pub, upd);

    /// <summary>The published layout every family member sees ({} = nothing configured: the app uses its defaults).</summary>
    public async Task<ProfileLayoutDto> Layout(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var l = await _db.ProfileLayouts.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.Status == "published", ct);
        return l == null ? new ProfileLayoutDto(familyId, "published", Parse("{}"), null, _clock.UtcNow) : Dto(familyId, "published", l.Json, l.PublishedAt, l.UpdatedAt ?? l.CreatedAt);
    }

    public async Task<ProfileLayoutDto> LayoutDraft(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("profile_layout.view", familyId, ct);
        var d = await _db.ProfileLayouts.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.Status == "draft", ct);
        if (d != null) return Dto(familyId, "draft", d.Json, null, d.UpdatedAt ?? d.CreatedAt);
        var pub = await _db.ProfileLayouts.Where(x => x.FamilyId == familyId && x.Status == "published").Select(x => x.Json).FirstOrDefaultAsync(ct) ?? "{}";
        return Dto(familyId, "draft", pub, null, _clock.UtcNow);
    }

    public async Task<ProfileLayoutDto> SaveLayoutDraft(Guid familyId, ProfileLayoutWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("profile_layout.manage", familyId, ct);
        var raw = Validate(w.Layout);
        var d = await _db.ProfileLayouts.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.Status == "draft", ct);
        if (d == null) { d = new ProfileLayoutRecord { FamilyId = familyId, Status = "draft", CreatedBy = _a.UserId }; _db.ProfileLayouts.Add(d); }
        d.Json = raw; d.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct);
        return Dto(familyId, "draft", d.Json, null, d.UpdatedAt ?? d.CreatedAt);
    }

    public async Task<ProfileLayoutDto> PublishLayout(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("profile_layout.publish", familyId, ct);
        var d = await _db.ProfileLayouts.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.Status == "draft", ct) ?? throw ApiException.Conflict("There is no draft to publish.", "no_draft");
        var now = _clock.UtcNow; var live = await _db.ProfileLayouts.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.Status == "published", ct);
        if (live == null) { live = new ProfileLayoutRecord { FamilyId = familyId, Status = "published", CreatedBy = _a.UserId }; _db.ProfileLayouts.Add(live); }
        live.Json = d.Json; live.PublishedAt = now; live.PublishedBy = _a.UserId; d.IsDeleted = true; d.UpdatedBy = _a.UserId;
        await _db.SaveChangesAsync(ct);
        return Dto(familyId, "published", live.Json, now, now);
    }

    public async Task<ApiResult> DiscardLayoutDraft(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("profile_layout.manage", familyId, ct);
        var d = await _db.ProfileLayouts.FirstOrDefaultAsync(x => x.FamilyId == familyId && x.Status == "draft", ct);
        if (d != null) { d.IsDeleted = true; d.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct); }
        return NoContent();
    }
}
