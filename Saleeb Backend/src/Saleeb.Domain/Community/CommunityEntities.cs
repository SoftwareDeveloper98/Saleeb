namespace Saleeb.Domain;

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

/// <summary>One row per pair. Status: pending (Requester -> Receiver) | accepted | declined | cancelled.</summary>
public class Friendship : BaseEntity { public Guid RequesterId { get; set; } public Guid ReceiverId { get; set; } public string Status { get; set; } = "pending"; }

/// <summary>A family's "My Account" layout as the app serialises it. One draft and one published row per family.</summary>
public class ProfileLayoutRecord : BaseEntity { public Guid FamilyId { get; set; } public string Status { get; set; } = "draft"; public string Json { get; set; } = "{}"; public DateTime? PublishedAt { get; set; } public Guid? PublishedBy { get; set; } }

/// <summary>Type: private (exactly two members) | group (supervised: a group with students always has staff).</summary>
public class Conversation : BaseEntity { public string Type { get; set; } = "private"; public string? Title { get; set; } public string? TitleEn { get; set; } public DateTime? LastMessageAt { get; set; } }

/// <summary>Membership + read marker: a message is "read" by a member when LastReadAt is at or after its time.</summary>
public class ConversationMember : BaseEntity { public Guid ConversationId { get; set; } public Guid UserId { get; set; } public DateTime LastReadAt { get; set; } = DateTime.UtcNow; }

public class ChatMessage : BaseEntity { public Guid ConversationId { get; set; } public Guid SenderId { get; set; } public string Text { get; set; } = ""; public string? TextEn { get; set; } public string? MediaUrl { get; set; } }

/// <summary>One reaction per user per message.</summary>
public class ChatReaction : BaseEntity { public Guid MessageId { get; set; } public Guid UserId { get; set; } public string Emoji { get; set; } = ""; }
