using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Services;

public sealed class PointsService : IPointsService
{
    private readonly IAppDbContext _db;
    private readonly INotifier _n;
    public PointsService(IAppDbContext db, INotifier n) { _db = db; _n = n; }

    /// <summary>Append-only ledger. Balances are always SUM(Amount); also grants achievements whose threshold was crossed.</summary>
    public async Task<PointsTransaction> AwardAsync(Guid familyId, Guid studentId, int amount, string reason, string sourceType, Guid? sourceId, Guid? issuerId, CancellationToken ct = default, string? reasonEn = null)
    {
        if (amount == 0) throw ApiException.Validation("amount", "Amount must not be zero.");
        var tx = new PointsTransaction { FamilyId = familyId, StudentId = studentId, Amount = amount, Reason = reason, ReasonEn = string.IsNullOrWhiteSpace(reasonEn) ? null : reasonEn.Trim(), SourceType = sourceType, SourceId = sourceId, IssuerId = issuerId, CreatedBy = issuerId };
        _db.PointsTransactions.Add(tx);
        await _db.SaveChangesAsync(ct);
        if (amount > 0)
        {
            var total = await _db.PointsTransactions.Where(t => t.StudentId == studentId && t.FamilyId == familyId && t.Amount > 0).SumAsync(t => t.Amount, ct);
            var owned = _db.StudentAchievements.Where(s => s.StudentId == studentId).Select(s => s.AchievementId);
            var earned = await _db.Achievements.Where(a => a.FamilyId == familyId && a.PointsThreshold > 0 && a.PointsThreshold <= total && !owned.Contains(a.Id)).ToListAsync(ct);
            foreach (var a in earned)
            {
                _db.StudentAchievements.Add(new StudentAchievement { FamilyId = familyId, StudentId = studentId, AchievementId = a.Id });
                await _n.SendAsync(studentId, a.TitleAr, a.TitleAr, "achievement", ct, null, a.TitleEn, a.TitleEn);
            }
            if (earned.Count > 0) await _db.SaveChangesAsync(ct);
        }
        return tx;
    }

    public Task<int> BalanceAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default)
    {
        var q = _db.PointsTransactions.Where(t => t.StudentId == studentId);
        if (familyId.HasValue) q = q.Where(t => t.FamilyId == familyId.Value);
        return q.SumAsync(t => (int?)t.Amount, ct).ContinueWith(t => t.Result ?? 0, ct);
    }
}

