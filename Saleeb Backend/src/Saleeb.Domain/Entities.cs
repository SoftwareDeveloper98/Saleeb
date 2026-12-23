namespace Saleeb.Domain;

/// <summary>The five account roles Saleeb recognises. Stored as strings (see the Role CHECK constraint) to match the Flutter contract.</summary>
public static class Roles
{
    public const string Admin = "admin";
    public const string Secretary = "secretary";
    public const string AssistantSecretary = "assistant_secretary";
    public const string Servant = "servant";
    public const string Student = "student";
    public static readonly string[] All = [Admin, Secretary, AssistantSecretary, Servant, Student];
    public static bool IsStaff(string r) => r is Secretary or AssistantSecretary or Servant;
    /// <summary>Hierarchy rank: higher can manage lower.</summary>
    public static int Rank(string r) => r switch { Admin => 5, Secretary => 4, AssistantSecretary => 3, Servant => 2, _ => 1 };
}

/// <summary>
/// Base class for every persisted Saleeb entity: GUID v7 primary key, audit columns and soft delete.
/// <see cref="AppDbContext"/> applies the <c>!IsDeleted</c> global query filter to every subclass and
/// stamps <see cref="UpdatedAt"/> on modification; filtered unique indexes (<c>[IsDeleted] = 0</c>) keep
/// natural keys reusable after a soft delete.
/// </summary>
public abstract class BaseEntity
{
    /// <summary>Time-ordered GUID (v7): new rows append to the end of the clustered index instead of splitting random pages.</summary>
    public Guid Id { get; set; } = Guid.CreateVersion7();
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }
}

// ---------------------------------------------------------------- identity & organisation
public class User : BaseEntity
{
    public Guid? EgyptianFootballTeamId { get; set; }
    public Guid? InternationalFootballTeamId { get; set; }
    public string Role { get; set; } = Roles.Student;
    public string FullName { get; set; } = "";
    public string? DisplayName { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public string? Username { get; set; }
    public string PasswordHash { get; set; } = "";
    public bool MustChangePassword { get; set; }
    public string Status { get; set; } = "active"; // active | inactive | suspended | pending | rejected
    public string? RegistrationRejectionReason { get; set; }
    public Guid? RegistrationReviewedBy { get; set; }
    public DateTime? RegistrationReviewedAt { get; set; }
    public string? Avatar { get; set; }
    public string? PendingAvatar { get; set; }
    public DateTime? BirthDate { get; set; }
    public string? NationalId { get; set; }
    public string? Bio { get; set; }
    public string? BioEn { get; set; }
    public string? ConfessionFather { get; set; }
    public string? ConfessionFatherEn { get; set; }
    public string? ConfessionChurch { get; set; }
    public string? ConfessionChurchEn { get; set; }
    public string? GuardianName { get; set; }
    public string? FatherPhone { get; set; }
    public string? MotherPhone { get; set; }
    public string? WhatsAppPhone { get; set; }
    public string? RegistrationNotes { get; set; }
    public string? ServiceClass { get; set; }
    public string? ServiceClassYear { get; set; }
    public string? AddressBuilding { get; set; }
    public string? AddressStreet { get; set; }
    public string? AddressBranchesFrom { get; set; }
    public string? AddressLandmark { get; set; }
    public string? AddressFloor { get; set; }
    public string? AddressApartment { get; set; }
    public bool IsDeacon { get; set; }
    public bool OutsideArea { get; set; }
    public string? GuardianPhone { get; set; }
    /// <summary>JSON array of talent ids.</summary>
    public string? TalentsJson { get; set; }
    public string? LegacyCode { get; set; }
    public DateTime JoinedAt { get; set; } = DateTime.UtcNow;
    public int CredentialVersion { get; set; } = 1;
    public int FailedLogins { get; set; }
    public DateTime? LockedUntil { get; set; }
}

public class FootballTeam : BaseEntity
{
    /// <summary>egyptian or international.</summary>
    public string Category { get; set; } = "international";
    /// <summary>club or legacy national_team record.</summary>
    public string Kind { get; set; } = "club";
    public string Name { get; set; } = "";
    public string Country { get; set; } = "";
    /// <summary>API-Football team id, learned from fixture feeds; nullable for teams not seen yet.</summary>
    public int? ApiFootballTeamId { get; set; }
}

public class Church : BaseEntity { public string Name { get; set; } = ""; public string? NameEn { get; set; } public string? Code { get; set; } }

public class Family : BaseEntity
{
    public Guid? ChurchId { get; set; }
    public string Name { get; set; } = "";
    public string? NameEn { get; set; }
    public string? Tagline { get; set; }
    public string? TaglineEn { get; set; }
    public string? Description { get; set; }
    public string? DescriptionEn { get; set; }
    public string? Logo { get; set; }
    public bool Enabled { get; set; } = true;
}

public class FamilyMember : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid UserId { get; set; }
    public string RoleInFamily { get; set; } = Roles.Student;
}

public class Stage : BaseEntity { public Guid FamilyId { get; set; } public string Name { get; set; } = ""; public string? NameEn { get; set; } public int Order { get; set; } public string Status { get; set; } = "active"; /* active | inactive | archived */ }

public class Group : BaseEntity { public Guid StageId { get; set; } public Guid FamilyId { get; set; } public string Name { get; set; } = ""; public string? NameEn { get; set; } public int Order { get; set; } public string Status { get; set; } = "active"; /* active | inactive | archived */ }

/// <summary>Assistant Amin responsibility over one academic year (Stage); multiple assistants per stage are allowed.</summary>
public class StageAssignment : BaseEntity
{
    public Guid StageId { get; set; }
    public Guid UserId { get; set; }
    public DateTime From { get; set; } = DateTime.UtcNow;
    public DateTime? To { get; set; }
}

public class GroupAssignment : BaseEntity
{
    public Guid GroupId { get; set; }
    public Guid UserId { get; set; }
    public string AssignmentRole { get; set; } = "student"; // student | servant | assistant_secretary
    public bool IsLeader { get; set; }
    /// <summary>For a student row: the servant of the same group who looks after them.</summary>
    public Guid? ServantId { get; set; }
    public DateTime From { get; set; } = DateTime.UtcNow;
    public DateTime? To { get; set; }
}

public class RefreshToken : BaseEntity
{
    public Guid UserId { get; set; }
    public string TokenHash { get; set; } = "";
    public string? DeviceId { get; set; }
    public DateTime ExpiresAt { get; set; }
    public DateTime? RevokedAt { get; set; }
    public Guid? ReplacedByTokenId { get; set; }
}

public class PermissionGrant : BaseEntity
{
    public Guid UserId { get; set; }
    public string Key { get; set; } = ""; // module.action
    public bool Allow { get; set; } = true; // false = explicit deny
    public Guid? FamilyId { get; set; }
    public Guid GrantedBy { get; set; }
    public DateTime? ExpiresAt { get; set; }
}

public class AuditLog
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid? ActorId { get; set; }
    public string Action { get; set; } = "";
    public string Entity { get; set; } = "";
    public string? EntityId { get; set; }
    public string? Detail { get; set; }
    public DateTime At { get; set; } = DateTime.UtcNow;
}

// ---------------------------------------------------------------- attendance
public class AttendancePolicy : BaseEntity
{
    public Guid FamilyId { get; set; }
    public int LateAfterMinutes { get; set; } = 15;
    public int PointsForPresent { get; set; } = 10;
    public int PointsForLate { get; set; } = 5;
    public int QrValiditySeconds { get; set; } = 60;
    public bool AllowOtherClassStudents { get; set; }
}

public class AttendanceSession : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid GroupId { get; set; }
    public string Title { get; set; } = "";
    public string? TitleEn { get; set; }
    public DateTime ScheduledAt { get; set; }
    public string Status { get; set; } = "open"; // open | closed
}

public class AttendanceRecord : BaseEntity
{
    public Guid SessionId { get; set; }
    public Guid StudentId { get; set; }
    public string Status { get; set; } = "present"; // present | late | absent | excused
    public string Method { get; set; } = "manual"; // manual | qr
    public Guid? RecordedBy { get; set; }
    public DateTime RecordedAt { get; set; } = DateTime.UtcNow;
}

// ---------------------------------------------------------------- gamification
public class PointsTransaction : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    public int Amount { get; set; }
    public string Reason { get; set; } = "";
    public string? ReasonEn { get; set; }
    public string SourceType { get; set; } = "manual"; // manual | attendance | challenge | competition | achievement
    public Guid? SourceId { get; set; }
    public Guid? IssuerId { get; set; }
}

public class GamiCategory : BaseEntity { public Guid FamilyId { get; set; } public string NameAr { get; set; } = ""; public string NameEn { get; set; } = ""; public string? Icon { get; set; } }

public class Competition : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid? GroupId { get; set; }   // null = whole family; cross-family competitions do not exist
    public string Scope { get; set; } = "family"; // family | group
    public string Title { get; set; } = "";
    public string? Description { get; set; }
    public DateTime StartsAt { get; set; }
    public DateTime EndsAt { get; set; }
    public string Status { get; set; } = "draft"; // draft | active | ended | cancelled
    public int WinnerPoints { get; set; }
    public DateTime? ResultsPublishedAt { get; set; }
}

/// <summary>Extra audience of a competition/challenge: any number of groups (multi-group scope) and/or named students. When rows exist they replace the single GroupId rule.</summary>
public class GamiTarget : BaseEntity { public string Kind { get; set; } = "challenge"; public Guid TargetId { get; set; } public Guid? GroupId { get; set; } public Guid? StudentId { get; set; } }

/// <summary>The rich, app-only fields of a competition/challenge (English texts, cover, milestones, scoring, ...), kept as JSON next to the core row.</summary>
public class GamiExtra : BaseEntity { public string Kind { get; set; } = "challenge"; public Guid TargetId { get; set; } public Guid FamilyId { get; set; } public string Json { get; set; } = "{}"; }

/// <summary>A student who joined a competition (needed when it does not auto-enrol).</summary>
public class CompetitionEntry : BaseEntity { public Guid CompetitionId { get; set; } public Guid StudentId { get; set; } }

public class Challenge : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid? GroupId { get; set; }
    public Guid? CategoryId { get; set; }
    public Guid? CompetitionId { get; set; }
    public string Title { get; set; } = "";
    public string? Description { get; set; }
    public int Points { get; set; }
    public DateTime StartsAt { get; set; }
    public DateTime EndsAt { get; set; }
    public bool RequiresReview { get; set; } = true;
    public string Status { get; set; } = "draft"; // draft | active | ended | cancelled
}

public class ChallengeSubmission : BaseEntity
{
    public Guid ChallengeId { get; set; }
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    public string? Text { get; set; }
    public string? TextEn { get; set; }
    public string? MediaUrl { get; set; }
    public string Status { get; set; } = "pending"; // pending | approved | rejected | cancelled
    public Guid? ReviewedBy { get; set; }
    public string? ReviewNote { get; set; }
    public DateTime? ReviewedAt { get; set; }
    public Guid? AwardTxId { get; set; }
}

public class Achievement : BaseEntity
{
    public Guid FamilyId { get; set; }
    public string TitleAr { get; set; } = "";
    public string TitleEn { get; set; } = "";
    public string? Icon { get; set; }
    public int PointsThreshold { get; set; }
}

public class StudentAchievement : BaseEntity { public Guid FamilyId { get; set; } public Guid StudentId { get; set; } public Guid AchievementId { get; set; } public DateTime EarnedAt { get; set; } = DateTime.UtcNow; }

/// <summary>Legacy engagement API: a student joining/completing a challenge directly (no review workflow). At most one row per student and challenge.</summary>
public class LegacyChallengeProgress : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid ChallengeId { get; set; }
    public Guid StudentId { get; set; }
    public DateTime JoinedAt { get; set; } = DateTime.UtcNow;
    public DateTime? CompletedAt { get; set; }
}

/// <summary>Legacy engagement API: one daily spin per student per Cairo day (unique index enforces the limit across processes).</summary>
public class LegacySpin : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    /// <summary>Cairo calendar day, yyyy-MM-dd.</summary>
    public string DayKey { get; set; } = "";
    public int SegmentIndex { get; set; }
    public int Points { get; set; }
    public DateTime At { get; set; } = DateTime.UtcNow;
}

// ---------------------------------------------------------------- shop & wallet
public class ShopCategory : BaseEntity { public Guid FamilyId { get; set; } public string NameAr { get; set; } = ""; public string NameEn { get; set; } = ""; public int Order { get; set; } }

public class ShopProduct : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid? CategoryId { get; set; }
    public string NameAr { get; set; } = "";
    public string NameEn { get; set; } = "";
    public string? Description { get; set; }
    public string? DescriptionEn { get; set; }
    public string? Image { get; set; }
    public int Price { get; set; }
    public int Stock { get; set; }
    public string Status { get; set; } = "active"; // active | hidden | archived
    /// <summary>Optimistic-concurrency token (SQL Server rowversion): an edit based on a stale read of the stock/price fails with 409 instead of overwriting a purchase.</summary>
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();
}

public class ShopOffer : BaseEntity
{
    public Guid FamilyId { get; set; }
    /// <summary>The product of a product offer (null for a category offer).</summary>
    public Guid? ProductId { get; set; }
    /// <summary>The category of a category offer.</summary>
    public Guid? CategoryId { get; set; }
    /// <summary>Percent off (1-99); 0 when the offer sets a fixed price instead.</summary>
    public int DiscountPercent { get; set; }
    /// <summary>Fixed price for a product offer (instead of a percent).</summary>
    public int? DiscountedPrice { get; set; }
    public DateTime StartsAt { get; set; }
    public DateTime EndsAt { get; set; }
    /// <summary>True while the offer is live or scheduled (stored status active/scheduled).</summary>
    public bool Published { get; set; } = true;
    /// <summary>draft | scheduled | active | disabled | archived (expired is derived from the dates/limit).</summary>
    public string Stored { get; set; } = "active";
    public string TitleAr { get; set; } = "";
    public string TitleEn { get; set; } = "";
    public string? DescAr { get; set; }
    public string? DescEn { get; set; }
    public string? Image { get; set; }
    /// <summary>JSON array of stage (grade) ids the offer is limited to; null/empty = everybody.</summary>
    public string? GradeIdsJson { get; set; }
    public int? MaxPerUser { get; set; }
    /// <summary>Total units the offer may sell; once <see cref="Sold"/> reaches it the offer ends.</summary>
    public int? Limit { get; set; }
    public int Sold { get; set; }
    public bool ShowOnDashboard { get; set; } = true;
}

public class ShopOrder : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    public Guid ProductId { get; set; }
    public int Qty { get; set; }
    public int UnitPrice { get; set; }
    public int Total { get; set; }
    public string Status { get; set; } = "pending"; // pending | completed | refunded | cancelled
    public string IdempotencyKey { get; set; } = "";
    public string? Note { get; set; }
    public string? NoteEn { get; set; }
    /// <summary>The offer that priced this order (for per-user caps and the sold counter).</summary>
    public Guid? OfferId { get; set; }
}

public class CurrencyTransaction : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid StudentId { get; set; }
    public int Amount { get; set; }           // + earn / - spend
    public string Type { get; set; } = "distribution"; // distribution | purchase | refund | adjustment
    public Guid? RefId { get; set; }
    public Guid? IssuerId { get; set; }
    public string? Note { get; set; }
    public string? NoteEn { get; set; }
}

// ---------------------------------------------------------------- community
public class Post : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid AuthorId { get; set; }
    public string Kind { get; set; } = "text"; // text | photo | video
    public string? Text { get; set; }
    public string? TextEn { get; set; }
    public string? MediaUrl { get; set; }
    /// <summary>Reel length in seconds (optional metadata for video/photo posts).</summary>
    public int? DurationSeconds { get; set; }
    /// <summary>Reel poster frame URL (optional metadata for video/photo posts).</summary>
    public string? ThumbnailUrl { get; set; }
    public bool Pinned { get; set; }
    public string Status { get; set; } = "published"; // published | hidden
}

public class PostComment : BaseEntity { public Guid PostId { get; set; } public Guid AuthorId { get; set; } public Guid? ParentId { get; set; } public string Text { get; set; } = ""; /** Snapshot of a predefined comment (both languages) and the template it came from. */ public string? TextAr { get; set; } public string? TextEn { get; set; } public Guid? PredefinedId { get; set; } }
public class PostReaction : BaseEntity { public Guid PostId { get; set; } public Guid UserId { get; set; } public string Reaction { get; set; } = "like"; }
public class ContentReport : BaseEntity { public Guid FamilyId { get; set; } public Guid ReporterId { get; set; } public string TargetType { get; set; } = "post"; public Guid TargetId { get; set; } public string Reason { get; set; } = ""; public string? ReasonEn { get; set; } public string Status { get; set; } = "open"; public Guid? HandledBy { get; set; } public string? Resolution { get; set; } /** The author of the reported content (post/comment author, or the profile owner). */ public Guid? OwnerId { get; set; } public string? MediaUrl { get; set; } public bool Warned { get; set; } public DateTime? ReviewedAt { get; set; } }

/// <summary>A like on a comment (one per user).</summary>
public class CommentLike : BaseEntity { public Guid CommentId { get; set; } public Guid UserId { get; set; } }

/// <summary>Blocker no longer sees the blocked user's posts and comments.</summary>
public class UserBlock : BaseEntity { public Guid BlockerId { get; set; } public Guid BlockedId { get; set; } }
/// <summary>A per-student publishing switch for one kind (community | reels | profile). Allowed=false is an explicit "no" that beats a family default of yes.</summary>
public class StudentPublishGrant : BaseEntity { public Guid FamilyId { get; set; } public Guid StudentId { get; set; } public string Kind { get; set; } = "community"; public Guid GrantedBy { get; set; } public bool Allowed { get; set; } = true; }

/// <summary>A category of predefined comments students pick from (per family).</summary>
public class CommentCategory : BaseEntity
{
    public Guid FamilyId { get; set; }
    public string NameAr { get; set; } = ""; public string NameEn { get; set; } = ""; public string Emoji { get; set; } = "";
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; } = true;
    /// <summary>both | community | reels</summary>
    public string Scope { get; set; } = "both";
}

/// <summary>One predefined comment inside a category.</summary>
public class CommentTemplate : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid CategoryId { get; set; }
    public string TextAr { get; set; } = ""; public string TextEn { get; set; } = ""; public string Emoji { get; set; } = "";
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; } = true;
}

/// <summary>One share of a post or reel by a user (the counter shown on reels).</summary>
public class ContentShare : BaseEntity { public Guid FamilyId { get; set; } public Guid UserId { get; set; } public string Kind { get; set; } = "community"; public Guid ContentId { get; set; } }

/// <summary>A bookmark of a post (kind community) or reel (kind reel) by a user.</summary>
public class ContentSave : BaseEntity { public Guid FamilyId { get; set; } public Guid UserId { get; set; } public string Kind { get; set; } = "community"; public Guid ContentId { get; set; } }

// ---------------------------------------------------------------- events / notifications / content / media
public class FamilyEvent : BaseEntity
{
    public Guid FamilyId { get; set; }
    public string Title { get; set; } = "";
    public string? TitleEn { get; set; }
    public string? Description { get; set; }
    public string? DescriptionEn { get; set; }
    public string? Location { get; set; }
    public string? LocationEn { get; set; }
    public string? Image { get; set; }
    public DateTime StartsAt { get; set; }
    public DateTime? EndsAt { get; set; }
    public int? Capacity { get; set; }
    public bool Published { get; set; }
    public bool Archived { get; set; }
}
public class EventRegistration : BaseEntity { public Guid EventId { get; set; } public Guid UserId { get; set; } public bool Attended { get; set; } public DateTime? AttendedAt { get; set; } }

public class Notification : BaseEntity { public Guid UserId { get; set; } public string Title { get; set; } = ""; public string? TitleEn { get; set; } public string Body { get; set; } = ""; public string? BodyEn { get; set; } public string Type { get; set; } = "general"; public string? Link { get; set; } public string? DeduplicationKey { get; set; } public DateTime? ReadAt { get; set; } }
public class DeviceToken : BaseEntity { public Guid UserId { get; set; } public string Platform { get; set; } = "android"; public string Token { get; set; } = ""; public bool Enabled { get; set; } = true; public DateTime LastSeenAt { get; set; } = DateTime.UtcNow; }

/// <summary>
/// Durable push delivery job written in the same transaction as the inbox <see cref="Notification"/>.
/// Status: pending | processing | sent | dead. The worker retries failed provider attempts with backoff
/// and dead-letters exhausted jobs; the inbox row stays authoritative regardless of push delivery.
/// </summary>
public class PushOutboxMessage : BaseEntity
{
    public Guid? NotificationId { get; set; }
    public Guid UserId { get; set; }
    public string Title { get; set; } = "";
    public string? TitleEn { get; set; }
    public string Body { get; set; } = "";
    public string? BodyEn { get; set; }
    public string? Link { get; set; }
    public string Status { get; set; } = "pending";
    public int Attempts { get; set; }
    public DateTime NextAttemptAt { get; set; } = DateTime.UtcNow;
    public DateTime? LockedUntil { get; set; }
    public string? LockOwner { get; set; }
    public DateTime? ProcessedAt { get; set; }
    /// <summary>Last failure category (exception type or short code), never message content or recipient data.</summary>
    public string? LastError { get; set; }
}

/// <summary>A short database lease used by scheduled workers so each job runs on one replica at a time.</summary>
public class BackgroundTaskLease : BaseEntity
{
    public string Key { get; set; } = "";
    public string Owner { get; set; } = "";
    public DateTime LockedUntil { get; set; }
}

public class HomeConfig : BaseEntity
{
    public Guid FamilyId { get; set; }
    public string Status { get; set; } = "draft"; // draft | published (one live draft + one live published row per family)
    public string SectionsJson { get; set; } = "[]";
    public DateTime? PublishedAt { get; set; }
    public DateTime? ScheduledAt { get; set; }
    public Guid? PublishedBy { get; set; }
}
public class HomePublication : BaseEntity { public Guid FamilyId { get; set; } public string SectionsJson { get; set; } = "[]"; public Guid PublishedBy { get; set; } public DateTime PublishedAt { get; set; } = DateTime.UtcNow; }

public class AboutEntry : BaseEntity { public string Key { get; set; } = ""; public string TitleAr { get; set; } = ""; public string TitleEn { get; set; } = ""; public string ValueAr { get; set; } = ""; public string ValueEn { get; set; } = ""; public int Order { get; set; } }

public class MediaAsset : BaseEntity
{
    public Guid OwnerId { get; set; }
    public Guid? FamilyId { get; set; }
    public string FileName { get; set; } = "";
    public string StoredName { get; set; } = "";
    public string ContentType { get; set; } = "";
    public long Size { get; set; }
    public string Kind { get; set; } = "image"; // image | video
}


// ---------------------------------------------------------------- social / profile
/// <summary>One row per pair. Status: pending (Requester -> Receiver) | accepted | declined | cancelled.</summary>
public class Friendship : BaseEntity { public Guid RequesterId { get; set; } public Guid ReceiverId { get; set; } public string Status { get; set; } = "pending"; }

/// <summary>A family's "My Account" layout as the app serialises it. One draft and one published row per family.</summary>
public class ProfileLayoutRecord : BaseEntity { public Guid FamilyId { get; set; } public string Status { get; set; } = "draft"; public string Json { get; set; } = "{}"; public DateTime? PublishedAt { get; set; } public Guid? PublishedBy { get; set; } }


// ---------------------------------------------------------------- chat
/// <summary>Type: private (exactly two members) | group (supervised: a group with students always has staff).</summary>
public class Conversation : BaseEntity { public string Type { get; set; } = "private"; public string? Title { get; set; } public string? TitleEn { get; set; } public DateTime? LastMessageAt { get; set; } }

/// <summary>Membership + read marker: a message is "read" by a member when LastReadAt is at or after its time.</summary>
public class ConversationMember : BaseEntity { public Guid ConversationId { get; set; } public Guid UserId { get; set; } public DateTime LastReadAt { get; set; } = DateTime.UtcNow; }

public class ChatMessage : BaseEntity { public Guid ConversationId { get; set; } public Guid SenderId { get; set; } public string Text { get; set; } = ""; public string? TextEn { get; set; } public string? MediaUrl { get; set; } }

/// <summary>One reaction per user per message.</summary>
public class ChatReaction : BaseEntity { public Guid MessageId { get; set; } public Guid UserId { get; set; } public string Emoji { get; set; } = ""; }


// ---------------------------------------------------------------- lucky wheel
/// <summary>Generic key/value document (global feature switches). Json is validated by the owning service.</summary>
public class AppSetting : BaseEntity { public string Key { get; set; } = ""; public string Json { get; set; } = "{}"; }

/// <summary>One family's wheel. <c>Json</c> is the wheel definition (prizes with stock and weights, rules, style, dates); the server owns stock changes.</summary>
public class LuckyWheelDoc : BaseEntity { public Guid FamilyId { get; set; } public string Json { get; set; } = "{}"; public bool Published { get; set; } public bool Archived { get; set; } public int Version { get; set; } }

public class FamilyWheelCfg : BaseEntity { public Guid FamilyId { get; set; } public string Json { get; set; } = "{}"; }

/// <summary>A spin result. Written once by the server; only <c>Collected</c> changes later.</summary>
public class WheelSpinRec : BaseEntity
{
    public Guid WheelId { get; set; } public Guid UserId { get; set; } public Guid FamilyId { get; set; } public Guid? GradeId { get; set; }
    public string PrizeId { get; set; } = ""; public string PrizeNameAr { get; set; } = ""; public string PrizeNameEn { get; set; } = ""; public string Category { get; set; } = "none"; public int Value { get; set; }
    public DateTime At { get; set; } = DateTime.UtcNow; public bool Collected { get; set; } public string? IdemKey { get; set; } public string SpinType { get; set; } = "free";
    /// <summary>Set when the spin belongs to a Hot Campaign (then WheelId = the campaign id).</summary>
    public Guid? CampaignId { get; set; }
}

/// <summary>An extra spin bought with points. Status: granted | used.</summary>
public class WheelExtraSpinRec : BaseEntity { public Guid? CampaignId { get; set; } public Guid UserId { get; set; } public Guid FamilyId { get; set; } public Guid WheelId { get; set; } public string IdemKey { get; set; } = ""; public int Points { get; set; } public string Status { get; set; } = "granted"; public Guid? UsedBySpinId { get; set; } public DateTime At { get; set; } = DateTime.UtcNow; }

/// <summary>Hand-over of a physical/manual prize. Status: pending | approved | redeemed | rejected | expired.</summary>
public class PrizeRedemptionRec : BaseEntity
{
    public Guid SpinId { get; set; } public Guid UserId { get; set; } public Guid FamilyId { get; set; } public Guid WheelId { get; set; } public Guid? CampaignId { get; set; }
    public string PrizeId { get; set; } = ""; public string PrizeNameAr { get; set; } = ""; public string PrizeNameEn { get; set; } = "";
    public string Status { get; set; } = "pending"; public Guid? StatusBy { get; set; } public DateTime? StatusAt { get; set; } public string Note { get; set; } = ""; public DateTime? ExpiresAt { get; set; }
}

public class WheelAuditRec : BaseEntity { public Guid ActorId { get; set; } public Guid FamilyId { get; set; } public string Action { get; set; } = ""; public string Target { get; set; } = ""; public string Detail { get; set; } = ""; }

/// <summary>One family-owned piece of managed content (daily verse, in-app tour, ...). The kind-specific fields live in <see cref="Json"/>; the workflow state is in real columns.</summary>
public class ContentItem : BaseEntity
{
    public string Kind { get; set; } = ""; // dailyVerse | introduction | homeLayout
    public Guid FamilyId { get; set; }
    public string Json { get; set; } = "{}";
    public string Status { get; set; } = "draft";
    public int Step { get; set; }
    public Guid? SubmittedBy { get; set; }
    public string NotesJson { get; set; } = "[]";
    public DateTime? StartsAt { get; set; }
    public DateTime? EndsAt { get; set; }
    /// <summary>Optimistic-concurrency token (prize stock of a campaign is changed by spins).</summary>
    public int Version { get; set; }
}

/// <summary>Per-family content settings (approval policy, verse fallback, ...), one JSON document per (family, key).</summary>
public class ContentSetting : BaseEntity
{
    public Guid FamilyId { get; set; }
    public string Key { get; set; } = "";
    public string Json { get; set; } = "{}";
}

/// <summary>Who did what to which content. Ids and statuses only.</summary>
public class ContentAuditRec : BaseEntity
{
    public string Kind { get; set; } = "";
    public string ContentId { get; set; } = "";
    public Guid FamilyId { get; set; }
    public Guid ActorId { get; set; }
    public string Action { get; set; } = "";
    public string? From { get; set; }
    public string? To { get; set; }
    public string Detail { get; set; } = "";
}

/// <summary>What one user did with one in-app tour campaign of their family.</summary>
public class TourProgressRec : BaseEntity
{
    public Guid UserId { get; set; }
    public Guid FamilyId { get; set; }
    public string CampaignId { get; set; } = "";
    public int ShownCount { get; set; }
    public DateTime? LastShownAt { get; set; }
    public DateTime? CompletedAt { get; set; }
    public DateTime? SkippedAt { get; set; }
    public int Revision { get; set; }
}

/// <summary>One impression / click / visit of a Hot Campaign by a student (append-only, for analytics).</summary>
public class HotEventRec : BaseEntity { public Guid CampaignId { get; set; } public Guid UserId { get; set; } public string Event { get; set; } = ""; public DateTime At { get; set; } = DateTime.UtcNow; }

/// <summary>A campaign notification already sent for one run (so a restart never sends it twice).</summary>
public class HotSentRec : BaseEntity { public Guid CampaignId { get; set; } public string Key { get; set; } = ""; }

// ---------------------------------------------------------------- password reset requests
/// <summary>A forgotten-password request about one account. Status: pending | inReview | approved | completed | rejected | cancelled | expired.</summary>
public class PasswordResetRequest : BaseEntity
{
    public Guid TargetUserId { get; set; }
    public Guid? FamilyId { get; set; }
    public string Status { get; set; } = "pending";
    public string IdentifierType { get; set; } = "phone"; // studentId | phone | username
    public DateTime ExpiresAt { get; set; }
    public Guid? ProcessedBy { get; set; }
    public DateTime? ProcessedAt { get; set; }
    public string? Resolution { get; set; } // password_set | temporary_generated | rejected | cancelled | expired
}

/// <summary>History of a request: every state change and every note (Action = "note"). Never edited. A password is never recorded here.</summary>
public class PasswordResetEvent : BaseEntity
{
    public Guid RequestId { get; set; }
    public Guid? ActorId { get; set; }
    public string Action { get; set; } = "";
    public string? Detail { get; set; }
    public DateTime At { get; set; } = DateTime.UtcNow;
}


/// <summary>Recorded acceptance of a published legal document version (Terms, Privacy, Community Standards).</summary>
public class UserConsent : BaseEntity
{
    public Guid UserId { get; set; }
    public string DocumentKey { get; set; } = "";
    public string Version { get; set; } = "";
    public DateTime AcceptedAt { get; set; } = DateTime.UtcNow;
    public string Source { get; set; } = "registration"; // registration | settings | web
    public string? GuardianName { get; set; }
    public string? GuardianPhone { get; set; }
}
