using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Notifications;

/// <summary>Narrow persistence surface for the Notifications module, implemented by the shared AppDbContext.</summary>
public interface INotificationsDbContext
{
    DbSet<DeviceToken> DeviceTokens { get; }
    DbSet<FootballTeam> FootballTeams { get; }
    DbSet<Notification> Notifications { get; }
    DbSet<PushOutboxMessage> PushOutboxMessages { get; }
    DbSet<User> Users { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
