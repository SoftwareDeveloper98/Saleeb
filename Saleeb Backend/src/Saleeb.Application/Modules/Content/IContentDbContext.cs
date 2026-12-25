using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Content;

/// <summary>Narrow persistence surface for the Content module, implemented by the shared AppDbContext.</summary>
public interface IContentDbContext
{
    DbSet<AboutEntry> AboutEntries { get; }
    DbSet<AppSetting> AppSettings { get; }
    DbSet<AttendanceRecord> AttendanceRecords { get; }
    DbSet<AttendanceSession> AttendanceSessions { get; }
    DbSet<ChallengeSubmission> ChallengeSubmissions { get; }
    DbSet<Challenge> Challenges { get; }
    DbSet<Competition> Competitions { get; }
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<ContentItem> ContentItems { get; }
    DbSet<ContentReport> ContentReports { get; }
    DbSet<ContentSetting> ContentSettings { get; }
    DbSet<CurrencyTransaction> CurrencyTransactions { get; }
    DbSet<EventRegistration> EventRegistrations { get; }
    DbSet<FamilyEvent> Events { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<HomeConfig> HomeConfigs { get; }
    DbSet<HomePublication> HomePublications { get; }
    DbSet<MediaAsset> MediaAssets { get; }
    DbSet<Notification> Notifications { get; }
    DbSet<PermissionGrant> PermissionGrants { get; }
    DbSet<PointsTransaction> PointsTransactions { get; }
    DbSet<Post> Posts { get; }
    DbSet<ShopOrder> ShopOrders { get; }
    DbSet<Stage> Stages { get; }
    DbSet<TourProgressRec> TourProgress { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
