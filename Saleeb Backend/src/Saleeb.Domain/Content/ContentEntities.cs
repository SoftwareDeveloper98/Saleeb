namespace Saleeb.Domain;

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
