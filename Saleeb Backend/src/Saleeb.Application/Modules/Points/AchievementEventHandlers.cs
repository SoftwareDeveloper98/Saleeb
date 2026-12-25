using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Events;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Points;

public sealed class PointsAwardedEventHandler(IPointsDbContext db, IEventPublisher events)
    : IEventHandler<PointsAwardedEvent>
{
    public async Task HandleAsync(PointsAwardedEvent @event, CancellationToken ct)
    {
        var total = await db.PointsTransactions.Where(t => t.StudentId == @event.StudentId && t.FamilyId == @event.FamilyId && t.Amount > 0).SumAsync(t => t.Amount, ct);
        var owned = db.StudentAchievements.Where(s => s.StudentId == @event.StudentId).Select(s => s.AchievementId);
        var earned = await db.Achievements.Where(a => a.FamilyId == @event.FamilyId && a.PointsThreshold > 0 && a.PointsThreshold <= total && !owned.Contains(a.Id)).ToListAsync(ct);
        foreach (var a in earned)
        {
            var sa = new StudentAchievement { FamilyId = @event.FamilyId, StudentId = @event.StudentId, AchievementId = a.Id };
            db.StudentAchievements.Add(sa);
            try
            {
                await db.SaveChangesAsync(ct);
            }
            catch (DbUpdateException ex) when (PersistenceErrors.IsUniqueViolation(ex))
            {
                foreach (var entry in db.ChangeTracker.Entries())
                    if (ReferenceEquals(entry.Entity, sa)) entry.State = EntityState.Detached;
                continue;
            }
            await events.PublishAsync(new AchievementUnlockedEvent(@event.FamilyId, @event.StudentId, a.Id, a.TitleAr, a.TitleEn), ct);
        }
    }
}

public sealed class AchievementUnlockedEventHandler(INotifier notify)
    : IEventHandler<AchievementUnlockedEvent>
{
    public Task HandleAsync(AchievementUnlockedEvent @event, CancellationToken ct) =>
        notify.SendAsync(@event.StudentId, @event.TitleAr, @event.TitleAr, "achievement", ct, null, @event.TitleEn, @event.TitleEn);
}
