namespace Saleeb.Domain;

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
