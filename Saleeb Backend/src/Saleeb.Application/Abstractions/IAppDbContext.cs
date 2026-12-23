using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Infrastructure;

namespace Saleeb.Application.Abstractions;

/// <summary>The data the application layer works with. Implemented by the EF Core context in Infrastructure; controllers and services never see the provider.</summary>
public interface IAppDbContext
{
    DbSet<User> Users { get; }
    DbSet<FootballTeam> FootballTeams { get; }
    DbSet<Church> Churches { get; }
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<Stage> Stages { get; }
    DbSet<StageAssignment> StageAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<RefreshToken> RefreshTokens { get; }
    DbSet<PermissionGrant> PermissionGrants { get; }
    DbSet<AuditLog> AuditLogs { get; }
    DbSet<PasswordResetRequest> PasswordResetRequests { get; }
    DbSet<PasswordResetEvent> PasswordResetEvents { get; }
    DbSet<UserConsent> UserConsents { get; }
    DbSet<AttendancePolicy> AttendancePolicies { get; }
    DbSet<AttendanceSession> AttendanceSessions { get; }
    DbSet<AttendanceRecord> AttendanceRecords { get; }
    DbSet<PointsTransaction> PointsTransactions { get; }
    DbSet<GamiCategory> GamiCategories { get; }
    DbSet<Competition> Competitions { get; }
    DbSet<Challenge> Challenges { get; }
    DbSet<ChallengeSubmission> ChallengeSubmissions { get; }
    DbSet<Achievement> Achievements { get; }
    DbSet<StudentAchievement> StudentAchievements { get; }
    DbSet<LegacyChallengeProgress> LegacyChallengeProgresses { get; }
    DbSet<LegacySpin> LegacySpins { get; }
    DbSet<ShopCategory> ShopCategories { get; }
    DbSet<ShopProduct> ShopProducts { get; }
    DbSet<ShopOffer> ShopOffers { get; }
    DbSet<ShopOrder> ShopOrders { get; }
    DbSet<CurrencyTransaction> CurrencyTransactions { get; }
    DbSet<Post> Posts { get; }
    DbSet<PostComment> PostComments { get; }
    DbSet<PostReaction> PostReactions { get; }
    DbSet<ContentReport> ContentReports { get; }
    DbSet<StudentPublishGrant> StudentPublishGrants { get; }
    DbSet<CommentCategory> CommentCategories { get; }
    DbSet<CommentTemplate> CommentTemplates { get; }
    DbSet<ContentSave> ContentSaves { get; }
    DbSet<ContentShare> ContentShares { get; }
    DbSet<CommentLike> CommentLikes { get; }
    DbSet<GamiTarget> GamiTargets { get; }
    DbSet<GamiExtra> GamiExtras { get; }
    DbSet<CompetitionEntry> CompetitionEntries { get; }
    DbSet<UserBlock> UserBlocks { get; }
    DbSet<FamilyEvent> Events { get; }
    DbSet<EventRegistration> EventRegistrations { get; }
    DbSet<Notification> Notifications { get; }
    DbSet<DeviceToken> DeviceTokens { get; }
    DbSet<PushOutboxMessage> PushOutboxMessages { get; }
    DbSet<BackgroundTaskLease> BackgroundTaskLeases { get; }
    DbSet<HomeConfig> HomeConfigs { get; }
    DbSet<Friendship> Friendships { get; }
    DbSet<ProfileLayoutRecord> ProfileLayouts { get; }
    DbSet<HomePublication> HomePublications { get; }
    DbSet<AboutEntry> AboutEntries { get; }
    DbSet<MediaAsset> MediaAssets { get; }
    DbSet<Conversation> Conversations { get; }
    DbSet<ConversationMember> ConversationMembers { get; }
    DbSet<ChatMessage> ChatMessages { get; }
    DbSet<ChatReaction> ChatReactions { get; }
    DbSet<AppSetting> AppSettings { get; }
    DbSet<LuckyWheelDoc> LuckyWheels { get; }
    DbSet<FamilyWheelCfg> FamilyWheelCfgs { get; }
    DbSet<WheelSpinRec> WheelSpins { get; }
    DbSet<WheelExtraSpinRec> WheelExtraSpins { get; }
    DbSet<PrizeRedemptionRec> PrizeRedemptions { get; }
    DbSet<WheelAuditRec> WheelAudits { get; }
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
    DbSet<ContentItem> ContentItems { get; }
    DbSet<ContentSetting> ContentSettings { get; }
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<TourProgressRec> TourProgress { get; }
    DbSet<HotEventRec> HotEvents { get; }
    DbSet<HotSentRec> HotSent { get; }
    // merged from Backend 2: Scripture
    DbSet<BibleBook> BibleBooks { get; }
    DbSet<BibleChapter> BibleChapters { get; }
    DbSet<BibleVerse> BibleVerses { get; }
    DbSet<ReadingMark> ReadingMarks { get; }
    // merged from Backend 2: Church Management
    DbSet<Grade> Grades { get; }
    DbSet<ChurchClass> ChurchClasses { get; }
    DbSet<ClassServant> ClassServants { get; }
    DbSet<StudentClassEnrollment> StudentClassEnrollments { get; }
    DbSet<Guardian> Guardians { get; }
    DbSet<Servant> Servants { get; }
    DbSet<Student> Students { get; }
    DbSet<StudentGuardian> StudentGuardians { get; }
    DbSet<StudentPrivateInformation> StudentPrivateInfos { get; }
    DbSet<StudentFamilyAssignment> StudentFamilyAssignments { get; }
    DbSet<StudentServantAssignment> StudentServantAssignments { get; }
}
