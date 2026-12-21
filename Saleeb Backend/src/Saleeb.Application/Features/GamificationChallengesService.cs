using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IGamificationChallengesService
{
    Task<PagedResult<ChallengeDto>> Challenges(Guid familyId, PageQuery p, string? status, Guid? groupId, Guid? competitionId, CancellationToken ct);
    Task<ApiResult> CreateChallenge(Guid familyId, ChallengeWrite w, CancellationToken ct);
    Task<ChallengeDto> UpdateChallenge(Guid familyId, Guid id, ChallengeWrite w, CancellationToken ct);
    Task<ApiResult> ChallengeAction(Guid familyId, Guid id, string op, CancellationToken ct);
    Task<ApiResult> DeleteChallenge(Guid familyId, Guid id, CancellationToken ct);
}

public sealed class GamificationChallengesService : ServiceBase, IGamificationChallengesService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;
    private readonly ContentStore _store;

    public GamificationChallengesService(IAppDbContext db, IAccessService a, IClock c, ContentStore store) { _db = db; _a = a; _clock = c; _store = store; }



    public async Task<PagedResult<ChallengeDto>> Challenges(Guid familyId, PageQuery p, string? status, Guid? groupId, Guid? competitionId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct); var now = _clock.UtcNow; var me = s.UserId;
        var q = _db.Challenges.Where(c => c.FamilyId == familyId);
        if (s.IsStudent) { var gs = s.GroupIds; q = q.Where(c => c.Status == "active" && ((!_db.GamiTargets.Any(t => t.TargetId == c.Id) && (c.GroupId == null || gs.Contains(c.GroupId.Value))) || _db.GamiTargets.Any(t => t.TargetId == c.Id && ((t.GroupId != null && gs.Contains(t.GroupId.Value)) || t.StudentId == me)))); }
        else
        {
            await _a.RequirePermissionAsync("gamification.challenges_view", familyId, ct);
            if (s.Role is Roles.Servant or Roles.AssistantSecretary) { var gs = s.GroupIds; q = q.Where(c => c.GroupId == null || gs.Contains(c.GroupId.Value)); }
        }
        if (groupId.HasValue) q = q.Where(c => c.GroupId == groupId);
        if (competitionId.HasValue) q = q.Where(c => c.CompetitionId == competitionId);
        if (!string.IsNullOrWhiteSpace(status)) q = status == "active" ? q.Where(c => c.Status == "active" && c.StartsAt <= now && c.EndsAt > now) : q.Where(c => c.Status == status);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(c => EF.Functions.Like(c.Title, Text.Like(p.Q!), "\\"));
        var sort = new Dictionary<string, System.Linq.Expressions.Expression<Func<Challenge, object?>>> { ["endsAt"] = c => c.EndsAt, ["startsAt"] = c => c.StartsAt, ["points"] = c => c.Points, ["title"] = c => c.Title };
        q = q.OrderByKey(p, sort, "endsAt");
        var page = await q.ToPagedAsync(p, c => new { c.Id, c.FamilyId, c.GroupId, c.CategoryId, c.CompetitionId, c.Title, c.Description, c.Points, c.StartsAt, c.EndsAt, c.RequiresReview, c.Status, My = _db.ChallengeSubmissions.Where(x => x.ChallengeId == c.Id && x.StudentId == me && x.Status != "cancelled").Select(x => x.Status).FirstOrDefault() }, ct);
        var res = new PagedResult<ChallengeDto> { Items = page.Items.Select(c => new ChallengeDto(c.Id, c.FamilyId, c.GroupId, c.CategoryId, c.CompetitionId, c.Title, c.Description, c.Points, c.StartsAt, c.EndsAt, c.RequiresReview, c.Status, Effective(c.Status, c.StartsAt, c.EndsAt, now), c.My)).ToList(), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
        var meta = await GamiMeta.LoadAsync(_db, res.Items.Select(i => i.Id), ct);
        return new PagedResult<ChallengeDto> { Items = res.Items.Select(i => i with { GroupIds = meta.Groups.GetValueOrDefault(i.Id), StudentIds = meta.Students.GetValueOrDefault(i.Id), Extra = meta.Extra.TryGetValue(i.Id, out var e) ? e : null }).ToList(), Page = res.Page, PageSize = res.PageSize, TotalCount = res.TotalCount, TotalPages = res.TotalPages, HasNext = res.HasNext, HasPrevious = res.HasPrevious };
    }


    public async Task<ApiResult> CreateChallenge(Guid familyId, ChallengeWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.challenges_create", familyId, ct);
        await ValidateChallengeAsync(familyId, w, ct);
        var c = new Challenge { FamilyId = familyId, GroupId = w.GroupId, CategoryId = w.CategoryId, CompetitionId = w.CompetitionId, Title = w.Title.Trim(), Description = w.Description, Points = w.Points, StartsAt = w.StartsAt.ToUniversalTime(), EndsAt = w.EndsAt.ToUniversalTime(), RequiresReview = w.RequiresReview, CreatedBy = _a.UserId };
        _db.Challenges.Add(c); await GamiMeta.SaveAsync(_db, "challenge", familyId, c.Id, w.GroupIds, w.StudentIds, w.Extra, ct); await _store.LogAsync("gami", c.Id.ToString(), familyId, "createChallenge", detail: c.Title); await _db.SaveChangesAsync(ct);
        return Created($"api/v1/families/{familyId}/gamification/challenges/{c.Id}", new ChallengeDto(c.Id, familyId, c.GroupId, c.CategoryId, c.CompetitionId, c.Title, c.Description, c.Points, c.StartsAt, c.EndsAt, c.RequiresReview, c.Status, Effective(c.Status, c.StartsAt, c.EndsAt, DateTime.UtcNow), null, w.GroupIds, w.StudentIds, w.Extra));
    }


    public async Task<ChallengeDto> UpdateChallenge(Guid familyId, Guid id, ChallengeWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.challenges_edit", familyId, ct);
        var c = await LoadChallengeAsync(familyId, id, ct); await ValidateChallengeAsync(familyId, w, ct);
        c.Title = w.Title.Trim(); c.Description = w.Description; c.Points = w.Points; c.StartsAt = w.StartsAt.ToUniversalTime(); c.EndsAt = w.EndsAt.ToUniversalTime(); c.RequiresReview = w.RequiresReview; c.GroupId = w.GroupId; c.CategoryId = w.CategoryId; c.CompetitionId = w.CompetitionId;
        await GamiMeta.SaveAsync(_db, "challenge", familyId, c.Id, w.GroupIds, w.StudentIds, w.Extra, ct); await _store.LogAsync("gami", c.Id.ToString(), familyId, "updateChallenge", detail: c.Title);
        await _db.SaveChangesAsync(ct);
        return new ChallengeDto(c.Id, familyId, c.GroupId, c.CategoryId, c.CompetitionId, c.Title, c.Description, c.Points, c.StartsAt, c.EndsAt, c.RequiresReview, c.Status, Effective(c.Status, c.StartsAt, c.EndsAt, DateTime.UtcNow), null, w.GroupIds, w.StudentIds, w.Extra);
    }


    public async Task<ApiResult> ChallengeAction(Guid familyId, Guid id, string op, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.challenges_edit", familyId, ct);
        var c = await LoadChallengeAsync(familyId, id, ct); var from = c.Status; c.Status = ScheduleRules.ChallengeStatusFor(op); await _store.LogAsync("gami", c.Id.ToString(), familyId, "challenge." + op, from, c.Status); await _db.SaveChangesAsync(ct); return NoContent();
    }


    public async Task<ApiResult> DeleteChallenge(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.challenges_delete", familyId, ct);
        var c = await LoadChallengeAsync(familyId, id, ct); c.IsDeleted = true; await _store.LogAsync("gami", c.Id.ToString(), familyId, "deleteChallenge", detail: c.Title); await _db.SaveChangesAsync(ct); return NoContent();
    }



    private static string Effective(string status, DateTime s, DateTime e, DateTime now) => ScheduleRules.EffectiveStatus(status, s, e, now);



    private async Task<Challenge> LoadChallengeAsync(Guid familyId, Guid id, CancellationToken ct)
    {
        var c = await _db.Challenges.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Challenge");
        var s = await _a.ScopeAsync(ct);
        if (s.Role is Roles.Servant or Roles.AssistantSecretary && (c.GroupId == null || !s.GroupIds.Contains(c.GroupId.Value))) throw ApiException.Forbidden("You can only manage challenges of your own groups.");
        return c;
    }



    private async Task ValidateChallengeAsync(Guid familyId, ChallengeWrite w, CancellationToken ct)
    {
        if (w.EndsAt <= w.StartsAt) throw ApiException.Validation("endsAt", "End must be after start.");
        var gids = await _a.GroupIdsInScopeAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (w.GroupId.HasValue && !await gids.AnyAsync(g => g == w.GroupId, ct)) throw ApiException.Validation("groupId", "Group not found in your scope.");
        if (!w.GroupId.HasValue && w.GroupIds is not { Count: > 0 } && w.StudentIds is not { Count: > 0 } && s.Role is Roles.Servant or Roles.AssistantSecretary) throw ApiException.Forbidden("Family-wide challenges need the secretary.");
        if (w.GroupIds is { Count: > 0 })
        {
            var mine = await gids.ToListAsync(ct);
            if (w.GroupIds.Any(g => !mine.Contains(g))) throw ApiException.Validation("groupIds", "Group not found in your scope.");
        }
        if (w.StudentIds is { Count: > 0 })
        {
            var sids = await (await _a.StudentIdsInScopeAsync(familyId, ct)).ToListAsync(ct);
            if (w.StudentIds.Any(x => !sids.Contains(x))) throw ApiException.Validation("studentIds", "Student not found in your scope.");
        }
        if (w.CategoryId.HasValue && !await _db.GamiCategories.AnyAsync(c => c.Id == w.CategoryId && c.FamilyId == familyId, ct)) throw ApiException.Validation("categoryId", "Category not found.");
        if (w.CompetitionId.HasValue)
        {
            var comp = await _db.Competitions.FirstOrDefaultAsync(c => c.Id == w.CompetitionId.Value, ct);
            if (comp == null) throw ApiException.Validation("competitionId", "Competition not found.");
            if (comp.FamilyId != familyId)
            {
                // A family's challenge may score a cross-family competition that family participates in.
                var json = await _db.GamiExtras.Where(e => e.Kind == "competition" && e.TargetId == comp.Id).Select(e => e.Json).FirstOrDefaultAsync(ct);
                var ex = json == null ? (System.Text.Json.JsonElement?)null : GamiCross.Parse(json);
                if (!GamiCross.Participates(ex, familyId)) throw ApiException.Validation("competitionId", "Competition not found.");
            }
        }
        if (s.Role == Roles.Servant)
        {
            var cfg = await _store.SettingAsync(familyId, "gami.config", ct);
            var max = cfg["servantMaxPoints"] is System.Text.Json.Nodes.JsonValue sv && sv.TryGetValue<int>(out var mv) ? mv : 300;
            if (max > 0 && w.Points > max) throw ApiException.Validation("points", $"A servant may set at most {max} points on one challenge.");
        }
    }
}
