namespace Saleeb.Domain;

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
