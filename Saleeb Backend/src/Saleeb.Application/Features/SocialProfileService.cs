using Microsoft.EntityFrameworkCore;
using System.Text.Json;

namespace Saleeb.Application.Features;

public interface ISocialProfileService
{
    Task<MyProfileDto> Me(CancellationToken ct);
    Task<MyProfileDto> UpdateMe(MyProfileWrite w, CancellationToken ct);
    Task<ApiResult> UpdateStudentProfile(StudentBioWrite w, CancellationToken ct);
    Task<ApiResult> RequestAvatar(AvatarRequestWrite w, CancellationToken ct);
    Task<List<PendingAvatarReviewDto>> PendingAvatars(CancellationToken ct);
    Task<ApiResult> ReviewAvatar(Guid studentId, bool approve, CancellationToken ct);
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
    private static readonly IReadOnlyDictionary<string, (string English, string Arabic)> StudentBioPhrases = new Dictionary<string, (string, string)>
    {
        ["learning"] = ("I love learning new things.", "أحب تعلم أشياء جديدة."),
        ["helping"] = ("I enjoy helping people around me.", "أحب مساعدة من حولي."),
        ["reading"] = ("I enjoy reading and discovering stories.", "أحب القراءة واكتشاف القصص."),
        ["art"] = ("I enjoy drawing and making art.", "أحب الرسم وصنع الأعمال الفنية."),
        ["music"] = ("Music and singing make me happy.", "الموسيقى والغناء يسعدانني."),
        ["sports"] = ("I love sports and trying new activities.", "أحب الرياضة وتجربة أنشطة جديدة."),
        ["creating"] = ("I enjoy technology and creating things.", "أحب التكنولوجيا وصنع أشياء جديدة."),
        ["friends"] = ("I am cheerful and enjoy making new friends.", "أنا بشوش وأحب تكوين صداقات جديدة."),
        ["difference"] = ("I hope to make a positive difference.", "أتمنى أن أترك أثرًا إيجابيًا."),
        ["nature"] = ("I love exploring nature.", "أحب استكشاف الطبيعة."),
        ["animals"] = ("I like animals and caring for them.", "أحب الحيوانات والاهتمام بها."),
        ["puzzles"] = ("I enjoy solving puzzles.", "أستمتع بحل الألغاز."),
        ["science"] = ("I love learning about science.", "أحب تعلم العلوم."),
        ["building"] = ("I enjoy building and fixing things.", "أحب تركيب الأشياء وإصلاحها."),
        ["stories"] = ("I like writing stories and poems.", "أحب كتابة القصص والشعر."),
        ["photography"] = ("I enjoy taking photos of special moments.", "أحب تصوير اللحظات الجميلة."),
        ["dancing"] = ("I love dancing to music.", "أحب الرقص على الموسيقى."),
        ["football"] = ("I enjoy playing football with my friends.", "أستمتع بلعب كرة القدم مع أصدقائي."),
        ["swimming"] = ("I love swimming and being in the water.", "أحب السباحة والمرح في الماء."),
        ["cooking"] = ("I like trying new foods and recipes.", "أحب تجربة أطعمة ووصفات جديدة."),
        ["crafts"] = ("I enjoy making things with my hands.", "أحب صنع الأشياء بيدي."),
        ["languages"] = ("I love learning new languages.", "أحب تعلم لغات جديدة."),
        ["plants"] = ("I enjoy caring for plants.", "أستمتع بالعناية بالنباتات."),
        ["home"] = ("I like helping at home.", "أحب المساعدة في المنزل."),
        ["teamwork"] = ("I enjoy teamwork and working together.", "أحب العمل بروح الفريق."),
        ["kind"] = ("I try to be kind to everyone.", "أحاول أن أكون لطيفًا مع الجميع."),
        ["best"] = ("I always try my best.", "أبذل قصارى جهدي دائمًا."),
        ["meeting"] = ("I enjoy meeting new people.", "أستمتع بالتعرف على أشخاص جدد."),
        ["smiles"] = ("I like making people smile.", "أحب أن أرسم الابتسامة على وجوه الآخرين."),
        ["family"] = ("I enjoy spending time with my family.", "أحب قضاء الوقت مع عائلتي."),
        ["history"] = ("I like learning about history.", "أحب تعلم التاريخ."),
        ["brainGames"] = ("I enjoy puzzles and brain games.", "أستمتع بالألغاز وألعاب الذكاء."),
        ["basketball"] = ("I love playing basketball.", "أحب لعب كرة السلة."),
        ["running"] = ("I enjoy running and staying active.", "أحب الجري والحفاظ على نشاطي."),
        ["exploring"] = ("I like exploring new places.", "أحب اكتشاف أماكن جديدة."),
        ["technology"] = ("I enjoy creating things with technology.", "أستمتع بابتكار أشياء بالتكنولوجيا."),
        ["design"] = ("I like designing and decorating.", "أحب التصميم والتزيين."),
        ["singingTogether"] = ("I enjoy singing with others.", "أحب الغناء مع الآخرين."),
        ["instruments"] = ("I love playing musical instruments.", "أحب عزف الآلات الموسيقية."),
        ["performance"] = ("I enjoy acting and performing.", "أستمتع بالتمثيل وتقديم العروض."),
        ["sharing"] = ("I like sharing what I learn.", "أحب مشاركة ما أتعلمه."),
        ["community"] = ("I enjoy being part of my community.", "أحب أن أكون جزءًا من مجتمعي."),
        ["care"] = ("I care about the people around me.", "أهتم بالأشخاص من حولي."),
        ["reflection"] = ("I enjoy quiet moments and reflection.", "أحب لحظات الهدوء والتأمل."),
        ["goals"] = ("I like setting goals and reaching them.", "أحب وضع الأهداف وتحقيقها."),
        ["resilience"] = ("I learn from mistakes and keep trying.", "أتعلم من أخطائي وأواصل المحاولة."),
        ["celebration"] = ("I love celebrating special moments.", "أحب الاحتفال باللحظات المميزة."),
        ["bible"] = ("I enjoy reading the Bible.", "أحب قراءة الكتاب المقدس."),
        ["curious"] = ("I am curious about how things work.", "لدي فضول لمعرفة كيفية عمل الأشياء."),
        ["everyday"] = ("I hope to grow and learn every day.", "أتمنى أن أتطور وأتعلم كل يوم."),
    };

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
            u.BioEn, u.ConfessionFatherEn, u.ConfessionChurchEn, famInfo?.NameEn, place?.StageEn, place?.GroupEn, u.PendingAvatar);
    }

    public async Task<MyProfileDto> UpdateMe(MyProfileWrite w, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) throw ApiException.Forbidden("Students cannot edit protected account data. Bio and hobbies are managed through the dedicated student profile route.");
        var u = await _db.Users.FirstAsync(x => x.Id == s.UserId, ct);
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
        if (w.Talents != null) u.TalentsJson = JsonSerializer.Serialize(w.Talents.Where(t => !string.IsNullOrWhiteSpace(t)).Distinct().Take(50));
        if (w.Avatar != null) u.Avatar = MediaReference.Validate(w.Avatar, "avatar");
        u.UpdatedBy = u.Id; await _db.SaveChangesAsync(ct);
        return await Me(ct);
    }

    public async Task<ApiResult> UpdateStudentProfile(StudentBioWrite w, CancellationToken ct)
    {
        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsStudent) throw ApiException.Forbidden("This endpoint is reserved for student profile details.");
        if (w.PhraseIds.Count > 3 || w.PhraseIds.Distinct(StringComparer.Ordinal).Count() != w.PhraseIds.Count)
            throw ApiException.Validation("phraseIds", "Choose up to three different bio statements.");
        var phrases = new List<string>(w.PhraseIds.Count);
        foreach (var id in w.PhraseIds)
        {
            if (!StudentBioPhrases.TryGetValue(id, out var phrase)) throw ApiException.Validation("phraseIds", "A selected bio statement is not available.");
            phrases.Add(w.IsArabic ? phrase.Arabic : phrase.English);
        }
        var bio = string.Join("\n", phrases);
        var talents = w.Talents
            .Where(t => !string.IsNullOrWhiteSpace(t))
            .Select(t => t.Trim())
            .Distinct(StringComparer.Ordinal)
            .ToList();
        if (talents.Count > 50) throw ApiException.Validation("talents", "Choose no more than 50 hobbies.");
        if (talents.Any(t => t.Length > 80)) throw ApiException.Validation("talents", "A hobby name is too long.");
        var talentsJson = JsonSerializer.Serialize(talents);
        if (talentsJson.Length > 2000) throw ApiException.Validation("talents", "The selected hobby list is too large.");

        var user = await _db.Users.FirstAsync(x => x.Id == scope.UserId, ct);
        user.Bio = bio;
        user.TalentsJson = talentsJson;
        user.UpdatedBy = user.Id;
        await _db.SaveChangesAsync(ct);
        return ApiResult.Ok();
    }

    public async Task<ApiResult> RequestAvatar(AvatarRequestWrite w, CancellationToken ct)
    {
        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsStudent) throw ApiException.Forbidden("Only students may submit a profile picture for approval.");
        var user = await _db.Users.FirstAsync(x => x.Id == scope.UserId, ct);
        var avatar = MediaReference.Validate(w.Avatar, "avatar");
        if (string.IsNullOrWhiteSpace(avatar)) throw ApiException.Validation("avatar", "Choose a profile picture.");
        user.PendingAvatar = avatar;
        user.UpdatedBy = user.Id;
        await _db.SaveChangesAsync(ct);
        return ApiResult.Ok();
    }

    public async Task<List<PendingAvatarReviewDto>> PendingAvatars(CancellationToken ct)
    {
        if ((await _a.ScopeAsync(ct)).IsStudent) throw ApiException.Forbidden();
        var studentIds = await _a.StudentIdsInScopeAsync(null, ct);
        var rows = await _db.Users.Where(u => u.Role == Roles.Student && u.Status == "active" && u.PendingAvatar != null && studentIds.Contains(u.Id))
            .OrderBy(u => u.FullName).Take(300).Select(u => new PendingAvatarReviewDto(u.Id, u.DisplayName ?? u.FullName, u.Avatar, u.PendingAvatar!)).ToListAsync(ct);
        return rows;
    }

    public async Task<ApiResult> ReviewAvatar(Guid studentId, bool approve, CancellationToken ct)
    {
        if ((await _a.ScopeAsync(ct)).IsStudent) throw ApiException.Forbidden();
        await _a.EnsureStudentAsync(studentId, null, ct);
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == studentId && u.Role == Roles.Student && u.PendingAvatar != null, ct)
            ?? throw ApiException.NotFound("Pending profile picture");
        if (approve) user.Avatar = user.PendingAvatar;
        user.PendingAvatar = null;
        user.UpdatedBy = _a.UserId;
        await _db.SaveChangesAsync(ct);
        return ApiResult.Ok();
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
        return new PublicProfileDto(u.Id, u.Role, NameOf(u), u.Avatar, u.Bio ?? "", fam, friends.Count, posts, await RelationAsync(me, userId, ct), me == userId ? 0 : friends.Intersect(mine).Count(), await CanChatAsync(me, userId, ct), u.BioEn, me == userId ? u.PendingAvatar : null, Talents(u.TalentsJson));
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
        var query = _db.Users.Where(u => u.Status == "active" && u.Id != me && _db.FamilyMembers.Any(m => m.UserId == u.Id && fams.Contains(m.FamilyId)));
        if (!string.IsNullOrWhiteSpace(q)) { var like = Text.Like(q!); query = query.Where(u => EF.Functions.Like(u.FullName, like, "\\") || (u.DisplayName != null && EF.Functions.Like(u.DisplayName, like, "\\"))); }
        return await query.OrderBy(u => u.DisplayName ?? u.FullName).Take(500).Select(u => new PersonDto(u.Id, u.DisplayName ?? u.FullName, u.Avatar, u.Role)).ToListAsync(ct);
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
        if (!await _db.Users.AnyAsync(x => x.Id == userId && x.Status == "active", ct) || !await SameFamily(me, userId, ct)) throw ApiException.NotFound("User");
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
