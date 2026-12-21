using Microsoft.EntityFrameworkCore;
using System.Text.Json;

namespace Saleeb.Application.Features;

public interface IGamificationCompetitionsService
{
    Task<PagedResult<CompetitionDto>> Competitions(Guid familyId, PageQuery p, string? status, Guid? groupId, CancellationToken ct);
    Task<ApiResult> CreateCompetition(Guid familyId, CompetitionWrite w, CancellationToken ct);
    Task<CompetitionDto> UpdateCompetition(Guid familyId, Guid id, CompetitionWrite w, CancellationToken ct);
    Task<CompetitionDto> CompetitionAction(Guid familyId, Guid id, string op, CancellationToken ct);
    Task<ApiResult> DeleteCompetition(Guid familyId, Guid id, CancellationToken ct);
    // Global (cross-family) collection used by /api/v1/gamification/cross-family-competitions.
    Task<PagedResult<CompetitionDto>> CrossFamilyCompetitions(PageQuery p, string? status, CancellationToken ct);
    Task<ApiResult> CreateCrossFamilyCompetition(CompetitionWrite w, CancellationToken ct);
    Task<CompetitionDto> UpdateCrossFamilyCompetition(Guid id, CompetitionWrite w, CancellationToken ct);
    Task<CompetitionDto> CrossFamilyCompetitionAction(Guid id, string op, CancellationToken ct);
    Task<ApiResult> DeleteCrossFamilyCompetition(Guid id, CancellationToken ct);
}

public sealed class GamificationCompetitionsService : ServiceBase, IGamificationCompetitionsService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;
    private readonly ContentStore _store;

    public GamificationCompetitionsService(IAppDbContext db, IAccessService a, IClock c, ContentStore store) { _db = db; _a = a; _clock = c; _store = store; }

    public async Task<PagedResult<CompetitionDto>> Competitions(Guid familyId, PageQuery p, string? status, Guid? groupId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var crossIds = await GamiCross.CrossIdsForFamilyAsync(_db, familyId, ct);
        return await QueryAsync(p, status, groupId, familyId, crossIds, ct);
    }

    public async Task<PagedResult<CompetitionDto>> CrossFamilyCompetitions(PageQuery p, string? status, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("gamification.cross_family_manage", null, ct);
        var crossIds = await GamiCross.AllCrossIdsAsync(_db, ct);
        return await QueryAsync(p, status, null, null, crossIds, ct);
    }

    private async Task<PagedResult<CompetitionDto>> QueryAsync(PageQuery p, string? status, Guid? groupId, Guid? familyId, HashSet<Guid> crossIds, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        var now = _clock.UtcNow;
        var onlyCross = familyId == null;
        IQueryable<Competition> q = onlyCross
            ? _db.Competitions.Where(c => crossIds.Contains(c.Id))
            : _db.Competitions.Where(c => c.FamilyId == familyId!.Value || crossIds.Contains(c.Id));
        if (s.IsStudent) { var gs = s.GroupIds; q = q.Where(c => c.Status != "draft" && c.Status != "cancelled" && c.Status != "archived" && (crossIds.Contains(c.Id) || (c.GroupId == null && c.Scope != "group") || (c.GroupId != null && gs.Contains(c.GroupId.Value)) || _db.GamiTargets.Any(t => t.TargetId == c.Id && t.GroupId != null && gs.Contains(t.GroupId.Value)))); }
        else if (!onlyCross)
        {
            await _a.RequirePermissionAsync("gamification.competitions_view", familyId!.Value, ct);
            if (s.Role is Roles.Servant or Roles.AssistantSecretary) { var gs = s.GroupIds; q = q.Where(c => crossIds.Contains(c.Id) || (c.GroupId == null && c.Scope != "group") || (c.GroupId != null && gs.Contains(c.GroupId.Value)) || _db.GamiTargets.Any(t => t.TargetId == c.Id && t.GroupId != null && gs.Contains(t.GroupId.Value))); }
        }
        if (groupId.HasValue) q = q.Where(c => c.GroupId == groupId);
        if (!string.IsNullOrWhiteSpace(status)) q = status switch { "active" => q.Where(c => c.Status == "active" && c.StartsAt <= now && c.EndsAt > now), "ended" => q.Where(c => c.Status == "ended" || (c.Status == "active" && c.EndsAt <= now)), _ => q.Where(c => c.Status == status) };
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(c => EF.Functions.Like(c.Title, Text.Like(p.Q!), "\\"));
        var sort = new Dictionary<string, System.Linq.Expressions.Expression<Func<Competition, object?>>> { ["startsAt"] = c => c.StartsAt, ["title"] = c => c.Title, ["createdAt"] = c => c.CreatedAt };
        q = q.OrderByKey(p, sort, "startsAt", true);
        var page = await q.ToPagedAsync(p, c => new { c.Id, c.FamilyId, c.GroupId, c.Scope, c.Title, c.Description, c.StartsAt, c.EndsAt, c.Status, c.WinnerPoints }, ct);
        var res = new PagedResult<CompetitionDto> { Items = page.Items.Select(c => new CompetitionDto(c.Id, c.FamilyId, c.GroupId, c.Scope == "group" && c.GroupId == null ? "groups" : c.Scope, c.Title, c.Description, c.StartsAt, c.EndsAt, c.Status, Effective(c.Status, c.StartsAt, c.EndsAt, now), c.WinnerPoints)).ToList(), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
        return await EnrichAsync(res, ct);
    }

    public async Task<ApiResult> CreateCompetition(Guid familyId, CompetitionWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (w.Scope == "crossFamily") await _a.RequirePermissionAsync("gamification.cross_family_manage", familyId, ct);
        else await _a.RequirePermissionAsync("gamification.competitions_create", familyId, ct);
        return await CreateCore(familyId, w, ct);
    }

    public async Task<ApiResult> CreateCrossFamilyCompetition(CompetitionWrite w, CancellationToken ct)
    {
        if (w.Scope != "crossFamily") throw ApiException.Validation("scope", "A global competition must use crossFamily scope.");
        await _a.RequirePermissionAsync("gamification.cross_family_manage", null, ct);
        var host = w.FamilyIds?.FirstOrDefault() ?? Guid.Empty;
        if (host == Guid.Empty) throw ApiException.Validation("familyIds", "Pick at least two families.");
        await ValidateCompetitionAsync(host, w, ct);
        if (!await _db.Families.AnyAsync(f => f.Id == host, ct)) throw ApiException.Validation("familyIds", "Family not found.");
        return await CreateCore(host, w, ct, skipValidate: true);
    }

    private async Task<ApiResult> CreateCore(Guid familyId, CompetitionWrite w, CancellationToken ct, bool skipValidate = false)
    {
        if (!skipValidate) await ValidateCompetitionAsync(familyId, w, ct);
        var cross = w.Scope == "crossFamily";
        var extra = GamiCross.Merge(w.Extra, cross ? w.FamilyIds!.Distinct().ToList() : null);
        var c = new Competition
        {
            FamilyId = familyId,
            Scope = StoreScope(w.Scope),
            GroupId = w.Scope == "group" ? w.GroupId : null,
            Title = w.Title.Trim(),
            Description = w.Description,
            StartsAt = w.StartsAt.ToUniversalTime(),
            EndsAt = w.EndsAt.ToUniversalTime(),
            WinnerPoints = w.WinnerPoints,
            CreatedBy = _a.UserId,
        };
        _db.Competitions.Add(c);
        await GamiMeta.SaveAsync(_db, "competition", familyId, c.Id, w.Scope == "groups" ? w.GroupIds : null, null, extra, ct);
        await _store.LogAsync("gami", c.Id.ToString(), familyId, "createCompetition", detail: c.Title); await _db.SaveChangesAsync(ct);
        return Created($"api/v1/families/{familyId}/gamification/competitions/{c.Id}", await FullAsync(c, ct));
    }

    public async Task<CompetitionDto> UpdateCompetition(Guid familyId, Guid id, CompetitionWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var (c, extra) = await LoadCompetitionAsync(familyId, id, ct);
        var existingCross = GamiCross.IsCross(extra);
        var targetCross = w.Scope == "crossFamily";
        if (existingCross || targetCross) await RequireCrossAsync(familyId, c, extra, "gamification.competitions_edit", allowManager: existingCross, ct);
        else await _a.RequirePermissionAsync("gamification.competitions_edit", familyId, ct);
        await UpdateCore(c, w, ct);
        return await FullAsync(c, ct);
    }

    public async Task<CompetitionDto> UpdateCrossFamilyCompetition(Guid id, CompetitionWrite w, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("gamification.cross_family_manage", null, ct);
        var c = await _db.Competitions.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Competition");
        var extra = await ExtraOfAsync(c.Id, ct);
        if (!GamiCross.IsCross(extra)) throw ApiException.NotFound("Competition");
        if (w.Scope != "crossFamily") throw ApiException.Validation("scope", "A cross-family competition must keep crossFamily scope.");
        await UpdateCore(c, w, ct);
        return await FullAsync(c, ct);
    }

    private async Task UpdateCore(Competition c, CompetitionWrite w, CancellationToken ct)
    {
        await ValidateCompetitionAsync(c.FamilyId, w, ct);
        var cross = w.Scope == "crossFamily";
        var extra = GamiCross.Merge(w.Extra, cross ? w.FamilyIds!.Distinct().ToList() : null);
        c.Title = w.Title.Trim(); c.Description = w.Description; c.StartsAt = w.StartsAt.ToUniversalTime(); c.EndsAt = w.EndsAt.ToUniversalTime(); c.Scope = StoreScope(w.Scope); c.GroupId = w.Scope == "group" ? w.GroupId : null; c.WinnerPoints = w.WinnerPoints;
        await GamiMeta.SaveAsync(_db, "competition", c.FamilyId, c.Id, w.Scope == "groups" ? w.GroupIds : null, null, extra, ct);
        await _store.LogAsync("gami", c.Id.ToString(), c.FamilyId, "updateCompetition", detail: c.Title); await _db.SaveChangesAsync(ct);
    }

    public async Task<CompetitionDto> CompetitionAction(Guid familyId, Guid id, string op, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var (c, extra) = await LoadCompetitionAsync(familyId, id, ct);
        if (GamiCross.IsCross(extra)) await RequireCrossAsync(familyId, c, extra, "gamification.competitions_publish", allowManager: true, ct);
        else await _a.RequirePermissionAsync("gamification.competitions_publish", familyId, ct);
        await ApplyActionAsync(c, familyId, op, ct);
        return await FullAsync(c, ct);
    }

    public async Task<CompetitionDto> CrossFamilyCompetitionAction(Guid id, string op, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("gamification.cross_family_manage", null, ct);
        var c = await _db.Competitions.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Competition");
        var extra = await ExtraOfAsync(c.Id, ct);
        if (!GamiCross.IsCross(extra)) throw ApiException.NotFound("Competition");
        await ApplyActionAsync(c, c.FamilyId, op, ct);
        return await FullAsync(c, ct);
    }

    private async Task ApplyActionAsync(Competition c, Guid familyId, string op, CancellationToken ct)
    {
        var from = c.Status; c.Status = ScheduleRules.CompetitionStatusFor(op);
        await _store.LogAsync("gami", c.Id.ToString(), familyId, "competition." + op, from, c.Status); await _db.SaveChangesAsync(ct);
    }

    public async Task<ApiResult> DeleteCompetition(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var (c, extra) = await LoadCompetitionAsync(familyId, id, ct);
        if (GamiCross.IsCross(extra)) await RequireCrossAsync(familyId, c, extra, "gamification.competitions_delete", allowManager: true, ct);
        else await _a.RequirePermissionAsync("gamification.competitions_delete", familyId, ct);
        c.IsDeleted = true; await _store.LogAsync("gami", c.Id.ToString(), familyId, "deleteCompetition", detail: c.Title); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> DeleteCrossFamilyCompetition(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("gamification.cross_family_manage", null, ct);
        var c = await _db.Competitions.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Competition");
        var extra = await ExtraOfAsync(c.Id, ct);
        if (!GamiCross.IsCross(extra)) throw ApiException.NotFound("Competition");
        c.IsDeleted = true; await _store.LogAsync("gami", c.Id.ToString(), c.FamilyId, "deleteCompetition", detail: c.Title); await _db.SaveChangesAsync(ct); return NoContent();
    }

    private async Task<PagedResult<CompetitionDto>> EnrichAsync(PagedResult<CompetitionDto> r, CancellationToken ct)
    {
        var meta = await GamiMeta.LoadAsync(_db, r.Items.Select(i => i.Id), ct);
        var rp = await _db.Competitions.Where(c => r.Items.Select(i => i.Id).Contains(c.Id)).Select(c => new { c.Id, c.ResultsPublishedAt }).ToDictionaryAsync(x => x.Id, x => x.ResultsPublishedAt, ct);
        var sc = await _a.ScopeAsync(ct); var joined = sc.IsStudent ? (await _db.CompetitionEntries.Where(e => e.StudentId == sc.UserId).Select(e => e.CompetitionId).ToListAsync(ct)).ToHashSet() : null;
        return new PagedResult<CompetitionDto>
        {
            Items = r.Items.Select(i =>
            {
                var ex = meta.Extra.TryGetValue(i.Id, out var e) ? (JsonElement?)e : null;
                var cross = GamiCross.IsCross(ex);
                return i with
                {
                    Scope = cross ? "crossFamily" : i.Scope,
                    GroupIds = cross ? null : meta.Groups.GetValueOrDefault(i.Id),
                    FamilyIds = cross ? GamiCross.FamilyIds(ex) : null,
                    Extra = ex,
                    Joined = joined?.Contains(i.Id),
                    ResultsPublishedAt = rp.GetValueOrDefault(i.Id),
                };
            }).ToList(),
            Page = r.Page, PageSize = r.PageSize, TotalCount = r.TotalCount, TotalPages = r.TotalPages, HasNext = r.HasNext, HasPrevious = r.HasPrevious
        };
    }

    private async Task<CompetitionDto> FullAsync(Competition c, CancellationToken ct)
    {
        var meta = await GamiMeta.LoadAsync(_db, new[] { c.Id }, ct);
        var ex = meta.Extra.TryGetValue(c.Id, out var e) ? (JsonElement?)e : null;
        var cross = GamiCross.IsCross(ex);
        return ToDto(c, ex) with { GroupIds = cross ? null : meta.Groups.GetValueOrDefault(c.Id), Extra = ex, ResultsPublishedAt = c.ResultsPublishedAt, FamilyIds = cross ? GamiCross.FamilyIds(ex) : null };
    }

    private static string Effective(string status, DateTime s, DateTime e, DateTime now) => ScheduleRules.EffectiveStatus(status, s, e, now);

    private async Task<JsonElement?> ExtraOfAsync(Guid id, CancellationToken ct)
    {
        var json = await _db.GamiExtras.Where(x => x.TargetId == id).Select(x => x.Json).FirstOrDefaultAsync(ct);
        return json == null ? null : GamiCross.Parse(json);
    }

    private async Task<(Competition c, JsonElement? extra)> LoadCompetitionAsync(Guid familyId, Guid id, CancellationToken ct)
    {
        var c = await _db.Competitions.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Competition");
        var extra = await ExtraOfAsync(c.Id, ct);
        var cross = GamiCross.IsCross(extra);
        if (c.FamilyId != familyId && !(cross && GamiCross.Participates(extra, familyId))) throw ApiException.NotFound("Competition");
        var s = await _a.ScopeAsync(ct);
        if (!cross && s.Role is Roles.Servant or Roles.AssistantSecretary && (c.GroupId == null || !s.GroupIds.Contains(c.GroupId.Value))) throw ApiException.Forbidden("You can only manage competitions of your own groups.");
        return (c, extra);
    }

    private async Task RequireCrossAsync(Guid familyId, Competition c, JsonElement? extra, string permission, bool allowManager, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (s.IsAdmin) return;
        if (await _a.CanPermitAsync("gamification.cross_family_manage", familyId, ct)) return;
        if (allowManager && GamiCross.ManagerIds(extra).Contains(s.UserId) && await _a.CanPermitAsync(permission, familyId, ct)) return;
        await _a.RequirePermissionAsync("gamification.cross_family_manage", familyId, ct);
    }

    private static string StoreScope(string scope) => scope switch { "groups" => "group", "crossFamily" => "family", _ => scope };

    private async Task ValidateCompetitionAsync(Guid familyId, CompetitionWrite w, CancellationToken ct)
    {
        if (w.Scope is not ("family" or "group" or "groups" or "crossFamily")) throw ApiException.Validation("scope", "Scope must be family, group, groups or crossFamily.");
        if (w.EndsAt <= w.StartsAt) throw ApiException.Validation("endsAt", "End must be after start.");
        if (w.Scope == "crossFamily")
        {
            var fams = (w.FamilyIds ?? new()).Distinct().ToList();
            if (fams.Count < 2) throw ApiException.Validation("familyIds", "Pick at least two families.");
            var known = await _db.Families.CountAsync(f => fams.Contains(f.Id), ct);
            if (known != fams.Count) throw ApiException.Validation("familyIds", "Family not found.");
            if (w.GroupId.HasValue || w.GroupIds is { Count: > 0 }) throw ApiException.Validation("groupIds", "A cross-family competition takes no groups.");
            if (w.Extra is { ValueKind: JsonValueKind.Object } ex && ex.TryGetProperty("achievementId", out var ach) && ach.ValueKind == JsonValueKind.String && !string.IsNullOrWhiteSpace(ach.GetString()))
                throw ApiException.Validation("achievementId", "A family achievement cannot be tied to a cross-family competition.");
            return;
        }
        if (w.FamilyIds is { Count: > 0 }) throw ApiException.Validation("familyIds", "familyIds is only valid with crossFamily scope.");
        if (w.Scope == "groups")
        {
            var gl = (w.GroupIds ?? new()).Distinct().ToList();
            if (gl.Count == 0) throw ApiException.Validation("groupIds", "Pick at least one group.");
            if (gl.Count > 1) await _a.RequirePermissionAsync("gamification.competitions_manage_scope", familyId, ct);
            var mine = await (await _a.GroupIdsInScopeAsync(familyId, ct)).ToListAsync(ct);
            if (gl.Any(g => !mine.Contains(g))) throw ApiException.Validation("groupIds", "Group not found in your scope.");
        }
        else if (w.Scope == "family")
        {
            if (w.GroupId.HasValue) throw ApiException.Validation("groupId", "A family-wide competition has no group.");
            await _a.RequirePermissionAsync("gamification.competitions_manage_scope", familyId, ct);
        }
        else
        {
            if (!w.GroupId.HasValue) throw ApiException.Validation("groupId", "A group competition needs a group.");
            var gids = await _a.GroupIdsInScopeAsync(familyId, ct);
            if (!await gids.AnyAsync(g => g == w.GroupId, ct)) throw ApiException.Validation("groupId", "Group not found in your scope.");
        }
    }

    private static CompetitionDto ToDto(Competition c, JsonElement? extra)
    {
        var cross = GamiCross.IsCross(extra);
        var scope = cross ? "crossFamily" : (c.Scope == "group" && c.GroupId == null ? "groups" : c.Scope);
        return new CompetitionDto(c.Id, c.FamilyId, c.GroupId, scope, c.Title, c.Description, c.StartsAt, c.EndsAt, c.Status, Effective(c.Status, c.StartsAt, c.EndsAt, DateTime.UtcNow), c.WinnerPoints, FamilyIds: cross ? GamiCross.FamilyIds(extra) : null);
    }
}
