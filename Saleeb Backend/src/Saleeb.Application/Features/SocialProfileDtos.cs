using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public sealed record MyProfileDto(Guid Id, string Role, string FullName, string DisplayName, string? Phone, string? Avatar, string Bio, DateTime? BirthDate, string ConfessionFather, string ConfessionChurch, List<string> Talents,
    Guid? FamilyId, string FamilyName, string StageName, string GroupName, int FriendCount, string? BioEn = null, string? ConfessionFatherEn = null, string? ConfessionChurchEn = null, string? FamilyNameEn = null, string? StageNameEn = null, string? GroupNameEn = null, string? PendingAvatar = null);

/// <summary>Null = leave unchanged. Empty string clears. Fields the family's layout does not allow students to edit are rejected.</summary>
public sealed record MyProfileWrite([StringLength(60, MinimumLength = 3)] string? FullName, [StringLength(200)] string? DisplayName, [StringLength(500)] string? Bio, DateTime? BirthDate, [StringLength(200)] string? ConfessionFather,
    [StringLength(200)] string? ConfessionChurch, List<string>? Talents, [StringLength(500)] string? Avatar, [StringLength(500)] string? BioEn = null, [StringLength(200)] string? ConfessionFatherEn = null, [StringLength(200)] string? ConfessionChurchEn = null);

public sealed record PublicProfileDto(Guid Id, string Role, string Name, string? Avatar, string Bio, Guid? FamilyId, int FriendCount, int PostCount, string Relation, int MutualCount, bool CanChat = false, string? BioEn = null, string? PendingAvatar = null, List<string>? Talents = null);

public sealed record PendingAvatarReviewDto(Guid StudentId, string StudentName, string? CurrentAvatar, string PendingAvatar);

public sealed record AvatarRequestWrite([Required, StringLength(500, MinimumLength = 1)] string Avatar);

public sealed record AvatarReviewRequest(bool Approve);

public sealed record StudentBioWrite([Required, MaxLength(3)] List<string> PhraseIds, bool IsArabic, [Required, MaxLength(50)] List<string> Talents);


public sealed record PersonDto(Guid Id, string Name, string? Avatar, string Role);

public sealed record FriendRequestDto(PersonDto From, DateTime CreatedAt);

public sealed record FriendsOverviewDto(List<PersonDto> Friends, List<FriendRequestDto> Incoming, List<PersonDto> Sent);

public sealed record ProfileLayoutDto(Guid FamilyId, string Status, System.Text.Json.JsonElement Layout, DateTime? PublishedAt, DateTime UpdatedAt);

public sealed record ProfileLayoutWrite([Required] System.Text.Json.JsonElement Layout);
