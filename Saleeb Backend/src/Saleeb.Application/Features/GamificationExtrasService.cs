using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Saleeb.Application.Features;

/// <summary>Audience (groups/students) and rich JSON fields that sit next to a competition or challenge row.</summary>
public static class GamiMeta
{
    public static async Task<(Dictionary<Guid, List<Guid>> Groups, Dictionary<Guid, List<Guid>> Students, Dictionary<Guid, JsonElement> Extra)> LoadAsync(IAppDbContext db, IEnumerable<Guid> ids, CancellationToken ct)
    {
        var l = ids.Distinct().ToList();
        var t = await db.GamiTargets.Where(x => l.Contains(x.TargetId)).Select(x => new { x.TargetId, x.GroupId, x.StudentId }).ToListAsync(ct);
        var e = await db.GamiExtras.Where(x => l.Contains(x.TargetId)).Select(x => new { x.TargetId, x.Json }).ToListAsync(ct);
        return (t.Where(x => x.GroupId.HasValue).GroupBy(x => x.TargetId).ToDictionary(g => g.Key, g => g.Select(x => x.GroupId!.Value).ToList()),
                t.Where(x => x.StudentId.HasValue).GroupBy(x => x.TargetId).ToDictionary(g => g.Key, g => g.Select(x => x.StudentId!.Value).ToList()),
                e.ToDictionary(x => x.TargetId, x => GamiCross.Parse(x.Json)));
    }

    public static async Task SaveAsync(IAppDbContext db, string kind, Guid familyId, Guid id, List<Guid>? groups, List<Guid>? students, JsonElement? extra, CancellationToken ct)
    {
        foreach (var o in await db.GamiTargets.Where(x => x.TargetId == id).ToListAsync(ct)) o.IsDeleted = true;
        foreach (var g in (groups ?? new()).Distinct()) db.GamiTargets.Add(new GamiTarget { Kind = kind, TargetId = id, GroupId = g });
        foreach (var s in (students ?? new()).Distinct()) db.GamiTargets.Add(new GamiTarget { Kind = kind, TargetId = id, StudentId = s });
        var ex = await db.GamiExtras.FirstOrDefaultAsync(x => x.TargetId == id, ct);
        if (extra.HasValue && extra.Value.ValueKind == JsonValueKind.Object)
        {
            if (ex == null) db.GamiExtras.Add(new GamiExtra { Kind = kind, TargetId = id, FamilyId = familyId, Json = extra.Value.GetRawText() });
            else ex.Json = extra.Value.GetRawText();
        }
        else if (ex != null) ex.IsDeleted = true;
    }
}

/// <summary>Cross-family competition metadata kept next to the single-family row in <see cref="GamiExtra"/>.</summary>
public static class GamiCross
{
    public static JsonElement Parse(string json)
    {
        try { using var d = JsonDocument.Parse(string.IsNullOrWhiteSpace(json) ? "{}" : json); return d.RootElement.Clone(); }
        catch (JsonException) { return default; }
    }

    public static bool IsCross(JsonElement? extra) =>
        extra is { ValueKind: JsonValueKind.Object } e && e.TryGetProperty("familyIds", out var f) && f.ValueKind == JsonValueKind.Array && f.GetArrayLength() > 0;

    public static List<Guid> FamilyIds(JsonElement? extra)
    {
        var list = new List<Guid>();
        if (extra is not { ValueKind: JsonValueKind.Object } e || !e.TryGetProperty("familyIds", out var f) || f.ValueKind != JsonValueKind.Array) return list;
        foreach (var x in f.EnumerateArray())
            if (x.ValueKind == JsonValueKind.String && Guid.TryParse(x.GetString(), out var g) && !list.Contains(g)) list.Add(g);
        return list;
    }

    public static bool Participates(JsonElement? extra, Guid familyId) => IsCross(extra) && FamilyIds(extra).Contains(familyId);

    /// <summary>Trimmed string value of a property in a GamiExtra JSON object, or null when absent/blank.</summary>
    public static string? Str(JsonElement? extra, string prop) =>
        extra is { ValueKind: JsonValueKind.Object } e && e.TryGetProperty(prop, out var v) && v.ValueKind == JsonValueKind.String && !string.IsNullOrWhiteSpace(v.GetString()) ? v.GetString()!.Trim() : null;

    public static HashSet<Guid> ManagerIds(JsonElement? extra)
    {
        var set = new HashSet<Guid>();
        if (extra is not { ValueKind: JsonValueKind.Object } e || !e.TryGetProperty("managerIds", out var f) || f.ValueKind != JsonValueKind.Array) return set;
        foreach (var x in f.EnumerateArray())
            if (x.ValueKind == JsonValueKind.String && Guid.TryParse(x.GetString(), out var g)) set.Add(g);
        return set;
    }

    /// <summary>Merges the cross-family <c>familyIds</c> list into the caller extra; a null list removes it (family/group competition).</summary>
    public static JsonElement? Merge(JsonElement? extra, List<Guid>? familyIds)
    {
        if (extra is not { ValueKind: JsonValueKind.Object } e)
        {
            if (familyIds == null) return extra;
            var fresh = new JsonObject { ["familyIds"] = new JsonArray(familyIds.Select(id => (JsonNode?)JsonValue.Create(id.ToString())).ToArray()) };
            return JsonSerializer.SerializeToElement(fresh);
        }
        var o = JsonNode.Parse(e.GetRawText()) as JsonObject ?? new JsonObject();
        if (familyIds == null) o.Remove("familyIds");
        else o["familyIds"] = new JsonArray(familyIds.Select(id => (JsonNode?)JsonValue.Create(id.ToString())).ToArray());
        return JsonSerializer.SerializeToElement(o);
    }

    /// <summary>All competition ids that are cross-family and involve <paramref name="familyId"/>.</summary>
    public static async Task<HashSet<Guid>> CrossIdsForFamilyAsync(IAppDbContext db, Guid familyId, CancellationToken ct)
    {
        var rows = await db.GamiExtras.Where(e => e.Kind == "competition").Select(e => new { e.TargetId, e.Json }).ToListAsync(ct);
        return rows.Where(r => Participates(Parse(r.Json), familyId)).Select(r => r.TargetId).ToHashSet();
    }

    public static async Task<HashSet<Guid>> AllCrossIdsAsync(IAppDbContext db, CancellationToken ct)
    {
        var rows = await db.GamiExtras.Where(e => e.Kind == "competition").Select(e => new { e.TargetId, e.Json }).ToListAsync(ct);
        return rows.Where(r => IsCross(Parse(r.Json))).Select(r => r.TargetId).ToHashSet();
    }
}

public interface IGamificationExtrasService
{
    Task<ApiResult> Join(Guid familyId, Guid competitionId, CancellationToken ct);
    Task<BoardDto> CompetitionBoard(Guid familyId, Guid competitionId, int limit, CancellationToken ct);
    Task<PublishResultsDto> PublishResults(Guid familyId, Guid competitionId, CancellationToken ct);
    Task<ApiResult> CancelSubmission(Guid familyId, Guid submissionId, CancellationToken ct);
    Task<BoardDto> GlobalBoard(string period, int limit, CancellationToken ct);
    Task<GamiConfigDto> Config(Guid familyId, CancellationToken ct);
    Task<GamiConfigDto> SaveConfig(Guid familyId, GamiConfigDto w, CancellationToken ct);
    Task<List<EarnedAchievementDto>> AchievementsOf(Guid familyId, Guid studentId, CancellationToken ct);
    Task<PagedResult<GamiAuditDto>> Audit(Guid familyId, PageQuery p, CancellationToken ct);
    // Global (cross-family competition) counterparts used by /api/v1/gamification/cross-family-competitions.
    Task<ApiResult> JoinCross(Guid competitionId, CancellationToken ct);
    Task<BoardDto> CrossBoard(Guid competitionId, int limit, CancellationToken ct);
    Task<PublishResultsDto> PublishCrossResults(Guid competitionId, CancellationToken ct);
}

public sealed class GamificationExtrasService : ServiceBase, IGamificationExtrasService
{
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IPointsService _points; private readonly INotifier _notify; private readonly IClock _clock; private readonly ContentStore _store;
    public GamificationExtrasService(IAppDbContext db, IAccessService a, IPointsService p, INotifier n, IClock c, ContentStore store) { _db = db; _a = a; _points = p; _notify = n; _clock = c; _store = store; }

    private async Task<JsonElement?> ExtraAsync(Guid id, CancellationToken ct)
    {
        var json = await _db.GamiExtras.Where(x => x.TargetId == id).Select(x => x.Json).FirstOrDefaultAsync(ct);
        return json == null ? null : GamiCross.Parse(json);
    }

    private async Task<(Competition c, JsonElement? extra)> VisibleAsync(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var c = await _db.Competitions.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Competition");
        var extra = await ExtraAsync(c.Id, ct);
        var cross = GamiCross.IsCross(extra);
        if (c.FamilyId != familyId && !(cross && GamiCross.Participates(extra, familyId))) throw ApiException.NotFound("Competition");
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent && c.Status is "draft" or "cancelled") throw ApiException.NotFound("Competition");
        return (c, extra);
    }

    private async Task<Competition> LoadCompetitionAsync(Guid competitionId, CancellationToken ct) =>
        await _db.Competitions.FirstOrDefaultAsync(x => x.Id == competitionId, ct) ?? throw ApiException.NotFound("Competition");

    /// <summary>Cross-family competitions are managed by the cross-family permission (global) or an explicit manager id with the base permission.</summary>
    private async Task RequireCrossAsync(Guid familyId, JsonElement? extra, string permission, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (s.IsAdmin) return;
        if (await _a.CanPermitAsync("gamification.cross_family_manage", familyId, ct)) return;
        if (GamiCross.ManagerIds(extra).Contains(s.UserId) && await _a.CanPermitAsync(permission, familyId, ct)) return;
        await _a.RequirePermissionAsync("gamification.cross_family_manage", familyId, ct);
    }

    public async Task<ApiResult> Join(Guid familyId, Guid competitionId, CancellationToken ct)
    {
        var (c, extra) = await VisibleAsync(familyId, competitionId, ct);
        return await JoinCore(c, extra, ct);
    }

    public async Task<ApiResult> JoinCross(Guid competitionId, CancellationToken ct)
    {
        var c = await LoadCompetitionAsync(competitionId, ct);
        var extra = await ExtraAsync(c.Id, ct);
        if (!GamiCross.IsCross(extra)) throw ApiException.NotFound("Competition");
        var s = await _a.ScopeAsync(ct);
        if (s.IsStudent && c.Status is "draft" or "cancelled") throw ApiException.NotFound("Competition");
        return await JoinCore(c, extra, ct);
    }

    private async Task<ApiResult> JoinCore(Competition c, JsonElement? extra, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students join competitions.");
        var now = _clock.UtcNow;
        if (c.Status != "active" || now >= c.EndsAt) throw ApiException.Conflict("The competition is not open.", "competition_closed");
        if (GamiCross.IsCross(extra))
        {
            var fams = GamiCross.FamilyIds(extra);
            if (!await _db.FamilyMembers.AnyAsync(m => m.UserId == s.UserId && m.RoleInFamily == Roles.Student && fams.Contains(m.FamilyId), ct)) throw ApiException.NotFound("Competition");
        }
        else
        {
            var gids = await _db.GamiTargets.Where(t => t.TargetId == c.Id && t.GroupId != null).Select(t => t.GroupId!.Value).ToListAsync(ct);
            if (c.GroupId.HasValue) gids.Add(c.GroupId.Value);
            if (gids.Count > 0 && !gids.Any(g => s.GroupIds.Contains(g))) throw ApiException.NotFound("Competition");
        }
        if (!await _db.CompetitionEntries.AnyAsync(e => e.CompetitionId == c.Id && e.StudentId == s.UserId, ct))
        { _db.CompetitionEntries.Add(new CompetitionEntry { CompetitionId = c.Id, StudentId = s.UserId, CreatedBy = s.UserId }); await _db.SaveChangesAsync(ct); }
        return NoContent();
    }

    public async Task<BoardDto> CompetitionBoard(Guid familyId, Guid competitionId, int limit, CancellationToken ct)
    {
        var (c, extra) = await VisibleAsync(familyId, competitionId, ct); var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) await _a.RequirePermissionAsync("gamification.leaderboards_view_family", familyId, ct);
        return await BoardCore(c, extra, familyId, limit, ct);
    }

    public async Task<BoardDto> CrossBoard(Guid competitionId, int limit, CancellationToken ct)
    {
        var c = await LoadCompetitionAsync(competitionId, ct);
        var extra = await ExtraAsync(c.Id, ct);
        if (!GamiCross.IsCross(extra)) throw ApiException.NotFound("Competition");
        await RequireCrossAsync(c.FamilyId, extra, "gamification.leaderboards_view_family", ct);
        return await BoardCore(c, extra, c.FamilyId, limit, ct);
    }

    private async Task<BoardDto> BoardCore(Competition c, JsonElement? extra, Guid familyId, int limit, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var cross = GamiCross.IsCross(extra);
        limit = Math.Clamp(limit, 1, 100);
        var totals = from x in _db.ChallengeSubmissions join ch in _db.Challenges on x.ChallengeId equals ch.Id
                     where ch.CompetitionId == c.Id && x.Status == "approved" && (cross || x.FamilyId == familyId)
                     group ch by x.StudentId into g select new { StudentId = g.Key, Points = g.Sum(v => v.Points) };
        var all = await totals.OrderByDescending(x => x.Points).ThenBy(x => x.StudentId).ToListAsync(ct);
        var ids = all.Select(x => x.StudentId).ToList();
        var users = await _db.Users.Where(u => ids.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Avatar }).ToListAsync(ct);
        var rows = new List<BoardRow>(); int rank = 0, prev = int.MinValue, i = 0;
        foreach (var t in all) { i++; if (t.Points != prev) { rank = i; prev = t.Points; } var u = users.First(x => x.Id == t.StudentId); rows.Add(new BoardRow(rank, t.StudentId, u.Name, u.Avatar, t.Points)); }
        var me = s.IsStudent ? rows.FirstOrDefault(r => r.StudentId == s.UserId) : null;
        return new BoardDto("competition", c.StartsAt, c.EndsAt, rows.Take(limit).ToList(), me);
    }

    public async Task<PublishResultsDto> PublishResults(Guid familyId, Guid competitionId, CancellationToken ct)
    {
        var (c, extra) = await VisibleAsync(familyId, competitionId, ct);
        var s = await _a.ScopeAsync(ct);
        if (GamiCross.IsCross(extra)) await RequireCrossAsync(familyId, extra, "gamification.competitions_publish", ct);
        else
        {
            await _a.RequirePermissionAsync("gamification.competitions_publish", familyId, ct);
            if (s.Role is Roles.Servant or Roles.AssistantSecretary && (c.GroupId == null || !s.GroupIds.Contains(c.GroupId.Value))) throw ApiException.Forbidden("You can only manage competitions of your own groups.");
        }
        return await PublishCore(c, extra, ct);
    }

    public async Task<PublishResultsDto> PublishCrossResults(Guid competitionId, CancellationToken ct)
    {
        var c = await LoadCompetitionAsync(competitionId, ct);
        var extra = await ExtraAsync(c.Id, ct);
        if (!GamiCross.IsCross(extra)) throw ApiException.NotFound("Competition");
        await RequireCrossAsync(c.FamilyId, extra, "gamification.competitions_publish", ct);
        return await PublishCore(c, extra, ct);
    }

    private async Task<PublishResultsDto> PublishCore(Competition c, JsonElement? extra, CancellationToken ct)
    {
        if (c.ResultsPublishedAt.HasValue) throw ApiException.Conflict("Results were already published.", "results_published");
        if (ScheduleRules.EffectiveStatus(c.Status, c.StartsAt, c.EndsAt, _clock.UtcNow) != "ended") throw ApiException.Conflict("The competition has not ended.", "competition_not_ended");
        var prizes = new List<int>();
        if (extra is { ValueKind: JsonValueKind.Object } ex && ex.TryGetProperty("prizePoints", out var arr) && arr.ValueKind == JsonValueKind.Array)
            foreach (var n in arr.EnumerateArray()) prizes.Add(n.ValueKind == JsonValueKind.Number && n.TryGetInt32(out var v) ? v : 0);
        if (prizes.Count == 0 && c.WinnerPoints > 0) prizes.Add(c.WinnerPoints);
        var board = await BoardCore(c, extra, c.FamilyId, 100, ct); int awarded = 0;
        var cross = GamiCross.IsCross(extra);
        var titleEn = GamiCross.Str(extra, "titleEn") ?? c.Title;
        foreach (var r in board.Rows.Where(r => r.Rank <= prizes.Count))
        {
            var amt = prizes[r.Rank - 1]; if (amt <= 0) continue;
            var fam = c.FamilyId;
            if (cross)
            {
                var own = await _db.FamilyMembers.Where(m => m.UserId == r.StudentId && m.RoleInFamily == Roles.Student).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
                if (own.HasValue) fam = own.Value;
            }
            await _points.AwardAsync(fam, r.StudentId, amt, $"Competition prize: {c.Title} (#{r.Rank})", "competition", c.Id, _a.UserId, ct, $"Competition prize: {titleEn} (#{r.Rank})"); awarded++;
            await _notify.SendAsync(r.StudentId, $"+{amt} نقطة", $"Competition prize: {c.Title}", "points", ct, null, $"+{amt} points", $"Competition prize: {titleEn}");
        }
        c.ResultsPublishedAt = _clock.UtcNow;
        await _store.LogAsync("gami", c.Id.ToString(), c.FamilyId, "publishResults", detail: $"awarded {awarded}");
        await _db.SaveChangesAsync(ct);
        return new PublishResultsDto(awarded);
    }

    public async Task<ApiResult> CancelSubmission(Guid familyId, Guid submissionId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        var sub = await _db.ChallengeSubmissions.FirstOrDefaultAsync(x => x.Id == submissionId && x.FamilyId == familyId && x.StudentId == s.UserId, ct) ?? throw ApiException.NotFound("Submission");
        if (sub.Status != "pending") throw ApiException.Conflict("Only a pending submission can be cancelled.", "not_pending");
        sub.Status = "cancelled"; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<BoardDto> GlobalBoard(string period, int limit, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (!s.IsAdmin) throw ApiException.Forbidden("The global board is for admins.");
        if (!Enum.TryParse<RankPeriod>(period, true, out var per)) throw ApiException.Validation("period", "Period must be week, month or all.");
        limit = Math.Clamp(limit, 1, 100);
        var range = RankingEngine.Range(per, _clock.UtcNow);
        var tx = _db.PointsTransactions.AsQueryable();
        if (range.From.HasValue) tx = tx.Where(t => t.CreatedAt >= range.From && t.CreatedAt < range.To);
        var top = await tx.GroupBy(t => t.StudentId).Select(g => new { StudentId = g.Key, Points = g.Sum(t => t.Amount) }).Where(x => x.Points > 0).OrderByDescending(x => x.Points).ThenBy(x => x.StudentId).Take(limit).ToListAsync(ct);
        var ids = top.Select(t => t.StudentId).ToList();
        var users = await _db.Users.Where(u => ids.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Avatar }).ToListAsync(ct);
        var rows = new List<BoardRow>(); int rank = 0, prev = int.MinValue, i = 0;
        foreach (var t in top) { i++; if (t.Points != prev) { rank = i; prev = t.Points; } var u = users.First(x => x.Id == t.StudentId); rows.Add(new BoardRow(rank, t.StudentId, u.Name, u.Avatar, t.Points)); }
        return new BoardDto(per.ToString().ToLowerInvariant(), range.From, range.To, rows, null);
    }

    private static GamiConfigDto FromJson(JsonObject o) => new(
        o["enabled"]?.GetValue<bool>() ?? true, o["weekStartDay"]?.GetValue<int>() ?? 6, o["allowResubmit"]?.GetValue<bool>() ?? false,
        o["servantMaxPoints"]?.GetValue<int>() ?? 300, o["shopMapping"]?.GetValue<bool>() ?? false, o["shopRatio"]?.GetValue<int>() ?? 1, o["reminderHours"]?.GetValue<int>() ?? 24);

    public async Task<GamiConfigDto> Config(Guid familyId, CancellationToken ct)
    { await _a.EnsureFamilyAsync(familyId, ct); return FromJson(await _store.SettingAsync(familyId, "gami.config", ct)); }

    public async Task<GamiConfigDto> SaveConfig(Guid familyId, GamiConfigDto w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.settings_manage", familyId, ct);
        if (w.WeekStartDay is < 0 or > 6) throw ApiException.Validation("weekStartDay", "0..6");
        if (w.ServantMaxPoints is < 0 or > 100000) throw ApiException.Validation("servantMaxPoints", "0..100000");
        if (w.ShopRatio is < 0 or > 100000) throw ApiException.Validation("shopRatio", "0..100000");
        if (w.ReminderHours is < 0 or > 720) throw ApiException.Validation("reminderHours", "0..720");
        await _store.SetSettingAsync(familyId, "gami.config", new JsonObject { ["enabled"] = w.Enabled, ["weekStartDay"] = w.WeekStartDay, ["allowResubmit"] = w.AllowResubmit, ["servantMaxPoints"] = w.ServantMaxPoints, ["shopMapping"] = w.ShopMapping, ["shopRatio"] = w.ShopRatio, ["reminderHours"] = w.ReminderHours }, ct);
        await _store.LogAsync("gami", familyId.ToString(), familyId, "saveConfig"); await _db.SaveChangesAsync(ct);
        return w;
    }

    public async Task<List<EarnedAchievementDto>> AchievementsOf(Guid familyId, Guid studentId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (s.IsStudent) { if (studentId != s.UserId) throw ApiException.NotFound("Student"); }
        else { await _a.RequirePermissionAsync("gamification.achievements_view", familyId, ct); await _a.EnsureStudentAsync(studentId, familyId, ct); }
        return await _db.StudentAchievements.Where(x => x.StudentId == studentId && x.FamilyId == familyId).OrderByDescending(x => x.EarnedAt)
            .Join(_db.Achievements, x => x.AchievementId, a => a.Id, (x, a) => new EarnedAchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon, x.EarnedAt)).ToListAsync(ct);
    }

    public async Task<PagedResult<GamiAuditDto>> Audit(Guid familyId, PageQuery p, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.analytics_view", familyId, ct);
        return await _db.ContentAudits.Where(x => x.Kind == "gami" && x.FamilyId == familyId).OrderByDescending(x => x.CreatedAt)
            .ToPagedAsync(p, x => new GamiAuditDto(x.Id, x.CreatedAt, x.ActorId, x.Action, x.ContentId, x.Detail), ct);
    }
}
