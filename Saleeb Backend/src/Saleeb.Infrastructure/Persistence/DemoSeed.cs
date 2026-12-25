using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Permissions;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence;

/// <summary>
/// Demo data set (only when Seed:DemoData=true). It runs on every start and keeps the database in step with the seed files:
/// rows that are missing are inserted, and (in <see cref="DemoSeedMode.Sync"/>) seeded rows that already exist are updated
/// to the values in the files. Rows created in the app are never touched, and nothing is deleted.
/// The rows come from JSON files embedded in this assembly (Seed/Data, converted from the former Flutter mock data).
/// Every row gets a deterministic id: rows with a legacy id use it, link/setting rows use their natural key
/// (for example family + user), so the same seed row always maps to the same database row.
/// All demo accounts share ONE password that comes from configuration (Seed:DemoPassword); no password is stored in the data files.
/// An existing account keeps its current password, lockout state and credential version, so a password changed in the app survives restarts.
/// The set covers every user type: student, servant, assistant secretary, secretary and a demo administrator (<c>ADM-1001</c>).
/// </summary>
internal sealed class DemoSeed
{
    private readonly AppDbContext _db;
    private readonly DateTime _now = DateTime.UtcNow;
    private readonly string _passwordHash, _adminPasswordHash;
    private readonly IPasswordService _pw;
    private readonly string _demoPassword, _adminPassword;
    private readonly bool _resetPasswords;
    private readonly List<object> _pending = new();
    private readonly HashSet<Guid> _autoIds = new();
    private int _inserted, _updated, _passwordsReset;

    private DemoSeed(AppDbContext db, IPasswordService pw, string demoPassword, string adminPassword, bool resetPasswords)
    {
        _db = db; _pw = pw; _demoPassword = demoPassword; _adminPassword = adminPassword; _resetPasswords = resetPasswords;
        _passwordHash = pw.Hash(demoPassword);
        _adminPasswordHash = adminPassword == demoPassword ? _passwordHash : pw.Hash(adminPassword);
    }

    /// <param name="demoPassword">Password of every demo account except administrators.</param>
    /// <param name="adminPassword">Password of the demo administrator accounts (role admin, e.g. ADM-1001).</param>
    /// <param name="resetPasswords">When true, existing demo accounts whose password differs are set back to these passwords (and their old tokens are revoked).</param>
    public static async Task<string> RunAsync(AppDbContext db, IPasswordService pw, string demoPassword, string adminPassword, DemoSeedMode mode, bool resetPasswords, CancellationToken ct = default)
    {
        var s = new DemoSeed(db, pw, demoPassword, adminPassword, resetPasswords);
        await s.BuildAsync(ct);
        await s.SyncAsync(mode == DemoSeedMode.Sync, ct);
        await db.SaveChangesAsync(ct);
        return $"inserted={s._inserted}, updated={s._updated}, passwordsReset={s._passwordsReset}; {s.Summary()}";
    }

    // ------------------------------------------------------------------ data access
    public static Guid Id(string legacy)
    {
        var h = SHA256.HashData(Encoding.UTF8.GetBytes("saleeb-seed:" + legacy));
        return new Guid(h.AsSpan(0, 16));
    }

    private static JsonElement Load(string name)
    {
        using var s = typeof(DemoSeed).Assembly.GetManifestResourceStream($"seed.{name}.json")
            ?? throw new InvalidOperationException($"Embedded seed file '{name}' is missing.");
        return JsonDocument.Parse(s).RootElement.Clone();
    }
    private static List<JsonElement> Rows(string name) => Load(name).EnumerateArray().ToList();

    private static string? Str(JsonElement e, string k) => e.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() : null;
    private static int Int(JsonElement e, string k, int d = 0) => e.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.Number ? v.GetInt32() : d;
    private static bool Bool(JsonElement e, string k, bool d = false) => e.TryGetProperty(k, out var v) && v.ValueKind is JsonValueKind.True or JsonValueKind.False ? v.GetBoolean() : d;
    private static List<string> Strs(JsonElement e, string k) => e.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.Array ? v.EnumerateArray().Where(x => x.ValueKind == JsonValueKind.String).Select(x => x.GetString()!).ToList() : new();
    private static DateTime Utc(string? s) => s != null && DateTime.TryParse(s, null, System.Globalization.DateTimeStyles.AdjustToUniversal | System.Globalization.DateTimeStyles.AssumeUniversal, out var d) ? d : DateTime.UtcNow;

    // ------------------------------------------------------------------ state
    private readonly HashSet<Guid> _users = new(), _groups = new(), _products = new(), _posts = new(), _challenges = new(), _competitions = new(), _categories = new(), _families = new(), _stages = new();
    private readonly Dictionary<Guid, Guid> _userFamily = new(), _groupFamily = new();
    private readonly Dictionary<Guid, string> _userRole = new();
    private readonly Dictionary<string, int> _counts = new();
    private void Add<T>(T entity) where T : class
    {
        // Link/setting rows have no legacy id: derive a stable id from their natural key so every run maps to the same row.
        if (entity is BaseEntity be && NaturalKey(entity) is { } key)
        {
            var id = Id($"auto:{typeof(T).Name}:{key}");
            for (var n = 2; !_autoIds.Add(id); n++) id = Id($"auto:{typeof(T).Name}:{key}#{n}");
            be.Id = id;
        }
        _pending.Add(entity);
        _counts[typeof(T).Name] = _counts.GetValueOrDefault(typeof(T).Name) + 1;
    }

    /// <summary>Natural key of every seeded type that is created without a legacy id (null = the row sets its own id).</summary>
    private static string? NaturalKey(object e) => e switch
    {
        AppSetting x => x.Key,
        AttendancePolicy x => $"{x.FamilyId}",
        AttendanceRecord x => $"{x.SessionId}:{x.StudentId}",
        ChatReaction x => $"{x.MessageId}:{x.UserId}",
        ContentSetting x => $"{x.FamilyId}:{x.Key}",
        ConversationMember x => $"{x.ConversationId}:{x.UserId}",
        EventRegistration x => $"{x.EventId}:{x.UserId}",
        FamilyMember x => $"{x.FamilyId}:{x.UserId}",
        FamilyWheelCfg x => $"{x.FamilyId}",
        GamiExtra x => $"{x.Kind}:{x.TargetId}",
        GamiTarget x => $"{x.Kind}:{x.TargetId}:{x.GroupId}:{x.StudentId}",
        GroupAssignment x => $"{x.GroupId}:{x.UserId}:{x.AssignmentRole}",
        HomeConfig x => $"{x.FamilyId}:{x.Status}",
        LegacyChallengeProgress x => $"{x.ChallengeId}:{x.StudentId}",
        Notification x => $"{x.UserId}:{x.Type}:{x.Title}:{x.Link}",
        ProfileLayoutRecord x => $"{x.FamilyId}:{x.Status}",
        StudentPublishGrant x => $"{x.FamilyId}:{x.StudentId}:{x.Kind}",
        _ => null,
    };

    // ------------------------------------------------------------------ sync with the database
    private async Task SyncAsync(bool updateExisting, CancellationToken ct)
    {
        var sync = typeof(DemoSeed).GetMethod(nameof(SyncTypeAsync), BindingFlags.NonPublic | BindingFlags.Instance)!;
        // Types in the order they were first built (parents before children); EF orders the final inserts by foreign keys anyway.
        foreach (var group in _pending.GroupBy(e => e.GetType()))
        {
            if (!typeof(BaseEntity).IsAssignableFrom(group.Key)) throw new InvalidOperationException($"Seed type {group.Key.Name} has no id.");
            await (Task)sync.MakeGenericMethod(group.Key).Invoke(this, new object[] { group.ToList(), updateExisting, ct })!;
        }
    }

    private async Task SyncTypeAsync<T>(List<object> rows, bool updateExisting, CancellationToken ct) where T : BaseEntity
    {
        var items = rows.Cast<T>().ToList();
        var existing = new Dictionary<Guid, T>();
        foreach (var chunk in items.Select(i => i.Id).Distinct().Chunk(500))
            foreach (var e in await _db.Set<T>().IgnoreQueryFilters().Where(x => chunk.Contains(x.Id)).ToListAsync(ct))
                existing[e.Id] = e;
        foreach (var item in items)
        {
            if (!existing.TryGetValue(item.Id, out var current)) { _db.Set<T>().Add(item); _inserted++; continue; }
            if (!updateExisting) { if (_resetPasswords && current is Saleeb.Domain.User a1) ResetPassword(a1); continue; }
            var entry = _db.Entry(current);
            entry.CurrentValues.SetValues(item);
            // Never resurrect a row deleted in the app, and keep the app's own audit/credential state.
            var keep = new List<string> { nameof(BaseEntity.IsDeleted), nameof(BaseEntity.CreatedBy), nameof(BaseEntity.UpdatedAt), nameof(BaseEntity.UpdatedBy) };
            if (item is Saleeb.Domain.User seeded)
            {
                keep.AddRange(new[] { nameof(Saleeb.Domain.User.PasswordHash), nameof(Saleeb.Domain.User.MustChangePassword), nameof(Saleeb.Domain.User.CredentialVersion), nameof(Saleeb.Domain.User.FailedLogins), nameof(Saleeb.Domain.User.LockedUntil) });
                if (seeded.Phone == null) keep.Add(nameof(Saleeb.Domain.User.Phone));
            }
            foreach (var name in keep)
            {
                var prop = entry.Property(name);
                prop.CurrentValue = prop.OriginalValue;
                prop.IsModified = false;
            }
            // After the app's credential state was restored above, so a reset is not undone by it.
            if (_resetPasswords && current is Saleeb.Domain.User a2) ResetPassword(a2);
            if (entry.State == EntityState.Modified) _updated++;
        }
    }

    /// <summary>True when <paramref name="hash"/> is a valid hash of <paramref name="password"/>; a malformed hash counts as a mismatch.</summary>
    internal static bool Matches(IPasswordService pw, string hash, string password)
    {
        try { return pw.Verify(hash, password); }
        catch (FormatException) { return false; }
        catch (ArgumentException) { return false; }
    }

    /// <summary>Sets a demo account back to the configured password (admins: the admin password) when it differs; old tokens stop working.</summary>
    private void ResetPassword(Saleeb.Domain.User account)
    {
        var plain = account.Role == Roles.Admin ? _adminPassword : _demoPassword;
        if (Matches(_pw, account.PasswordHash, plain) && account.LockedUntil == null && !account.MustChangePassword) return;
        account.PasswordHash = account.Role == Roles.Admin ? _adminPasswordHash : _passwordHash;
        account.CredentialVersion++;
        account.FailedLogins = 0; account.LockedUntil = null; account.MustChangePassword = false;
        _passwordsReset++;
    }
    private string Summary() => string.Join(", ", _counts.OrderBy(c => c.Key).Select(c => $"{c.Key}={c.Value}"));
    private Guid? User(string? legacy) => legacy != null && _users.Contains(Id(legacy)) ? Id(legacy) : null;

    // ------------------------------------------------------------------ build
    private async Task BuildAsync(CancellationToken ct)
    {
        // Phones already used by accounts that are not this seed's own rows (the seed's own phones are re-applied on every run).
        var phoneOwners = (await _db.Users.Where(u => u.Phone != null).Select(u => new { u.Id, u.Phone }).ToListAsync(ct))
            .GroupBy(u => u.Phone!).ToDictionary(g => g.Key, g => g.Select(u => u.Id).ToHashSet());
        Organisation();
        Accounts(phoneOwners);
        Friendships();
        ProfileLayouts();
        Assignments();
        Permissions();
        Attendance();
        Shop();
        Events();
        Notifications();
        Community();
        Gamification();
        Chat();
        Wheels();
        DailyVerses();
        Tours();
        HotCampaigns();
        ShopSettings();
        HomeLayouts();
        Add(new AppSetting { Key = "onboarding.published", Json = Load("onboarding_config").GetRawText() });
        InteractionSettings();
    }

    private void Chat()
    {
        var msgs = Rows("chat_messages");
        foreach (var c in Rows("chat_conversations"))
        {
            var legacy = Str(c, "id")!; var cid = Id(legacy);
            var mine = msgs.Where(m => Str(m, "conversationId") == legacy).ToList();
            var members = Strs(c, "memberIds").Where(m => User(m) != null).ToList();
            var lastAt = mine.Count == 0 ? (DateTime?)null : mine.Max(m => _now.AddMinutes(-Int(m, "minutesAgo")));
            Add(new Conversation { Id = cid, Type = Str(c, "type") ?? "private", Title = Str(c, "title"), TitleEn = Str(c, "titleEn"), LastMessageAt = lastAt, CreatedBy = User(Str(c, "createdBy")) });
            foreach (var m in members)
            {
                var read = mine.Where(x => Strs(x, "readBy").Contains(m)).Select(x => _now.AddMinutes(-Int(x, "minutesAgo"))).DefaultIfEmpty(_now.AddYears(-1)).Max();
                Add(new ConversationMember { ConversationId = cid, UserId = User(m)!.Value, LastReadAt = read });
            }
            foreach (var m in mine)
            {
                if (User(Str(m, "senderId")) is not { } sender) continue;
                var mid = Id(Str(m, "id")!);
                Add(new ChatMessage { Id = mid, ConversationId = cid, SenderId = sender, Text = Str(m, "text") ?? "", TextEn = Str(m, "textEn"), MediaUrl = Str(m, "media"), CreatedAt = _now.AddMinutes(-Int(m, "minutesAgo")) });
                if (m.TryGetProperty("reactions", out var rs) && rs.ValueKind == JsonValueKind.Object)
                    foreach (var r in rs.EnumerateObject()) if (User(r.Name) is { } ru && r.Value.ValueKind == JsonValueKind.String) Add(new ChatReaction { MessageId = mid, UserId = ru, Emoji = r.Value.GetString()! });
            }
        }
    }

    private void Wheels()
    {
        var wheelIds = new HashSet<Guid>();
        foreach (var w in Rows("wheel_wheels"))
        {
            var id = Id(Str(w, "id")!); var fam = Id(Str(w, "familyId")!);
            var node = System.Text.Json.Nodes.JsonNode.Parse(w.GetRawText())!.AsObject();
            foreach (var k in new[] { "id", "familyId", "published", "archived" }) node.Remove(k);
            if (node["rules"] is System.Text.Json.Nodes.JsonObject rules)
                foreach (var k in new[] { "userIds", "gradeIds", "familyIds" })
                    if (rules[k] is System.Text.Json.Nodes.JsonArray arr) { var ids = arr.Select(x => (System.Text.Json.Nodes.JsonNode?)Id(x!.GetValue<string>()).ToString()).ToArray(); rules[k] = new System.Text.Json.Nodes.JsonArray(ids); }
            wheelIds.Add(id);
            Add(new LuckyWheelDoc { Id = id, FamilyId = fam, Json = node.ToJsonString(), Published = Bool(w, "published"), Archived = Bool(w, "archived") });
        }
        foreach (var c in Rows("wheel_family_wheel_configs"))
        {
            var node = System.Text.Json.Nodes.JsonNode.Parse(c.GetRawText())!.AsObject(); var fam = Id(Str(c, "familyId")!); node.Remove("familyId");
            Add(new FamilyWheelCfg { FamilyId = fam, Json = node.ToJsonString() });
        }
        var spinIds = new HashSet<string>();
        foreach (var sp in Rows("wheel_spins"))
        {
            var wid = Id(Str(sp, "wheelId")!);
            if (!wheelIds.Contains(wid) || User(Str(sp, "userId")) is not { } uid) continue;
            spinIds.Add(Str(sp, "id")!);
            Add(new WheelSpinRec { Id = Id(Str(sp, "id")!), WheelId = wid, UserId = uid, FamilyId = Id(Str(sp, "familyId") ?? "FAM-001"), GradeId = Str(sp, "gradeId") is { } g ? Id(g) : null, PrizeId = Str(sp, "prizeId")!, PrizeNameAr = Str(sp, "prizeNameAr") ?? "", PrizeNameEn = Str(sp, "prizeNameEn") ?? "", Category = Str(sp, "category") ?? "none", Value = Int(sp, "value"), At = Utc(Str(sp, "at")), Collected = Bool(sp, "collected"), SpinType = Str(sp, "spinType") ?? "free", CreatedAt = Utc(Str(sp, "at")) });
        }
        foreach (var r in Rows("wheel_wheel_redemptions"))
        {
            if (!spinIds.Contains(Str(r, "spinId")!) || User(Str(r, "userId")) is not { } uid) continue;
            Add(new PrizeRedemptionRec { Id = Id(Str(r, "id")!), SpinId = Id(Str(r, "spinId")!), UserId = uid, FamilyId = Id(Str(r, "familyId")!), WheelId = Id(Str(r, "wheelId")!), PrizeId = Str(r, "prizeId")!, PrizeNameAr = Str(r, "prizeNameAr") ?? "", PrizeNameEn = Str(r, "prizeNameEn") ?? "", Status = Str(r, "status") ?? "pending", Note = Str(r, "note") ?? "", CreatedAt = Utc(Str(r, "createdAt")) });
        }
    }

    /// <summary>Verses are seeded relative to today (Cairo day starts), so a fresh demo always has one live verse and the next days scheduled.</summary>
    private void DailyVerses()
    {
        var today = TodayCairoUtc();
        foreach (var e in Rows("content_daily_verses"))
        {
            var fam = Id(Str(e, "familyId")!);
            var node = System.Text.Json.Nodes.JsonNode.Parse(e.GetRawText())!.AsObject();
            var offset = Int(e, "startDayOffset");
            foreach (var k in new[] { "id", "familyId", "status", "createdBy", "startDayOffset", "startsAt", "endsAt", "step", "submittedBy", "notes", "updatedAt" }) node.Remove(k);
            Add(new ContentItem { Id = Id(Str(e, "id")!), Kind = "dailyVerse", FamilyId = fam, Json = node.ToJsonString(), Status = Str(e, "status") ?? "draft", StartsAt = today.AddDays(offset), CreatedBy = User(Str(e, "createdBy")) });
        }
    }

    private static DateTime TodayCairoUtc()
    {
        var tz = TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo");
        var d = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, tz).Date;
        return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(d, DateTimeKind.Unspecified), tz);
    }

    /// <summary>In-app tours: each seeded family gets its own configuration as the published config and as its "reset to default" template (families without their own seed get the shipped default).</summary>
    private void Tours()
    {
        var rows = Rows("content_tours"); var shipped = rows.First(r => Str(r, "familyId") == "*").GetProperty("config");
        foreach (var f in Rows("families"))
        {
            var legacy = Str(f, "id")!; var fam = Id(legacy);
            var own = rows.FirstOrDefault(r => Str(r, "familyId") == legacy);
            var json = (own.ValueKind == JsonValueKind.Undefined ? shipped : own.GetProperty("config")).GetRawText();
            Add(new ContentSetting { FamilyId = fam, Key = "tour.default", Json = json });
            Add(new ContentSetting { FamilyId = fam, Key = "tour.published", Json = json });
        }
    }

    /// <summary>Hot Campaigns, stored like other content: one item per campaign, the app's JSON without id/familyId. Legacy ids (family, grade, user, base wheel) become real ids.</summary>
    /// <summary>Per-family interaction switches, predefined comment categories/templates and the student publishing switches.</summary>
    private void InteractionSettings()
    {
        foreach (var r in Rows("interaction_settings"))
        {
            var node = System.Text.Json.Nodes.JsonNode.Parse(r.GetRawText())!.AsObject(); var fam = Id(Str(r, "familyId")!); node["familyId"] = fam.ToString();
            Add(new ContentSetting { FamilyId = fam, Key = "interaction.settings", Json = node.ToJsonString() });
        }
        var cats = new HashSet<Guid>();
        foreach (var r in Rows("comment_categories"))
        {
            var id = Id(Str(r, "id")!); cats.Add(id);
            Add(new CommentCategory { Id = id, FamilyId = Id(Str(r, "familyId")!), NameAr = Str(r, "nameAr") ?? "", NameEn = Str(r, "nameEn") ?? "", Emoji = Str(r, "emoji") ?? "", DisplayOrder = Int(r, "displayOrder"), IsActive = Bool(r, "isActive", true), Scope = Str(r, "availabilityScope") ?? "both" });
        }
        foreach (var r in Rows("comment_templates"))
        {
            var cat = Id(Str(r, "categoryId")!); if (!cats.Contains(cat)) continue;
            Add(new CommentTemplate { Id = Id(Str(r, "id")!), FamilyId = Id(Str(r, "familyId")!), CategoryId = cat, TextAr = Str(r, "textAr") ?? "", TextEn = Str(r, "textEn") ?? "", Emoji = Str(r, "emoji") ?? "", DisplayOrder = Int(r, "displayOrder"), IsActive = Bool(r, "isActive", true) });
        }
        foreach (var r in Rows("publish_grants"))
        {
            var fam = Id(Str(r, "familyId")!); var sid = Str(r, "studentId");
            if (sid == "*")
            {
                var d = new System.Text.Json.Nodes.JsonObject { ["community"] = Bool(r, "communityCanPublish"), ["reels"] = Bool(r, "reelsCanPublish"), ["profile"] = Bool(r, "profileContentCanUpload") };
                Add(new ContentSetting { FamilyId = fam, Key = "interaction.publishDefault", Json = d.ToJsonString() });
            }
            else if (User(sid) is { } uid)
            {
                var by = User(Str(r, "grantedBy")) ?? uid;
                Add(new StudentPublishGrant { FamilyId = fam, StudentId = uid, Kind = "community", Allowed = Bool(r, "communityCanPublish"), GrantedBy = by });
                Add(new StudentPublishGrant { FamilyId = fam, StudentId = uid, Kind = "reels", Allowed = Bool(r, "reelsCanPublish"), GrantedBy = by });
            }
        }
    }

    /// <summary>The shipped home layout of every family (own layout, else the global default): live now and kept as the "reset to default" source.</summary>
    private void HomeLayouts()
    {
        var rows = Rows("home_layouts").ToList();
        foreach (var f in Rows("families"))
        {
            var legacy = Str(f, "id")!; var fam = Id(legacy);
            var ownRows = rows.Where(r => Str(r, "familyId") == legacy).ToList();
            var globalRows = rows.Where(r => Str(r, "familyId") == "*").ToList();
            var pick = ownRows.Count > 0 ? ownRows : globalRows; if (pick.Count == 0) continue;
            var json = pick[0].GetProperty("sections").GetRawText();
            var at = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);
            Add(new HomeConfig { FamilyId = fam, Status = "published", SectionsJson = json, PublishedAt = at, PublishedBy = User("SRV-0005") });
            Add(new ContentSetting { FamilyId = fam, Key = "home.default", Json = json });
        }
    }

    /// <summary>Per-family shop settings (title, accent, currency) and the category banners.</summary>
    private void ShopSettings()
    {
        foreach (var r in Rows("shop_configs"))
        {
            var node = System.Text.Json.Nodes.JsonNode.Parse(r.GetRawText())!.AsObject(); var fam = Id(Str(r, "familyId")!);
            node["familyId"] = fam.ToString();
            Add(new ContentSetting { FamilyId = fam, Key = "shop.config", Json = node.ToJsonString() });
        }
        var cats = new HashSet<Guid>(Rows("shop_categories").Select(c => Id(Str(c, "id")!)));
        foreach (var r in Rows("shop_banners"))
        {
            var node = System.Text.Json.Nodes.JsonNode.Parse(r.GetRawText())!.AsObject();
            var cat = Id(Str(r, "categoryId")!); if (!cats.Contains(cat)) continue;
            var id = Id(Str(r, "id")!); var fam = Id(Str(r, "familyId")!); var status = Str(r, "status") ?? "draft";
            foreach (var k in new[] { "id", "familyId", "status", "start", "end" }) node.Remove(k);
            node["categoryId"] = cat.ToString();
            node["productIds"] = new System.Text.Json.Nodes.JsonArray(Strs(r, "productIds").Select(x => (System.Text.Json.Nodes.JsonNode?)Id(x).ToString()).ToArray());
            Add(new ContentItem { Id = id, Kind = "shopBanner", FamilyId = fam, Json = node.ToJsonString(), Status = status, Version = 1 });
        }
    }

    private void HotCampaigns()
    {
        foreach (var r in Rows("content_hot_campaigns"))
        {
            var node = System.Text.Json.Nodes.JsonNode.Parse(r.GetRawText())!.AsObject();
            var id = Id(Str(r, "id")!); var fam = Id(Str(r, "familyId")!);
            foreach (var k in new[] { "id", "familyId", "demo" }) node.Remove(k);
            if (node["audience"] is System.Text.Json.Nodes.JsonObject au)
            {
                foreach (var k in new[] { "gradeIds", "userIds", "excludeUserIds" })
                    if (au[k] is System.Text.Json.Nodes.JsonArray a) au[k] = new System.Text.Json.Nodes.JsonArray(a.Select(x => (System.Text.Json.Nodes.JsonNode?)Id(x!.GetValue<string>()).ToString()).ToArray());
                au["familyIds"] = new System.Text.Json.Nodes.JsonArray();
            }
            if (node["prizes"] is System.Text.Json.Nodes.JsonObject pr && pr["baseWheelId"] is { } bw) pr["baseWheelId"] = Id(bw.GetValue<string>()).ToString();
            Add(new ContentItem { Id = id, Kind = "hotCampaign", FamilyId = fam, Json = node.ToJsonString(), Status = "published", Version = 1 });
        }
    }

    /// <summary>Friend requests and friendships between demo accounts (pending / accepted / rejected / cancelled).</summary>
    private void Friendships()
    {
        foreach (var f in Rows("friendships"))
        {
            if (User(Str(f, "requesterId")) is not { } from || User(Str(f, "receiverId")) is not { } to) continue;
            Add(new Friendship { Id = Id(Str(f, "id")!), RequesterId = from, ReceiverId = to, Status = Str(f, "status") ?? "pending", CreatedAt = Utc(Str(f, "createdAt")), CreatedBy = from });
        }
    }

    /// <summary>The "My Account" layout of each family (which sections and fields students see and may edit): the published row and, where the seed has one, a pending draft.</summary>
    private void ProfileLayouts()
    {
        foreach (var l in Rows("profile_layouts"))
        {
            var fam = Id(Str(l, "familyId")!); if (!_families.Contains(fam)) continue;
            var status = Str(l, "status") == "draft" ? "draft" : "published";
            var node = JsonNode.Parse(l.GetRawText())!.AsObject();
            foreach (var k in new[] { "familyId", "status", "updatedBy", "publishedAt", "version" }) node.Remove(k);
            var published = status == "published";
            Add(new ProfileLayoutRecord { FamilyId = fam, Status = status, Json = node.ToJsonString(), PublishedAt = published ? Utc(Str(l, "publishedAt")) : null, PublishedBy = published ? User(Str(l, "updatedBy")) : null, UpdatedBy = published ? null : User(Str(l, "updatedBy")) });
        }
    }

    private void Organisation()
    {
        foreach (var c in Rows("churches")) Add(new Church { Id = Id(Str(c, "id")!), Name = Str(c, "name")!, NameEn = Str(c, "nameEn"), Code = Str(c, "id") });
        foreach (var f in Rows("families"))
        {
            var id = Id(Str(f, "id")!); _families.Add(id);
            Add(new Family { Id = id, ChurchId = Id(Str(f, "churchId")!), Name = Str(f, "name")!, NameEn = Str(f, "nameEn"), Tagline = Str(f, "tagline"), TaglineEn = Str(f, "taglineEn"), Description = Str(f, "description"), DescriptionEn = Str(f, "descriptionEn"), Enabled = Bool(f, "enabled", true) });
        }
        foreach (var s in Rows("stages")) { var id = Id(Str(s, "id")!); _stages.Add(id); Add(new Stage { Id = id, FamilyId = Id(Str(s, "familyId")!), Name = Str(s, "name")!, NameEn = Str(s, "nameEn"), Order = Int(s, "order") }); }
        foreach (var g in Rows("groups"))
        {
            var id = Id(Str(g, "id")!); var fam = Id(Str(g, "familyId")!);
            Add(new Group { Id = id, FamilyId = fam, StageId = Id(Str(g, "stageId")!), Name = Str(g, "name")!, NameEn = Str(g, "nameEn"), Order = Int(g, "order") });
            _groups.Add(id); _groupFamily[id] = fam;
        }
    }

    private void Accounts(Dictionary<string, HashSet<Guid>> phoneOwners)
    {
        var usedBySeed = new HashSet<string>();
        var people = new Dictionary<string, JsonElement>();
        foreach (var p in Rows("servants")) people[Str(p, "id")!] = p;
        foreach (var p in Rows("students")) people[Str(p, "id")!] = p;
        var profiles = Rows("profiles").ToDictionary(p => Str(p, "userId")!);
        static string? Clean(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();
        foreach (var u in Rows("users"))
        {
            var legacy = Str(u, "id")!; var role = Str(u, "role")!;
            if (!people.TryGetValue(legacy, out var p)) continue;
            var phone = Str(p, "phone");
            if (string.IsNullOrWhiteSpace(phone) || !usedBySeed.Add(phone) || (phoneOwners.TryGetValue(phone, out var owners) && owners.Any(o => o != Id(legacy)))) phone = null;
            profiles.TryGetValue(legacy, out var pr);
            var hasProfile = pr.ValueKind == JsonValueKind.Object;
            string? FromProfile(string k) => hasProfile ? Str(pr, k) : null;
            DateTime? birth = FromProfile("birthDate") is { } b ? Utc(b) : Str(p, "birthDate") is { } b2 ? Utc(b2) : null;
            var id = Id(legacy); var fam = Id(Str(p, "familyId")!);
            var isStudent = role == Roles.Student;
            var guardian = isStudent && p.TryGetProperty("guardian", out var g) && g.ValueKind == JsonValueKind.Object ? g : default;
            Add(new User
            {
                Id = id, Role = role, FullName = Str(p, "fullName")!, DisplayName = Str(p, "displayName"), Phone = phone, NationalId = Str(u, "nationalId"), LegacyCode = Str(u, "accountId"),
                PasswordHash = role == Roles.Admin ? _adminPasswordHash : _passwordHash, MustChangePassword = false, Status = Bool(u, "disabled") ? "inactive" : "active",
                Avatar = Str(p, "avatar"), BirthDate = birth, JoinedAt = Utc(Str(p, "joinedAt")),
                ConfessionFather = Clean(FromProfile("confessionFather") ?? Str(p, "confessionFather")),
                ConfessionFatherEn = Clean(FromProfile("confessionFatherEn")),
                ConfessionChurch = Clean(FromProfile("confessionChurch")),
                ConfessionChurchEn = Clean(FromProfile("confessionChurchEn")),
                IsDeacon = hasProfile && pr.TryGetProperty("isDeacon", out var d) && d.ValueKind is JsonValueKind.True or JsonValueKind.False && d.GetBoolean(),
                Bio = Clean(FromProfile("bio")),
                BioEn = Clean(FromProfile("bioEn")),
                FatherPhone = isStudent ? Clean(FromProfile("fatherPhone")) : null,
                MotherPhone = isStudent ? Clean(FromProfile("motherPhone")) : null,
                GuardianName = isStudent && guardian.ValueKind == JsonValueKind.Object ? Clean(Str(guardian, "name")) : null,
                GuardianPhone = isStudent && guardian.ValueKind == JsonValueKind.Object ? Clean(Str(guardian, "phone")) : null,
            });
            Add(new FamilyMember { FamilyId = fam, UserId = id, RoleInFamily = role });
            _users.Add(id); _userFamily[id] = fam; _userRole[id] = role;
        }
    }

    /// <summary>
    /// Server-side permission workspace and custom roles (new RBAC APIs): the document shapes match the Flutter
    /// <c>PermissionGrants</c>/<c>Rbac</c> JSON. No role grants are seeded (shipped defaults stay untouched), only the
    /// family policies, two demo custom roles/assignments and their audit trail; default templates are seeded lazily on GET.
    /// </summary>
    private void Permissions()
    {
        var opts = PermissionWorkspaceStore.CreateJsonOptions();
        var custom = new CustomRoleSet
        {
            Roles = PermissionWorkspaceStore.SampleCustomRoles.Select(r => new CustomRoleDto
            {
                Id = r.Id, NameAr = r.NameAr, NameEn = r.NameEn, BaseRole = r.BaseRole,
                Scopes = new Dictionary<string, string>(r.Scopes),
            }).ToList(),
            Assignments = new Dictionary<string, string>(),
        };
        var leader = User("SRV-0011"); var editor = User("SRV-0012");
        if (leader.HasValue) custom.Assignments[leader.Value.ToString()] = "role-group-leader";
        if (editor.HasValue) custom.Assignments[editor.Value.ToString()] = "role-content-editor";
        PermissionWorkspaceStore.NormalizeCustomRoles(custom);
        Add(new AppSetting { Key = PermissionWorkspaceStore.CustomRolesKey, Json = JsonSerializer.Serialize(custom, opts) });

        var fam1 = Id("FAM-001"); var fam2 = Id("FAM-002");
        var ws = new WorkspaceGrants
        {
            Policies = new Dictionary<string, WorkspacePolicy>
            {
                [fam1.ToString()] = new() { FamilyId = fam1.ToString(), StudentPermissionsEnabled = true },
                [fam2.ToString()] = new() { FamilyId = fam2.ToString(), StudentPermissionsEnabled = true },
            },
            Audit = new List<WorkspaceAuditEntry>(),
        };
        // The bootstrap administrator (not a seeded account), so the audit actor is the same on every run.
        var admin = _db.Users.AsNoTracking().Where(u => u.Role == Roles.Admin && u.LegacyCode == null).OrderBy(u => u.CreatedAt).Select(u => (Guid?)u.Id).FirstOrDefault() ?? User("SRV-0005");
        if (admin.HasValue)
        {
            var actor = admin.Value.ToString();
            if (leader.HasValue)
                ws.Audit.Add(new WorkspaceAuditEntry { At = _now.AddMinutes(-45), ActorId = actor, Target = "user:" + leader.Value, Module = "permissions", Summary = "assign custom role role-group-leader", Action = "grant", Key = "customRole", Next = "role-group-leader" });
            if (editor.HasValue)
                ws.Audit.Add(new WorkspaceAuditEntry { At = _now.AddMinutes(-40), ActorId = actor, Target = "user:" + editor.Value, Module = "permissions", Summary = "assign custom role role-content-editor", Action = "grant", Key = "customRole", Next = "role-content-editor" });
        }
        PermissionWorkspaceStore.NormalizeWorkspace(ws);
        Add(new AppSetting { Key = PermissionWorkspaceStore.WorkspaceKey, Json = JsonSerializer.Serialize(ws, opts) });
    }

    private void Assignments()
    {
        void Link(string file, string role)
        {
            foreach (var r in Rows(file))
            {
                if (Str(r, "status") is { } st && st != "active") continue;
                var g = Id(Str(r, "groupId")!); var u = Id(Str(r, role == "student" ? "studentId" : "userId")!);
                if (!_groups.Contains(g) || !_users.Contains(u)) continue;
                Add(new GroupAssignment { GroupId = g, UserId = u, AssignmentRole = role, From = Utc(Str(r, "assignedAt")) });
            }
        }
        // isPrimary describes a student's placement, never a class leadership role.
        Link("group_servants", "servant"); Link("group_assistants", "assistant_secretary"); Link("student_assignments", "student");
    }

    private void Attendance()
    {
        var p = Load("attendance_policies");
        foreach (var fam in _groupFamily.Values.Distinct())
            Add(new AttendancePolicy { FamilyId = fam, LateAfterMinutes = Int(p, "lateAfterMinutes", 15), PointsForPresent = Int(p, "pointsForPresent", 10), PointsForLate = Int(p, "pointsForLate", 5), QrValiditySeconds = Int(p, "qrValiditySeconds", 60), AllowOtherClassStudents = Bool(p, "allowOtherClassStudents") });
        var sessions = new HashSet<Guid>();
        foreach (var s in Rows("attendance_sessions"))
        {
            var g = Id(Str(s, "classId")!); if (!_groups.Contains(g)) continue;
            var id = Id(Str(s, "id")!); sessions.Add(id);
            Add(new AttendanceSession { Id = id, FamilyId = _groupFamily[g], GroupId = g, Title = Str(s, "title")!, TitleEn = Str(s, "titleEn"), ScheduledAt = Utc(Str(s, "scheduledAt")), Status = Str(s, "status") == "closed" ? "closed" : "open" });
        }
        foreach (var r in Rows("attendance_records"))
        {
            var sid = Id(Str(r, "sessionId")!); var stu = User(Str(r, "studentId")); if (!sessions.Contains(sid) || stu == null) continue;
            Add(new AttendanceRecord { SessionId = sid, StudentId = stu.Value, Status = Str(r, "status") ?? "present", Method = Str(r, "method") ?? "manual", RecordedBy = User(Str(r, "recordedBy")), RecordedAt = Utc(Str(r, "recordedAt")) });
        }
    }

    private void Shop()
    {
        var cats = new HashSet<Guid>();
        foreach (var c in Rows("shop_categories")) { var id = Id(Str(c, "id")!); cats.Add(id); Add(new ShopCategory { Id = id, FamilyId = Id(Str(c, "familyId")!), NameAr = Str(c, "nameAr")!, NameEn = Str(c, "nameEn") ?? "", Order = Int(c, "order") }); }
        foreach (var p in Rows("shop_products"))
        {
            var id = Id(Str(p, "id")!); _products.Add(id);
            var image = Strs(p, "images").FirstOrDefault(); var cat = Str(p, "categoryId") is { } c2 && cats.Contains(Id(c2)) ? Id(c2) : (Guid?)null;
            Add(new ShopProduct { Id = id, FamilyId = Id(Str(p, "familyId")!), CategoryId = cat, NameAr = Str(p, "nameAr")!, NameEn = Str(p, "nameEn") ?? "", Description = Str(p, "descAr"), DescriptionEn = Str(p, "descEn"), Image = image, Price = Int(p, "price"), Stock = Int(p, "quantity"), Status = Str(p, "status") ?? "active", CreatedAt = _now.AddMinutes(-Int(p, "createdMinutesAgo")) });
        }
        var prices = Rows("shop_products").ToDictionary(p => Str(p, "id")!, p => Int(p, "price"));
        foreach (var o in Rows("shop_offers"))
        {
            if (Str(o, "target") != "product" || Str(o, "targetId") is not { } t || !_products.Contains(Id(t))) continue;   // the API models product offers only
            var pct = Int(o, "discountPercent");
            if (pct == 0 && Int(o, "discountedPrice") is > 0 and var dp && prices.GetValueOrDefault(t) is > 0 and var full) pct = (int)Math.Round(100.0 * (full - dp) / full);   // offers priced by amount -> percentage
            if (pct is < 1 or > 100) continue;
            Add(new ShopOffer { Id = Id(Str(o, "id")!), FamilyId = Id(Str(o, "familyId")!), ProductId = Id(t), DiscountPercent = pct, StartsAt = _now.AddMinutes(Int(o, "startsInMinutes")), EndsAt = _now.AddMinutes(Int(o, "endsInMinutes")), Published = Str(o, "status") == "active", Stored = Str(o, "status") == "active" ? "active" : "draft", TitleAr = Str(o, "titleAr") ?? "", TitleEn = Str(o, "titleEn") ?? "", DescAr = Str(o, "descAr"), DescEn = Str(o, "descEn") });
        }
        var orders = new HashSet<Guid>();
        foreach (var o in Rows("shop_orders"))
        {
            var stu = User(Str(o, "studentId")); var prod = Id(Str(o, "productId")!); if (stu == null || !_products.Contains(prod)) continue;
            var id = Id(Str(o, "id")!); orders.Add(id);
            var status = Str(o, "status") switch { "approved" => "completed", "completed" => "completed", "refunded" => "refunded", "cancelled" => "cancelled", _ => "pending" };
            Add(new ShopOrder { Id = id, FamilyId = Id(Str(o, "familyId")!), StudentId = stu.Value, ProductId = prod, Qty = Int(o, "qty", 1), UnitPrice = Int(o, "unitPrice"), Total = Int(o, "total"), Status = status, IdempotencyKey = "seed-" + Str(o, "id"), Note = Str(o, "note"), NoteEn = Str(o, "noteEn"), CreatedAt = _now.AddMinutes(-Int(o, "createdMinutesAgo")) });
        }
        // The mock ledger starts from a non-zero opening balance (previousBalance of each student's oldest line); the API
        // ledger is the only source of truth for a balance, so that opening amount becomes an explicit first line.
        var ledger = Rows("shop_ledger");
        foreach (var grp in ledger.GroupBy(x => Str(x, "studentId")))
        {
            var first = grp.OrderByDescending(x => Int(x, "createdMinutesAgo")).First();
            var opening = first.TryGetProperty("previousBalance", out var pb) && pb.ValueKind == JsonValueKind.Number ? pb.GetInt32() : 0;
            if (opening <= 0 || User(grp.Key) is not { } sid) continue;
            Add(new CurrencyTransaction { Id = Id("opening:" + grp.Key), FamilyId = Id(Str(first, "familyId")!), StudentId = sid, Amount = opening, Type = "distribution", Note = "رصيد افتتاحي", NoteEn = "Opening balance", CreatedAt = _now.AddMinutes(-Int(first, "createdMinutesAgo") - 1) });
        }
        foreach (var l in ledger)
        {
            var stu = User(Str(l, "studentId")); if (stu == null) continue;
            var type = Str(l, "type") ?? "distribution";
            Add(new CurrencyTransaction { Id = Id(Str(l, "id")!), FamilyId = Id(Str(l, "familyId")!), StudentId = stu.Value, Amount = Int(l, "amount"), Type = type, RefId = Str(l, "refId") is { } r && orders.Contains(Id(r)) ? Id(r) : null, IssuerId = User(Str(l, "issuerId")), Note = Str(l, "reason"), NoteEn = Str(l, "reasonEn"), CreatedAt = _now.AddMinutes(-Int(l, "createdMinutesAgo")) });
        }
    }

    private void Events()
    {
        var fam = Id("FAM-001");
        foreach (var e in Rows("events"))
        {
            var id = Id(Str(e, "id")!);
            Add(new FamilyEvent { Id = id, FamilyId = fam, Title = Str(e, "title")!, TitleEn = Str(e, "titleEn"), Description = Str(e, "description"), DescriptionEn = Str(e, "descriptionEn"), Location = Str(e, "location"), LocationEn = Str(e, "locationEn"), StartsAt = _now.Date.AddDays(Int(e, "startsInDays")).AddHours(18), Capacity = Int(e, "capacity") is > 0 and var c ? c : null, Published = true });
            foreach (var a in Strs(e, "attendeeIds")) if (User(a) is { } u) Add(new EventRegistration { EventId = id, UserId = u });
        }
    }

    private void Notifications()
    {
        foreach (var n in Rows("notifications"))
        {
            var audience = Str(n, "audience") ?? "";
            IEnumerable<Guid> targets = audience switch
            {
                "role:student" => _userRole.Where(r => r.Value == Roles.Student).Select(r => r.Key),
                "role:servant" => _userRole.Where(r => Roles.IsStaff(r.Value)).Select(r => r.Key),
                _ => User(audience) is { } one ? new[] { one } : Array.Empty<Guid>()
            };
            var when = _now.AddMinutes(-Int(n, "minutesAgo"));
            foreach (var u in targets)
                Add(new Notification { UserId = u, Title = Str(n, "title")!, TitleEn = Str(n, "titleEn"), Body = Str(n, "body") ?? "", BodyEn = Str(n, "bodyEn"), Type = Str(n, "category") ?? "general", Link = Str(n, "link"), ReadAt = Bool(n, "defaultRead") ? when : null, CreatedAt = when });
        }
    }

    private void Community()
    {
        foreach (var p in Rows("posts"))
        {
            var author = User(Str(p, "authorId")); if (author == null) continue;
            var id = Id(Str(p, "id")!); _posts.Add(id);
            var media = Strs(p, "media").FirstOrDefault();
            var kind = Str(p, "kind");
            if (kind is not ("text" or "photo" or "video")) kind = media == null ? "text" : "photo";
            var duration = p.TryGetProperty("durationSeconds", out var ds) && ds.ValueKind == JsonValueKind.Number ? ds.GetInt32() : (int?)null;
            var thumb = Str(p, "thumbnailUrl");
            Add(new Post { Id = id, FamilyId = _userFamily[author.Value], AuthorId = author.Value, Kind = kind, Text = Str(p, "text"), TextEn = Str(p, "textEn"), MediaUrl = media, DurationSeconds = duration, ThumbnailUrl = string.IsNullOrWhiteSpace(thumb) ? null : thumb, Pinned = Bool(p, "pinned"), CreatedAt = _now.AddMinutes(-Int(p, "minutesAgo")) });
        }
        var comments = new HashSet<Guid>();
        foreach (var c in Rows("comments"))
        {
            var post = Id(Str(c, "targetId")!); var author = User(Str(c, "authorId"));
            if (Str(c, "targetType") != "post" || !_posts.Contains(post) || author == null) continue;
            var id = Id(Str(c, "id")!);
            Add(new PostComment { Id = id, PostId = post, AuthorId = author.Value, ParentId = Str(c, "parentId") is { } pid && comments.Contains(Id(pid)) ? Id(pid) : null, Text = Str(c, "text")!, TextAr = Str(c, "textAr") ?? Str(c, "text"), TextEn = Str(c, "textEn"), CreatedAt = _now.AddMinutes(-Int(c, "minutesAgo")) });
            comments.Add(id);
        }
    }

    private void Gamification()
    {
        foreach (var cfg in Rows("gami_configs"))
        {
            var famLegacy = Str(cfg, "familyId")!;
            var fam = Id(famLegacy);
            var config = new JsonObject
            {
                ["enabled"] = Bool(cfg, "enabled", true),
                ["weekStartDay"] = Int(cfg, "weekStartDay", 6),
                ["allowResubmit"] = Bool(cfg, "allowResubmit"),
                ["servantMaxPoints"] = Int(cfg, "servantMaxPoints", 300),
                ["shopMapping"] = Bool(cfg, "shopMapping"),
                ["shopRatio"] = Int(cfg, "shopRatio", 1),
                ["reminderHours"] = Int(cfg, "reminderHours", 24),
            };
            Add(new ContentSetting { FamilyId = fam, Key = "gami.config", Json = config.ToJsonString() });
            if (!cfg.TryGetProperty("categories", out var cats)) continue;
            foreach (var c in cats.EnumerateArray())
            {
                var id = Id($"{famLegacy}:{Str(c, "id")}"); _categories.Add(id);
                Add(new GamiCategory { Id = id, FamilyId = fam, NameAr = Str(c, "nameAr")!, NameEn = Str(c, "nameEn") ?? "", Icon = Str(c, "icon") });
            }
        }
        var achievements = new HashSet<Guid>();
        foreach (var a in Rows("gami_achievements"))
        {
            var id = Id(Str(a, "id")!); achievements.Add(id);
            Add(new Achievement { Id = id, FamilyId = Id(Str(a, "familyId")!), TitleAr = Str(a, "nameAr")!, TitleEn = Str(a, "nameEn") ?? "", Icon = Str(a, "icon"), PointsThreshold = 0 });   // 0 = granted by challenges, never auto-awarded by points
        }
        foreach (var c in Rows("gami_competitions"))
        {
            var id = Id(Str(c, "id")!); _competitions.Add(id);
            var fam = Id(Str(c, "familyId")!);
            var groups = Strs(c, "groupIds").Select(Id).Where(_groups.Contains).Distinct().ToList();
            var familyIds = Strs(c, "familyIds").Select(Id).Where(_families.Contains).Distinct().ToList();
            var cross = familyIds.Count > 1;
            var seedScope = Str(c, "scope") ?? "family";
            var storedScope = cross ? "family" : seedScope is "group" or "groups" && groups.Count > 0 ? "group" : "family";
            var groupId = !cross && storedScope == "group" && seedScope == "group" ? groups[0] : (Guid?)null;
            var status = Str(c, "status") switch { "completed" => "ended", "draft" => "draft", "cancelled" => "cancelled", _ => "active" };   // "scheduled" = active with a future start (derived by ScheduleRules)
            var prizes = c.TryGetProperty("prizePoints", out var pp) && pp.ValueKind == JsonValueKind.Array
                ? pp.EnumerateArray().Where(x => x.ValueKind == JsonValueKind.Number).Select(x => x.GetInt32()).ToList()
                : new List<int>();
            var milestones = c.TryGetProperty("milestones", out var ms) && ms.ValueKind == JsonValueKind.Array
                ? ms.EnumerateArray().Where(x => x.ValueKind == JsonValueKind.Number).Select(x => x.GetInt32()).ToList()
                : new List<int> { 50, 100, 200, 300 };
            DateTime? resultsPublishedAt = c.TryGetProperty("resultsPublishedAtMinutesAgo", out var rp) && rp.ValueKind == JsonValueKind.Number ? _now.AddMinutes(-rp.GetInt32()) : null;
            Add(new Competition { Id = id, FamilyId = fam, GroupId = groupId, Scope = storedScope, Title = Str(c, "titleAr")!, Description = Str(c, "descAr"), StartsAt = _now.AddMinutes(Int(c, "startInMinutes")), EndsAt = _now.AddMinutes(Int(c, "endInMinutes")), Status = status, WinnerPoints = prizes.FirstOrDefault(), ResultsPublishedAt = resultsPublishedAt, CreatedBy = User(Str(c, "createdBy")) });
            var achievementId = Str(c, "achievementId") is { Length: > 0 } achLegacy ? Id(achLegacy) : (Guid?)null;
            if (achievementId is { } achId && !achievements.Contains(achId)) achievementId = null;
            var extra = new JsonObject
            {
                ["titleEn"] = Str(c, "titleEn") ?? "",
                ["descEn"] = Str(c, "descEn") ?? "",
                ["cover"] = Str(c, "cover"),
                ["scoring"] = Str(c, "scoring") ?? "linked",
                ["autoEnroll"] = Bool(c, "autoEnroll", true),
                ["showLeaderboard"] = Bool(c, "showLeaderboard", true),
                ["prizePoints"] = Nums(prizes),
                ["achievementId"] = achievementId?.ToString(),
                ["milestones"] = Nums(milestones),
                ["managerIds"] = Texts(Strs(c, "managerIds").Select(User).Where(u => u.HasValue).Select(u => u!.Value.ToString())),
                ["stageIds"] = Texts(Strs(c, "stageIds").Select(Id).Where(_stages.Contains).Select(g => g.ToString())),
            };
            if (cross) extra["familyIds"] = Texts(familyIds.Select(f => f.ToString()));
            Add(new GamiExtra { Kind = "competition", TargetId = id, FamilyId = fam, Json = extra.ToJsonString() });
            if (!cross && seedScope == "groups")
                foreach (var g in groups) Add(new GamiTarget { Kind = "competition", TargetId = id, GroupId = g });
        }
        foreach (var c in Rows("gami_challenges"))
        {
            var id = Id(Str(c, "id")!); _challenges.Add(id);
            var famLegacy = Str(c, "familyId")!;
            var fam = Id(famLegacy);
            var groups = Strs(c, "groupIds").Select(Id).Where(_groups.Contains).Distinct().ToList();
            var cat = Id($"{famLegacy}:{Str(c, "categoryId")}"); var comp = Str(c, "competitionId") is { Length: > 0 } cid ? Id(cid) : (Guid?)null;
            var status = Str(c, "status") switch { "completed" or "ended" => "ended", "cancelled" => "cancelled", "draft" => "draft", _ => "active" };
            var achievementId = Str(c, "achievementId") is { Length: > 0 } achLegacy ? Id(achLegacy) : (Guid?)null;
            if (achievementId is { } achId && !achievements.Contains(achId)) achievementId = null;
            Add(new Challenge { Id = id, FamilyId = fam, GroupId = groups.Count > 0 ? groups[0] : null, CategoryId = _categories.Contains(cat) ? cat : null, CompetitionId = comp is { } cc && _competitions.Contains(cc) ? cc : null, Title = Str(c, "titleAr")!, Description = Str(c, "descAr"), Points = Int(c, "points"), StartsAt = _now.AddMinutes(Int(c, "startInMinutes")), EndsAt = _now.AddMinutes(Int(c, "endInMinutes")), RequiresReview = Bool(c, "approvalRequired", true), Status = status, CreatedBy = User(Str(c, "createdBy")) });
            var extra = new JsonObject
            {
                ["titleEn"] = Str(c, "titleEn") ?? "",
                ["descEn"] = Str(c, "descEn") ?? "",
                ["cover"] = Str(c, "cover"),
                ["requirementsAr"] = Str(c, "requirementsAr") ?? "",
                ["requirementsEn"] = Str(c, "requirementsEn") ?? "",
                ["evidence"] = Str(c, "evidence") ?? "text",
                ["shopPoints"] = Int(c, "shopPoints"),
                ["achievementId"] = achievementId?.ToString(),
                ["maxParticipants"] = Int(c, "maxParticipants"),
                ["allowResubmit"] = Bool(c, "allowResubmit", true),
            };
            Add(new GamiExtra { Kind = "challenge", TargetId = id, FamilyId = fam, Json = extra.ToJsonString() });
            foreach (var g in groups) Add(new GamiTarget { Kind = "challenge", TargetId = id, GroupId = g });
        }
        // Legacy engagement demo: STU-0001 has already joined CH-F1-01 (can still complete it through api/v1/engagement).
        var legacyStu = User("STU-0001"); var legacyChallenge = Id("CH-F1-01");
        if (legacyStu.HasValue && _challenges.Contains(legacyChallenge))
            Add(new LegacyChallengeProgress { FamilyId = Id("FAM-001"), ChallengeId = legacyChallenge, StudentId = legacyStu.Value, JoinedAt = _now.AddMinutes(-60), CreatedBy = legacyStu.Value });
        // Challenge participations that are joined but not submitted yet (submitted ones are the submissions below).
        foreach (var p in Rows("gami_participations"))
        {
            if (Str(p, "status") != "joined") continue;
            var ch = Id(Str(p, "challengeId")!); var stu = User(Str(p, "studentId")); if (!_challenges.Contains(ch) || stu == null) continue;
            Add(new LegacyChallengeProgress { FamilyId = Id(Str(p, "familyId")!), ChallengeId = ch, StudentId = stu.Value, JoinedAt = _now.AddMinutes(-Int(p, "joinedAtMinutesAgo")), CreatedBy = stu.Value });
        }
        foreach (var s in Rows("gami_submissions"))
        {
            var ch = Id(Str(s, "challengeId")!); var stu = User(Str(s, "studentId")); if (!_challenges.Contains(ch) || stu == null) continue;
            var status = Str(s, "status") switch { "approved" => "approved", "rejected" => "rejected", "cancelled" => "cancelled", _ => "pending" };
            var reviewed = status is "approved" or "rejected";
            Add(new ChallengeSubmission { Id = Id(Str(s, "id")!), ChallengeId = ch, FamilyId = Id(Str(s, "familyId")!), StudentId = stu.Value, Text = Str(s, "note"), TextEn = Str(s, "noteEn"), MediaUrl = Strs(s, "evidence").FirstOrDefault(), Status = status, ReviewedBy = reviewed ? User(Str(s, "assignedReviewerId")) : null, ReviewedAt = reviewed ? _now : null, CreatedAt = _now.AddMinutes(-Int(s, "submittedAtMinutesAgo")) });
        }
        foreach (var p in Rows("gami_points"))
        {
            var stu = User(Str(p, "studentId")); if (stu == null) continue;
            var ch = Str(p, "challengeId") is { Length: > 0 } c1 ? Id(c1) : (Guid?)null; var co = Str(p, "competitionId") is { Length: > 0 } c2 ? Id(c2) : (Guid?)null;
            var source = ch is { } x && _challenges.Contains(x) ? ("challenge", x) : co is { } y && _competitions.Contains(y) ? ("competition", y) : ("manual", (Guid?)null);
            Add(new PointsTransaction { Id = Id(Str(p, "id")!), FamilyId = Id(Str(p, "familyId")!), StudentId = stu.Value, Amount = Int(p, "amount"), Reason = Str(p, "reason") ?? "", ReasonEn = Str(p, "reasonEn"), SourceType = source.Item1, SourceId = source.Item2, IssuerId = User(Str(p, "issuerId")), CreatedAt = _now.AddMinutes(-Int(p, "atMinutesAgo")) });
        }
        foreach (var a in Rows("gami_student_achievements"))
        {
            var stu = User(Str(a, "studentId")); var ach = Id(Str(a, "achievementId")!); if (stu == null || !achievements.Contains(ach)) continue;
            Add(new StudentAchievement { Id = Id(Str(a, "id")!), FamilyId = Id(Str(a, "familyId")!), StudentId = stu.Value, AchievementId = ach, EarnedAt = _now.AddMinutes(-Int(a, "atMinutesAgo")) });
        }
    }

    private static JsonArray Nums(IEnumerable<int> values) => new(values.Select(v => (JsonNode?)JsonValue.Create(v)).ToArray());
    private static JsonArray Texts(IEnumerable<string> values) => new(values.Select(v => (JsonNode?)JsonValue.Create(v)).ToArray());
}
