using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence;

public class AppDbContext : DbContext, IAppDbContext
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

        b.Entity<User>(e =>
        {
            e.Property(x => x.Role).HasMaxLength(24).IsRequired();
            e.Property(x => x.FullName).HasMaxLength(200).IsRequired();
            e.Property(x => x.DisplayName).HasMaxLength(200);
            e.Property(x => x.Phone).HasMaxLength(32);
            e.Property(x => x.Email).HasMaxLength(256);
            e.Property(x => x.Username).HasMaxLength(64);
            e.Property(x => x.PasswordHash).HasMaxLength(512);
            e.Property(x => x.Status).HasMaxLength(16);
            e.Property(x => x.RegistrationRejectionReason).HasMaxLength(500);
            e.Property(x => x.Avatar).HasMaxLength(500);
            e.Property(x => x.PendingAvatar).HasMaxLength(500);
            e.Property(x => x.NationalId).HasMaxLength(32);
            e.Property(x => x.WhatsAppPhone).HasMaxLength(32);
            e.Property(x => x.RegistrationNotes).HasMaxLength(500);
            e.Property(x => x.OutsideArea).HasDefaultValue(false);
            e.Property(x => x.ServiceClass).HasMaxLength(160);
            e.Property(x => x.ServiceClassYear).HasMaxLength(80);
            e.Property(x => x.AddressBuilding).HasMaxLength(80);
            e.Property(x => x.AddressStreet).HasMaxLength(160);
            e.Property(x => x.AddressBranchesFrom).HasMaxLength(250);
            e.Property(x => x.AddressLandmark).HasMaxLength(250);
            e.Property(x => x.AddressFloor).HasMaxLength(40);
            e.Property(x => x.AddressApartment).HasMaxLength(40);
            e.Property(x => x.LegacyCode).HasMaxLength(40);
            e.HasIndex(x => x.Phone).IsUnique().HasFilter("[Phone] IS NOT NULL AND [IsDeleted] = 0");
            e.HasIndex(x => x.Email).IsUnique().HasFilter("[Email] IS NOT NULL AND [IsDeleted] = 0");
            e.HasIndex(x => x.Username).IsUnique().HasFilter("[Username] IS NOT NULL AND [IsDeleted] = 0");
            e.HasIndex(x => x.NationalId).IsUnique().HasFilter("[NationalId] IS NOT NULL AND [IsDeleted] = 0");
            e.HasIndex(x => new { x.Role, x.Status });
            e.HasIndex(x => x.LegacyCode);
            e.ToTable(t => t.HasCheckConstraint("CK_Users_Role", "[Role] IN ('admin','secretary','assistant_secretary','servant','student')"));
        });
        b.Entity<FootballTeam>(e =>
        {
            e.Property(x => x.Category).HasMaxLength(24).IsRequired();
            e.Property(x => x.Kind).HasMaxLength(24).IsRequired();
            e.Property(x => x.Name).HasMaxLength(200).IsRequired();
            e.Property(x => x.Country).HasMaxLength(120).IsRequired();
            e.HasIndex(x => x.ApiFootballTeamId).IsUnique().HasFilter("[ApiFootballTeamId] IS NOT NULL");
            e.HasIndex(x => new { x.Category, x.Name });
            e.HasIndex(x => new { x.Category, x.Country, x.Name });
        });
        b.Entity<User>(e =>
        {
            e.HasOne<FootballTeam>().WithMany().HasForeignKey(x => x.EgyptianFootballTeamId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<FootballTeam>().WithMany().HasForeignKey(x => x.InternationalFootballTeamId).OnDelete(DeleteBehavior.Restrict);
        });
        b.Entity<Church>(e => { e.Property(x => x.Name).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Code).HasMaxLength(40); });
        b.Entity<Family>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(200).IsRequired(); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Tagline).HasMaxLength(300); e.Property(x => x.TaglineEn).HasMaxLength(300); e.Property(x => x.DescriptionEn).HasMaxLength(2000); e.Property(x => x.Logo).HasMaxLength(500);
            e.HasOne<Church>().WithMany().HasForeignKey(x => x.ChurchId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => x.Name);
        });
        b.Entity<FamilyMember>(e =>
        {
            e.Property(x => x.RoleInFamily).HasMaxLength(24);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.UserId });
            e.HasIndex(x => x.UserId);
            e.HasIndex(x => new { x.FamilyId, x.RoleInFamily });
            // Single-secretary-per-family is enforced by the application services (AccountsService, OrgFamiliesService,
            // OrgAdminService); a database filter would also reject historical/assistant secretary rows and test fixtures.
        });
        b.Entity<Stage>(e => { e.Property(x => x.Name).HasMaxLength(200).IsRequired(); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Status).HasMaxLength(20).HasDefaultValue("active"); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Order }); });
        b.Entity<Group>(e =>
        {
            e.Property(x => x.Status).HasMaxLength(20).HasDefaultValue("active");
            e.Property(x => x.Name).HasMaxLength(200).IsRequired();
            e.Property(x => x.NameEn).HasMaxLength(200);
            e.HasOne<Stage>().WithMany().HasForeignKey(x => x.StageId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.StageId });
        });
        b.Entity<StageAssignment>(e =>
        {
            e.HasOne<Stage>().WithMany().HasForeignKey(x => x.StageId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.StageId, x.UserId });
            e.HasIndex(x => x.UserId);
        });
        b.Entity<GroupAssignment>(e =>
        {
            e.Property(x => x.AssignmentRole).HasMaxLength(24);
            e.HasOne<Group>().WithMany().HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.GroupId, x.UserId });
            e.HasIndex(x => x.UserId);
            e.HasIndex(x => new { x.UserId, x.AssignmentRole, x.To });
        });
        b.Entity<RefreshToken>(e =>
        {
            e.Property(x => x.TokenHash).HasMaxLength(128).IsRequired(); e.Property(x => x.DeviceId).HasMaxLength(100);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            e.HasIndex(x => x.TokenHash).IsUnique();
        });
        b.Entity<PermissionGrant>(e =>
        {
            e.Property(x => x.Key).HasMaxLength(100).IsRequired();
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            e.HasIndex(x => new { x.UserId, x.Key });
        });
        b.Entity<AuditLog>(e => { e.HasKey(x => x.Id); e.Property(x => x.Action).HasMaxLength(100); e.Property(x => x.Entity).HasMaxLength(100); e.Property(x => x.EntityId).HasMaxLength(64); e.HasIndex(x => x.At); e.HasIndex(x => new { x.Entity, x.EntityId }); });

        b.Entity<AttendancePolicy>(e => { e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => x.FamilyId).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<AttendanceSession>(e =>
        {
            e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.Status).HasMaxLength(16);
            e.HasOne<Group>().WithMany().HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.ScheduledAt }); e.HasIndex(x => x.GroupId);
        });
        b.Entity<AttendanceRecord>(e =>
        {
            e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.Method).HasMaxLength(16);
            e.HasOne<AttendanceSession>().WithMany().HasForeignKey(x => x.SessionId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.SessionId, x.StudentId }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.StudentId);
            e.HasIndex(x => new { x.StudentId, x.Status });
        });

        b.Entity<PointsTransaction>(e =>
        {
            e.Property(x => x.Reason).HasMaxLength(300); e.Property(x => x.ReasonEn).HasMaxLength(300); e.Property(x => x.SourceType).HasMaxLength(24);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.StudentId, x.CreatedAt });
            e.HasIndex(x => new { x.StudentId, x.CreatedAt });
            e.HasIndex(x => new { x.FamilyId, x.CreatedAt });
            e.HasIndex(x => new { x.SourceType, x.SourceId });
            e.HasIndex(x => x.SourceId).IsUnique().HasFilter("[SourceType] = 'registration_bonus' AND [SourceId] IS NOT NULL");
        });
        b.Entity<GamiCategory>(e => { e.Property(x => x.NameAr).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); });
        b.Entity<Competition>(e =>
        {
            e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.Scope).HasMaxLength(16); e.Property(x => x.Status).HasMaxLength(16);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Group>().WithMany().HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.Status });
            e.ToTable(t => t.HasCheckConstraint("CK_Competitions_Scope", "[Scope] IN ('family','group')"));
        });
        b.Entity<Challenge>(e =>
        {
            e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.Status).HasMaxLength(16);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Group>().WithMany().HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<GamiCategory>().WithMany().HasForeignKey(x => x.CategoryId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Competition>().WithMany().HasForeignKey(x => x.CompetitionId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.Status });
        });
        b.Entity<ChallengeSubmission>(e =>
        {
            e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.MediaUrl).HasMaxLength(500);
            e.HasOne<Challenge>().WithMany().HasForeignKey(x => x.ChallengeId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.ChallengeId, x.StudentId });
            e.HasIndex(x => new { x.FamilyId, x.Status });
        });
        b.Entity<Achievement>(e => { e.Property(x => x.TitleAr).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); });
        b.Entity<StudentAchievement>(e =>
        {
            e.HasOne<Achievement>().WithMany().HasForeignKey(x => x.AchievementId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.StudentId, x.AchievementId }).IsUnique().HasFilter("[IsDeleted] = 0");
        });

        b.Entity<ShopCategory>(e => { e.Property(x => x.NameAr).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); });
        b.Entity<ShopProduct>(e =>
        {
            e.Property(x => x.NameAr).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Image).HasMaxLength(500); e.Property(x => x.Status).HasMaxLength(16);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<ShopCategory>().WithMany().HasForeignKey(x => x.CategoryId).OnDelete(DeleteBehavior.Restrict);
            e.Property(x => x.RowVersion).IsRowVersion();
            if (Database.IsSqlite()) e.Property(x => x.RowVersion).HasDefaultValueSql("(randomblob(8))");   // SQLite (tests only) has no rowversion: a random value per row; real concurrency is enforced by SQL Server
            e.HasIndex(x => new { x.FamilyId, x.Status });
            e.ToTable(t => t.HasCheckConstraint("CK_ShopProducts_Stock", "[Stock] >= 0"));
            e.ToTable(t => t.HasCheckConstraint("CK_ShopProducts_Price", "[Price] >= 0"));
        });
        b.Entity<ShopOffer>(e => { e.HasOne<ShopProduct>().WithMany().HasForeignKey(x => x.ProductId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.StartsAt, x.EndsAt }); e.Property(x => x.Stored).HasMaxLength(12); e.Property(x => x.TitleAr).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.DescAr).HasMaxLength(1000); e.Property(x => x.DescEn).HasMaxLength(1000); e.Property(x => x.Image).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.CategoryId }); e.ToTable(t => t.HasCheckConstraint("CK_ShopOffers_Discount", "[DiscountPercent] BETWEEN 0 AND 100")); });
        b.Entity<ShopOrder>(e =>
        {
            e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.IdempotencyKey).HasMaxLength(64).IsRequired(); e.Property(x => x.NoteEn).HasMaxLength(500);
            e.HasOne<ShopProduct>().WithMany().HasForeignKey(x => x.ProductId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.StudentId, x.IdempotencyKey }).IsUnique();
            e.HasIndex(x => new { x.FamilyId, x.Status, x.CreatedAt });
        });
        b.Entity<CurrencyTransaction>(e =>
        {
            e.Property(x => x.Type).HasMaxLength(16); e.Property(x => x.NoteEn).HasMaxLength(500);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.StudentId, x.CreatedAt });
        });

        b.Entity<Post>(e =>
        {
            e.Property(x => x.Kind).HasMaxLength(16); e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.MediaUrl).HasMaxLength(500); e.Property(x => x.ThumbnailUrl).HasMaxLength(500); e.Property(x => x.TextEn).HasMaxLength(4000);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.Status, x.CreatedAt });
        });
        b.Entity<PostComment>(e => { e.Property(x => x.Text).HasMaxLength(2000); e.HasOne<Post>().WithMany().HasForeignKey(x => x.PostId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.PostId, x.CreatedAt }); });
        b.Entity<PostComment>(e => { e.Property(x => x.TextAr).HasMaxLength(400); e.Property(x => x.TextEn).HasMaxLength(400); });
        b.Entity<CommentCategory>(e => { e.Property(x => x.NameAr).HasMaxLength(80); e.Property(x => x.NameEn).HasMaxLength(80); e.Property(x => x.Emoji).HasMaxLength(16); e.Property(x => x.Scope).HasMaxLength(12); e.HasIndex(x => new { x.FamilyId, x.DisplayOrder }); });
        b.Entity<CommentTemplate>(e => { e.Property(x => x.TextAr).HasMaxLength(320); e.Property(x => x.TextEn).HasMaxLength(320); e.Property(x => x.Emoji).HasMaxLength(16); e.HasOne<CommentCategory>().WithMany().HasForeignKey(x => x.CategoryId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.CategoryId, x.DisplayOrder }); });
        b.Entity<ContentReport>(e => { e.Property(x => x.MediaUrl).HasMaxLength(500); });
        b.Entity<ContentShare>(e => { e.Property(x => x.Kind).HasMaxLength(20); e.HasIndex(x => new { x.Kind, x.ContentId }); e.HasIndex(x => x.ContentId); });
        b.Entity<GamiTarget>(e => { e.Property(x => x.Kind).HasMaxLength(20); e.HasIndex(x => new { x.TargetId, x.GroupId }); e.HasIndex(x => new { x.TargetId, x.StudentId }); });
        b.Entity<GamiExtra>(e => { e.Property(x => x.Kind).HasMaxLength(20); e.HasIndex(x => new { x.TargetId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<LegacyChallengeProgress>(e => { e.HasOne<Challenge>().WithMany().HasForeignKey(x => x.ChallengeId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.ChallengeId, x.StudentId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<LegacySpin>(e => { e.Property(x => x.DayKey).HasMaxLength(16); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.StudentId, x.DayKey }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<CompetitionEntry>(e => { e.HasOne<Competition>().WithMany().HasForeignKey(x => x.CompetitionId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.CompetitionId, x.StudentId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<CommentLike>(e => { e.HasOne<PostComment>().WithMany().HasForeignKey(x => x.CommentId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.CommentId, x.UserId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<UserBlock>(e => { e.HasOne<User>().WithMany().HasForeignKey(x => x.BlockerId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.BlockedId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.BlockerId, x.BlockedId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<ContentSave>(e => { e.Property(x => x.Kind).HasMaxLength(12); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.Kind, x.ContentId }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => new { x.UserId, x.CreatedAt }); });
        b.Entity<PostReaction>(e => { e.Property(x => x.Reaction).HasMaxLength(24); e.HasOne<Post>().WithMany().HasForeignKey(x => x.PostId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.PostId, x.UserId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<ContentReport>(e => { e.Property(x => x.TargetType).HasMaxLength(16); e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.Reason).HasMaxLength(500); e.Property(x => x.ReasonEn).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.Status }); });
        b.Entity<StudentPublishGrant>(e => { e.Property(x => x.Kind).HasMaxLength(16); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.StudentId, x.Kind }); });

        b.Entity<FamilyEvent>(e => { e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.DescriptionEn).HasMaxLength(2000); e.Property(x => x.Location).HasMaxLength(300); e.Property(x => x.LocationEn).HasMaxLength(300); e.Property(x => x.Image).HasMaxLength(500); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.StartsAt }); });
        b.Entity<EventRegistration>(e => { e.HasOne<FamilyEvent>().WithMany().HasForeignKey(x => x.EventId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.EventId, x.UserId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<Notification>(e => { e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.Property(x => x.Type).HasMaxLength(32); e.Property(x => x.Link).HasMaxLength(300); e.Property(x => x.DeduplicationKey).HasMaxLength(160); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade); e.HasIndex(x => new { x.UserId, x.CreatedAt }); e.HasIndex(x => new { x.UserId, x.CreatedAt }, "IX_Notifications_UserId_CreatedAt_Unread").HasFilter("[ReadAt] IS NULL"); e.HasIndex(x => new { x.UserId, x.DeduplicationKey }).IsUnique().HasFilter("[DeduplicationKey] IS NOT NULL"); });
        b.Entity<DeviceToken>(e => { e.Property(x => x.Platform).HasMaxLength(10); e.Property(x => x.Token).HasMaxLength(512); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade); e.HasIndex(x => x.Token); });
        b.Entity<PushOutboxMessage>(e =>
        {
            e.Property(x => x.Title).HasMaxLength(200);
            e.Property(x => x.TitleEn).HasMaxLength(200);
            e.Property(x => x.Link).HasMaxLength(300);
            e.Property(x => x.Status).HasMaxLength(16).HasDefaultValue("pending");
            e.Property(x => x.LockOwner).HasMaxLength(64);
            e.Property(x => x.LastError).HasMaxLength(64);
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            e.HasIndex(x => new { x.Status, x.NextAttemptAt });
            e.HasIndex(x => x.UserId);
        });
        b.Entity<BackgroundTaskLease>(e =>
        {
            e.Property(x => x.Key).HasMaxLength(100).IsRequired();
            e.Property(x => x.Owner).HasMaxLength(64);
            e.HasIndex(x => x.Key).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<HomeConfig>(e => { e.Property(x => x.Status).HasMaxLength(16); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Status }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<Friendship>(e => { e.Property(x => x.Status).HasMaxLength(16); e.HasOne<User>().WithMany().HasForeignKey(x => x.RequesterId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.ReceiverId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.RequesterId, x.ReceiverId }); e.HasIndex(x => new { x.ReceiverId, x.Status }); });
        b.Entity<ProfileLayoutRecord>(e => { e.Property(x => x.Status).HasMaxLength(16); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Status }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<User>(e => { e.Property(x => x.Bio).HasMaxLength(500); e.Property(x => x.BioEn).HasMaxLength(500); e.Property(x => x.ConfessionFather).HasMaxLength(200); e.Property(x => x.ConfessionFatherEn).HasMaxLength(200); e.Property(x => x.ConfessionChurch).HasMaxLength(200); e.Property(x => x.ConfessionChurchEn).HasMaxLength(200); e.Property(x => x.TalentsJson).HasMaxLength(2000); });
        b.Entity<HomePublication>(e => { e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.PublishedAt }); });
        b.Entity<AboutEntry>(e => { e.Property(x => x.Key).HasMaxLength(100); e.HasIndex(x => x.Key).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<MediaAsset>(e => { e.Property(x => x.FileName).HasMaxLength(260); e.Property(x => x.StoredName).HasMaxLength(100); e.Property(x => x.ContentType).HasMaxLength(100); e.Property(x => x.Kind).HasMaxLength(10); e.HasIndex(x => x.OwnerId); });
        b.Entity<Conversation>(e => { e.Property(x => x.Type).HasMaxLength(10); e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.HasIndex(x => x.LastMessageAt); });
        b.Entity<ConversationMember>(e => { e.HasOne<Conversation>().WithMany().HasForeignKey(x => x.ConversationId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.ConversationId, x.UserId }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => x.UserId); });
        b.Entity<ChatMessage>(e => { e.Property(x => x.Text).HasMaxLength(2000); e.Property(x => x.TextEn).HasMaxLength(2000); e.Property(x => x.MediaUrl).HasMaxLength(500); e.HasOne<Conversation>().WithMany().HasForeignKey(x => x.ConversationId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.SenderId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.ConversationId, x.CreatedAt }); });
        b.Entity<ChatReaction>(e => { e.Property(x => x.Emoji).HasMaxLength(16); e.HasOne<ChatMessage>().WithMany().HasForeignKey(x => x.MessageId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.MessageId, x.UserId }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<AppSetting>(e => { e.Property(x => x.Key).HasMaxLength(100); e.HasIndex(x => x.Key).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<LuckyWheelDoc>(e => { e.Property(x => x.Version).IsConcurrencyToken(); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Published }); });
        b.Entity<FamilyWheelCfg>(e => { e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => x.FamilyId).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<PasswordResetRequest>(e => { e.Property(x => x.Status).HasMaxLength(12); e.Property(x => x.IdentifierType).HasMaxLength(12); e.Property(x => x.Resolution).HasMaxLength(24); e.HasIndex(x => new { x.TargetUserId, x.Status }); e.HasIndex(x => new { x.FamilyId, x.Status }); });
        b.Entity<PasswordResetEvent>(e => { e.Property(x => x.Action).HasMaxLength(24); e.Property(x => x.Detail).HasMaxLength(1000); e.HasIndex(x => x.RequestId); });
        b.Entity<UserConsent>(e => { e.Property(x => x.DocumentKey).HasMaxLength(40); e.Property(x => x.Version).HasMaxLength(32); e.Property(x => x.Source).HasMaxLength(24); e.Property(x => x.GuardianName).HasMaxLength(200); e.Property(x => x.GuardianPhone).HasMaxLength(32); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.DocumentKey, x.Version }); e.HasIndex(x => new { x.DocumentKey, x.Version }); });
        b.Entity<WheelSpinRec>(e => { e.Property(x => x.PrizeId).HasMaxLength(64); e.Property(x => x.PrizeNameAr).HasMaxLength(200); e.Property(x => x.PrizeNameEn).HasMaxLength(200); e.Property(x => x.Category).HasMaxLength(24); e.Property(x => x.SpinType).HasMaxLength(10); e.Property(x => x.IdemKey).HasMaxLength(100);
            /* WheelId points at a wheel OR a hot campaign, so there is no FK */ e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.WheelId, x.UserId, x.At }); e.HasIndex(x => new { x.FamilyId, x.At }); e.HasIndex(x => new { x.UserId, x.IdemKey }).IsUnique().HasFilter("[IsDeleted] = 0 AND [IdemKey] IS NOT NULL"); });
        b.Entity<WheelExtraSpinRec>(e => { e.Property(x => x.IdemKey).HasMaxLength(100); e.Property(x => x.Status).HasMaxLength(10); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.IdemKey }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => new { x.UserId, x.WheelId, x.Status }); });
        b.Entity<PrizeRedemptionRec>(e => { e.Property(x => x.PrizeId).HasMaxLength(64); e.Property(x => x.PrizeNameAr).HasMaxLength(200); e.Property(x => x.PrizeNameEn).HasMaxLength(200); e.Property(x => x.Status).HasMaxLength(10); e.Property(x => x.Note).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.Status }); e.HasIndex(x => x.SpinId); });
        b.Entity<WheelAuditRec>(e => { e.Property(x => x.Action).HasMaxLength(60); e.Property(x => x.Target).HasMaxLength(100); e.Property(x => x.Detail).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.CreatedAt }); });
        b.Entity<ContentItem>(e => { e.Property(x => x.Version).IsConcurrencyToken(); e.Property(x => x.Kind).HasMaxLength(30); e.Property(x => x.Status).HasMaxLength(20); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Kind, x.Status }); });
        b.Entity<ContentSetting>(e => { e.Property(x => x.Key).HasMaxLength(60); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Key }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<TourProgressRec>(e => { e.Property(x => x.CampaignId).HasMaxLength(100); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.FamilyId, x.CampaignId }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => new { x.FamilyId, x.CampaignId }); });
        b.Entity<HotEventRec>(e => { e.Property(x => x.Event).HasMaxLength(20); e.HasIndex(x => new { x.CampaignId, x.Event }); });
        b.Entity<HotSentRec>(e => { e.Property(x => x.Key).HasMaxLength(160); e.HasIndex(x => new { x.CampaignId, x.Key }).IsUnique().HasFilter("[IsDeleted] = 0"); });
        b.Entity<ContentAuditRec>(e => { e.Property(x => x.Kind).HasMaxLength(30); e.Property(x => x.ContentId).HasMaxLength(64); e.Property(x => x.Action).HasMaxLength(60); e.Property(x => x.From).HasMaxLength(512); e.Property(x => x.To).HasMaxLength(512); e.Property(x => x.Detail).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.Kind, x.CreatedAt }); });

        // ---------------------------------------------------------------- scripture (merged from Backend 2)
        b.Entity<BibleBook>(e =>
        {
            e.Property(x => x.Edition).HasMaxLength(64).IsRequired();
            e.Property(x => x.Code).HasMaxLength(16).IsRequired();
            e.Property(x => x.Name).HasMaxLength(120).IsRequired();
            e.HasIndex(x => new { x.Edition, x.Code }).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<BibleChapter>(e =>
        {
            e.HasOne(x => x.Book).WithMany().HasForeignKey(x => x.BookId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.BookId, x.Number }).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<BibleVerse>(e =>
        {
            e.Property(x => x.Text).HasMaxLength(4000).IsRequired();
            e.HasOne<BibleChapter>().WithMany(c => c.Verses).HasForeignKey(x => x.ChapterId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.ChapterId, x.Number }).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<ReadingMark>(e =>
        {
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<BibleChapter>().WithMany().HasForeignKey(x => x.ChapterId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.UserId, x.ChapterId, x.Verse }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => new { x.UserId, x.MarkedAt });
        });

        // ---------------------------------------------------------------- church management (merged from Backend 2)
        // Every child table references Student/Guardian/Servant/Family/ChurchClass/User with Restrict: records are
        // soft-deleted only when unreferenced, so history rows can never be orphaned.
        b.Entity<Grade>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(100).IsRequired();
            e.HasIndex(x => x.Name).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<ChurchClass>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(100).IsRequired();
            e.Property(x => x.Description).HasMaxLength(1000);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Grade>().WithMany().HasForeignKey(x => x.GradeId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => new { x.FamilyId, x.GradeId, x.Name }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.FamilyId);
            e.HasIndex(x => x.GradeId);
        });
        b.Entity<ClassServant>(e =>
        {
            e.HasOne<ChurchClass>().WithMany().HasForeignKey(x => x.ClassId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Servant>().WithMany().HasForeignKey(x => x.ServantId).OnDelete(DeleteBehavior.Restrict);
            e.ToTable(t => t.HasCheckConstraint("CK_ClassServants_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
            e.HasIndex(x => new { x.ClassId, x.ServantId }).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
            e.HasIndex(x => new { x.ClassId, x.ServantId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.ServantId);
        });
        b.Entity<StudentClassEnrollment>(e =>
        {
            e.HasOne<ChurchClass>().WithMany().HasForeignKey(x => x.ClassId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.ToTable(t => t.HasCheckConstraint("CK_StudentClassEnrollments_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
            e.HasIndex(x => new { x.StudentId, x.ClassId }).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
            e.HasIndex(x => new { x.StudentId, x.ClassId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.ClassId);
            e.HasIndex(x => x.StudentId);
        });
        b.Entity<Guardian>(e =>
        {
            e.Property(x => x.FullName).HasMaxLength(200).IsRequired();
            e.Property(x => x.PhoneNumber).HasMaxLength(25).IsRequired();
        });
        b.Entity<Servant>(e =>
        {
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => x.UserId).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<Student>(e =>
        {
            e.Property(x => x.StudentCode).HasMaxLength(50).IsRequired();
            e.Property(x => x.FullName).HasMaxLength(200).IsRequired();
            e.Property(x => x.PhoneNumber).HasMaxLength(25).IsRequired();
            e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => x.StudentCode).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.UserId).IsUnique().HasFilter("[UserId] IS NOT NULL AND [IsDeleted] = 0");
            e.HasIndex(x => x.FullName);
        });
        b.Entity<StudentGuardian>(e =>
        {
            e.Property(x => x.Relationship).HasMaxLength(10).IsRequired();
            e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Guardian>().WithMany().HasForeignKey(x => x.GuardianId).OnDelete(DeleteBehavior.Restrict);
            e.ToTable(t => t.HasCheckConstraint("CK_StudentGuardians_Relationship", "[Relationship] IN ('Father','Mother')"));
            e.HasIndex(x => new { x.StudentId, x.Relationship }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => new { x.StudentId, x.GuardianId }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.GuardianId);
        });
        b.Entity<StudentPrivateInformation>(e =>
        {
            e.ToTable("StudentPrivateInformation");
            e.Property(x => x.Address).HasMaxLength(350);
            e.Property(x => x.ConfessionFatherName).HasMaxLength(200);
            e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasIndex(x => x.StudentId).IsUnique().HasFilter("[IsDeleted] = 0");
        });
        b.Entity<StudentFamilyAssignment>(e =>
        {
            e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
            e.ToTable(t => t.HasCheckConstraint("CK_StudentFamilyAssignments_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
            e.HasIndex(x => x.StudentId).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
            e.HasIndex(x => new { x.StudentId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.FamilyId);
        });
        b.Entity<StudentServantAssignment>(e =>
        {
            e.HasOne<Student>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<Servant>().WithMany().HasForeignKey(x => x.ServantId).OnDelete(DeleteBehavior.Restrict);
            e.ToTable(t => t.HasCheckConstraint("CK_StudentServantAssignments_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
            e.HasIndex(x => new { x.StudentId, x.ServantId }).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
            e.HasIndex(x => new { x.StudentId, x.ServantId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
            e.HasIndex(x => x.ServantId);
        });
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
