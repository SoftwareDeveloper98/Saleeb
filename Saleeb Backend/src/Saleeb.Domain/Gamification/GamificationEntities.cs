namespace Saleeb.Domain;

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
    /// <summary>Unique per ledger write so retries return the original line instead of awarding twice.</summary>
    public string IdempotencyKey { get; set; } = "";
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
