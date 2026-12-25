using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Accounts;
using Saleeb.Application.Modules.Attendance;
using Saleeb.Application.Modules.BackgroundJobs;
using Saleeb.Application.Modules.Branding;
using Saleeb.Application.Modules.Chat;
using Saleeb.Application.Modules.ChurchManagement;
using Saleeb.Application.Modules.Community;
using Saleeb.Application.Modules.Content;
using Saleeb.Application.Modules.Engagement;
using Saleeb.Application.Modules.Events;
using Saleeb.Application.Modules.Gamification;
using Saleeb.Application.Modules.HotCampaign;
using Saleeb.Application.Modules.Identity;
using Saleeb.Application.Modules.Interaction;
using Saleeb.Application.Modules.Notifications;
using Saleeb.Application.Modules.Organisation;
using Saleeb.Application.Modules.Points;
using Saleeb.Application.Modules.Scripture;
using Saleeb.Application.Modules.Seasons;
using Saleeb.Application.Modules.Shop;
using Saleeb.Application.Modules.SocialProfile;
using Saleeb.Application.Modules.Wheel;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence;

public class AppDbContext : DbContext, ITransactionDbContext, IAccountsDbContext, IAttendanceDbContext, IBackgroundJobsDbContext, IBrandingDbContext, IChatDbContext, IChurchManagementDbContext, ICommunityDbContext, IContentDbContext, IEngagementDbContext, IEventsDbContext, IGamificationDbContext, IHotCampaignDbContext, IIdentityDbContext, IInteractionDbContext, INotificationsDbContext, IOrganisationDbContext, IPointsDbContext, IScriptureDbContext, ISeasonsDbContext, IShopDbContext, ISocialProfileDbContext, IWheelDbContext, IAccountDeletionDbContext
{
    private readonly ICurrentUser? _currentUser;

    public AppDbContext(DbContextOptions<AppDbContext> o, ICurrentUser? currentUser = null) : base(o) { _currentUser = currentUser; }

    public DbSet<User> Users => Set<User>();
    public DbSet<FootballTeam> FootballTeams => Set<FootballTeam>();
    public DbSet<Church> Churches => Set<Church>();
    public DbSet<Family> Families => Set<Family>();
    public DbSet<FamilyMember> FamilyMembers => Set<FamilyMember>();
    public DbSet<Stage> Stages => Set<Stage>();
    public DbSet<StageAssignment> StageAssignments => Set<StageAssignment>();
    public DbSet<Group> Groups => Set<Group>();
    public DbSet<GroupAssignment> GroupAssignments => Set<GroupAssignment>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<PermissionGrant> PermissionGrants => Set<PermissionGrant>();
    public DbSet<AuditLog> AuditLogs => Set<AuditLog>();
    public DbSet<AttendancePolicy> AttendancePolicies => Set<AttendancePolicy>();
    public DbSet<AttendanceSession> AttendanceSessions => Set<AttendanceSession>();
    public DbSet<AttendanceRecord> AttendanceRecords => Set<AttendanceRecord>();
    public DbSet<PointsTransaction> PointsTransactions => Set<PointsTransaction>();
    public DbSet<GamiCategory> GamiCategories => Set<GamiCategory>();
    public DbSet<Competition> Competitions => Set<Competition>();
    public DbSet<Challenge> Challenges => Set<Challenge>();
    public DbSet<ChallengeSubmission> ChallengeSubmissions => Set<ChallengeSubmission>();
    public DbSet<Achievement> Achievements => Set<Achievement>();
    public DbSet<StudentAchievement> StudentAchievements => Set<StudentAchievement>();
    public DbSet<LegacyChallengeProgress> LegacyChallengeProgresses => Set<LegacyChallengeProgress>();
    public DbSet<LegacySpin> LegacySpins => Set<LegacySpin>();
    public DbSet<ShopCategory> ShopCategories => Set<ShopCategory>();
    public DbSet<ShopProduct> ShopProducts => Set<ShopProduct>();
    public DbSet<ShopOffer> ShopOffers => Set<ShopOffer>();
    public DbSet<ShopOrder> ShopOrders => Set<ShopOrder>();
    public DbSet<CurrencyTransaction> CurrencyTransactions => Set<CurrencyTransaction>();
    public DbSet<Post> Posts => Set<Post>();
    public DbSet<PostComment> PostComments => Set<PostComment>();
    public DbSet<PostReaction> PostReactions => Set<PostReaction>();
    public DbSet<ContentReport> ContentReports => Set<ContentReport>();
    public DbSet<StudentPublishGrant> StudentPublishGrants => Set<StudentPublishGrant>();
    public DbSet<CommentCategory> CommentCategories => Set<CommentCategory>();
    public DbSet<CommentTemplate> CommentTemplates => Set<CommentTemplate>();
    public DbSet<ContentSave> ContentSaves => Set<ContentSave>();
    public DbSet<ContentShare> ContentShares => Set<ContentShare>();
    public DbSet<CommentLike> CommentLikes => Set<CommentLike>();
    public DbSet<GamiTarget> GamiTargets => Set<GamiTarget>();
    public DbSet<GamiExtra> GamiExtras => Set<GamiExtra>();
    public DbSet<CompetitionEntry> CompetitionEntries => Set<CompetitionEntry>();
    public DbSet<UserBlock> UserBlocks => Set<UserBlock>();
    public DbSet<FamilyEvent> Events => Set<FamilyEvent>();
    public DbSet<EventRegistration> EventRegistrations => Set<EventRegistration>();
    public DbSet<Notification> Notifications => Set<Notification>();
    public DbSet<DeviceToken> DeviceTokens => Set<DeviceToken>();
    public DbSet<PushOutboxMessage> PushOutboxMessages => Set<PushOutboxMessage>();
    public DbSet<BackgroundTaskLease> BackgroundTaskLeases => Set<BackgroundTaskLease>();
    public DbSet<HomeConfig> HomeConfigs => Set<HomeConfig>();
    public DbSet<Friendship> Friendships => Set<Friendship>();
    public DbSet<ProfileLayoutRecord> ProfileLayouts => Set<ProfileLayoutRecord>();
    public DbSet<HomePublication> HomePublications => Set<HomePublication>();
    public DbSet<AboutEntry> AboutEntries => Set<AboutEntry>();
    public DbSet<MediaAsset> MediaAssets => Set<MediaAsset>();
    public DbSet<Conversation> Conversations => Set<Conversation>();
    public DbSet<ConversationMember> ConversationMembers => Set<ConversationMember>();
    public DbSet<ChatMessage> ChatMessages => Set<ChatMessage>();
    public DbSet<ChatReaction> ChatReactions => Set<ChatReaction>();
    public DbSet<AppSetting> AppSettings => Set<AppSetting>();
    public DbSet<LuckyWheelDoc> LuckyWheels => Set<LuckyWheelDoc>();
    public DbSet<FamilyWheelCfg> FamilyWheelCfgs => Set<FamilyWheelCfg>();
    public DbSet<PasswordResetRequest> PasswordResetRequests => Set<PasswordResetRequest>();
    public DbSet<PasswordResetEvent> PasswordResetEvents => Set<PasswordResetEvent>();
    public DbSet<UserConsent> UserConsents => Set<UserConsent>();
    public DbSet<WheelSpinRec> WheelSpins => Set<WheelSpinRec>();
    public DbSet<WheelExtraSpinRec> WheelExtraSpins => Set<WheelExtraSpinRec>();
    public DbSet<PrizeRedemptionRec> PrizeRedemptions => Set<PrizeRedemptionRec>();
    public DbSet<ContentItem> ContentItems => Set<ContentItem>();
    public DbSet<ContentSetting> ContentSettings => Set<ContentSetting>();
    public DbSet<ContentAuditRec> ContentAudits => Set<ContentAuditRec>();
    public DbSet<TourProgressRec> TourProgress => Set<TourProgressRec>();
    public DbSet<HotEventRec> HotEvents => Set<HotEventRec>();
    public DbSet<HotSentRec> HotSent => Set<HotSentRec>();
    public DbSet<WheelAuditRec> WheelAudits => Set<WheelAuditRec>();
    public DbSet<BibleBook> BibleBooks => Set<BibleBook>();
    public DbSet<BibleChapter> BibleChapters => Set<BibleChapter>();
    public DbSet<BibleVerse> BibleVerses => Set<BibleVerse>();
    public DbSet<ReadingMark> ReadingMarks => Set<ReadingMark>();
    public DbSet<Grade> Grades => Set<Grade>();
    public DbSet<ChurchClass> ChurchClasses => Set<ChurchClass>();
    public DbSet<ClassServant> ClassServants => Set<ClassServant>();
    public DbSet<StudentClassEnrollment> StudentClassEnrollments => Set<StudentClassEnrollment>();
    public DbSet<Guardian> Guardians => Set<Guardian>();
    public DbSet<Servant> Servants => Set<Servant>();
    public DbSet<Student> Students => Set<Student>();
    public DbSet<StudentGuardian> StudentGuardians => Set<StudentGuardian>();
    public DbSet<StudentPrivateInformation> StudentPrivateInfos => Set<StudentPrivateInformation>();
    public DbSet<StudentFamilyAssignment> StudentFamilyAssignments => Set<StudentFamilyAssignment>();
    public DbSet<StudentServantAssignment> StudentServantAssignments => Set<StudentServantAssignment>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        // soft delete filter on every BaseEntity
        foreach (var et in b.Model.GetEntityTypes().Where(t => typeof(BaseEntity).IsAssignableFrom(t.ClrType)))
        {
            var m = typeof(AppDbContext).GetMethod(nameof(Filter), System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Static)!.MakeGenericMethod(et.ClrType);
            m.Invoke(null, new object[] { b });
        }

        b.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
    }

    private static void Filter<T>(ModelBuilder b) where T : BaseEntity => b.Entity<T>().HasQueryFilter(x => !x.IsDeleted);

    public override int SaveChanges() { Stamp(); return base.SaveChanges(); }
    public override Task<int> SaveChangesAsync(CancellationToken ct = default) { Stamp(); return base.SaveChangesAsync(ct); }
    /// <summary>
    /// Central audit stamping: new rows get CreatedBy when the service did not set it explicitly,
    /// and modified/soft-deleted rows always get UpdatedAt plus UpdatedBy unless the service
    /// already assigned UpdatedBy itself. Anonymous/background saves (seeding, hosted workers)
    /// keep the existing CreatedBy/UpdatedBy values instead of failing on a missing user.
    /// </summary>
    private void Stamp()
    {
        Guid? actor = _currentUser is { IsAuthenticated: true } ? _currentUser.UserId : null;
        var now = DateTime.UtcNow;
        foreach (var entry in ChangeTracker.Entries<BaseEntity>())
        {
            if (entry.State == EntityState.Added)
            {
                if (actor != null && entry.Entity.CreatedBy == null) entry.Entity.CreatedBy = actor;
            }
            else if (entry.State == EntityState.Modified)
            {
                entry.Entity.UpdatedAt = now;
                if (actor != null && !entry.Property(nameof(BaseEntity.UpdatedBy)).IsModified) entry.Entity.UpdatedBy = actor;
            }
        }
    }
}
