using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IGamificationCatalogService
{
    Task<List<CategoryDto>> Categories(Guid familyId, CancellationToken ct);
    Task<ApiResult> CreateCategory(Guid familyId, CategoryWrite w, CancellationToken ct);
    Task<ApiResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct);
    Task<List<AchievementDto>> Achievements(Guid familyId, CancellationToken ct);
    Task<ApiResult> CreateAchievement(Guid familyId, AchievementWrite w, CancellationToken ct);
    Task<ApiResult> DeleteAchievement(Guid familyId, Guid id, CancellationToken ct);
    Task<AchievementDto> UpdateAchievement(Guid familyId, Guid id, AchievementEdit w, CancellationToken ct);
    Task<ApiResult> GrantAchievement(Guid familyId, Guid id, Guid studentId, CancellationToken ct);
    Task<Dictionary<string, int>> AchievementCounts(Guid familyId, CancellationToken ct);
}

public sealed class GamificationCatalogService : ServiceBase, IGamificationCatalogService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;

    private readonly INotifier _notify;
    public GamificationCatalogService(IAppDbContext db, IAccessService a, INotifier n) { _db = db; _a = a; _notify = n; }



    public async Task<List<CategoryDto>> Categories(Guid familyId, CancellationToken ct) { await _a.EnsureFamilyAsync(familyId, ct); return await _db.GamiCategories.Where(c => c.FamilyId == familyId).OrderBy(c => c.NameEn).Select(c => new CategoryDto(c.Id, c.NameAr, c.NameEn, c.Icon)).ToListAsync(ct); }


    public async Task<ApiResult> CreateCategory(Guid familyId, CategoryWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.settings_manage", familyId, ct);
        var c = new GamiCategory { FamilyId = familyId, NameAr = w.NameAr, NameEn = w.NameEn, Icon = w.Icon };
        _db.GamiCategories.Add(c); await _db.SaveChangesAsync(ct);
        return Created($"api/v1/families/{familyId}/gamification/categories/{c.Id}", new CategoryDto(c.Id, c.NameAr, c.NameEn, c.Icon));
    }


    public async Task<ApiResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.settings_manage", familyId, ct);
        var c = await _db.GamiCategories.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Category");
        c.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }


    public async Task<List<AchievementDto>> Achievements(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var me = _a.UserId;
        return await _db.Achievements.Where(a => a.FamilyId == familyId).OrderBy(a => a.PointsThreshold).Select(a => new AchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon, a.PointsThreshold, _db.StudentAchievements.Any(s => s.AchievementId == a.Id && s.StudentId == me))).ToListAsync(ct);
    }


    public async Task<ApiResult> CreateAchievement(Guid familyId, AchievementWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.achievements_manage", familyId, ct);
        var a = new Achievement { FamilyId = familyId, TitleAr = w.TitleAr, TitleEn = w.TitleEn, Icon = w.Icon, PointsThreshold = w.PointsThreshold };
        _db.Achievements.Add(a); await _db.SaveChangesAsync(ct);
        return Created("", new AchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon, a.PointsThreshold, false));
    }


    public async Task<ApiResult> DeleteAchievement(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.achievements_manage", familyId, ct);
        var a = await _db.Achievements.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Achievement");
        a.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }


    public async Task<AchievementDto> UpdateAchievement(Guid familyId, Guid id, AchievementEdit w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.achievements_manage", familyId, ct);
        var a = await _db.Achievements.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Achievement");
        a.TitleAr = w.TitleAr; a.TitleEn = w.TitleEn; a.Icon = w.Icon; a.PointsThreshold = w.PointsThreshold ?? a.PointsThreshold; a.UpdatedBy = _a.UserId;
        await _db.SaveChangesAsync(ct);
        return new AchievementDto(a.Id, a.TitleAr, a.TitleEn, a.Icon, a.PointsThreshold, false);
    }

    /// <summary>Hands an achievement to a student in the caller's scope by hand (gamification.achievements_manage). Once per student.</summary>
    public async Task<ApiResult> GrantAchievement(Guid familyId, Guid id, Guid studentId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.achievements_manage", familyId, ct);
        var a = await _db.Achievements.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Achievement");
        await _a.EnsureStudentAsync(studentId, familyId, ct);
        if (await _db.StudentAchievements.AnyAsync(x => x.AchievementId == id && x.StudentId == studentId, ct)) throw ApiException.Conflict("The student already has this achievement.", "already_granted");
        _db.StudentAchievements.Add(new StudentAchievement { FamilyId = familyId, StudentId = studentId, AchievementId = id, CreatedBy = _a.UserId });
        await _db.SaveChangesAsync(ct);
        await _notify.SendAsync(studentId, a.TitleAr, a.TitleAr, "achievement", ct, null, a.TitleEn, a.TitleEn);
        return NoContent();
    }

    /// <summary>How many students earned each achievement of the family (by achievement id).</summary>
    public async Task<Dictionary<string, int>> AchievementCounts(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("gamification.achievements_view", familyId, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var rows = await _db.StudentAchievements.Where(x => x.FamilyId == familyId && ids.Contains(x.StudentId)).GroupBy(x => x.AchievementId).Select(g => new { g.Key, N = g.Count() }).ToListAsync(ct);
        return rows.ToDictionary(r => r.Key.ToString(), r => r.N);
    }
}
