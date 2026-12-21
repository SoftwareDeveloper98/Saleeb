using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record CategoryDto(Guid Id, string NameAr, string NameEn, string? Icon);

public sealed record CategoryWrite([Required, StringLength(200)] string NameAr, [Required, StringLength(200)] string NameEn, [StringLength(100)] string? Icon);

public sealed record CompetitionDto(Guid Id, Guid FamilyId, Guid? GroupId, string Scope, string Title, string? Description, DateTime StartsAt, DateTime EndsAt, string Status, string EffectiveStatus, int WinnerPoints, List<Guid>? GroupIds = null, System.Text.Json.JsonElement? Extra = null, DateTime? ResultsPublishedAt = null, bool? Joined = null, List<Guid>? FamilyIds = null);

public sealed record CompetitionWrite([Required, StringLength(200, MinimumLength = 2)] string Title, [StringLength(2000)] string? Description, [Required] DateTime StartsAt, [Required] DateTime EndsAt, [Required] string Scope, Guid? GroupId, [Range(0, 100000)] int WinnerPoints = 0, List<Guid>? FamilyIds = null, List<Guid>? GroupIds = null, System.Text.Json.JsonElement? Extra = null);

public sealed record ChallengeDto(Guid Id, Guid FamilyId, Guid? GroupId, Guid? CategoryId, Guid? CompetitionId, string Title, string? Description, int Points, DateTime StartsAt, DateTime EndsAt, bool RequiresReview, string Status, string EffectiveStatus, string? MySubmissionStatus, List<Guid>? GroupIds = null, List<Guid>? StudentIds = null, System.Text.Json.JsonElement? Extra = null);

public sealed record ChallengeWrite([Required, StringLength(200, MinimumLength = 2)] string Title, [StringLength(2000)] string? Description, [Range(1, 100000)] int Points, [Required] DateTime StartsAt, [Required] DateTime EndsAt, bool RequiresReview, Guid? GroupId, Guid? CategoryId, Guid? CompetitionId, List<Guid>? GroupIds = null, List<Guid>? StudentIds = null, System.Text.Json.JsonElement? Extra = null);

public sealed record SubmitRequest([StringLength(2000)] string? Text, [StringLength(500)] string? MediaUrl, [StringLength(2000)] string? TextEn = null);

public sealed record SubmissionDto(Guid Id, Guid ChallengeId, string ChallengeTitle, Guid StudentId, string StudentName, string? Text, string? MediaUrl, string Status, string? ReviewNote, DateTime CreatedAt, DateTime? ReviewedAt, int Points, string? ChallengeTitleEn = null, string? TextEn = null);

public sealed record ReviewRequest([Required] bool Approve, [StringLength(500)] string? Note);

public sealed record AwardRequest([Required] Guid StudentId, int Amount, [Required, StringLength(300, MinimumLength = 2)] string Reason, [StringLength(300)] string? ReasonEn = null);

public sealed record LedgerDto(Guid Id, Guid StudentId, int Amount, string Reason, string SourceType, DateTime CreatedAt, string? ReasonEn = null);

public sealed record BoardRow(int Rank, Guid StudentId, string Name, string? Avatar, int Points);

public sealed record BoardDto(string Period, DateTime? From, DateTime? To, List<BoardRow> Rows, BoardRow? Me);

public sealed record AchievementDto(Guid Id, string TitleAr, string TitleEn, string? Icon, int PointsThreshold, bool Earned);

public sealed record AchievementWrite([Required, StringLength(200)] string TitleAr, [Required, StringLength(200)] string TitleEn, [StringLength(100)] string? Icon, [Range(0, 1000000)] int PointsThreshold);

public sealed record OverviewDto(int WeekPoints, int MonthPoints, int TotalPoints, int? FamilyRank, int? GroupRank, List<AchievementDto> RecentAchievements, int ActiveChallenges);

public sealed record GamiStatsDto(int Competitions, int ActiveCompetitions, int Challenges, int ActiveChallenges, int Participants, int Students, int PendingReviews, int Approved, int Rejected, int PointsAwarded, int AchievementsGranted, Dictionary<string, int> ByCategory, List<BoardRow> TopStudents);

public sealed record AchievementEdit([Required, StringLength(200)] string TitleAr, [Required, StringLength(200)] string TitleEn, [StringLength(100)] string? Icon, [Range(0, 1000000)] int? PointsThreshold);

public sealed record GamiConfigDto(bool Enabled, int WeekStartDay, bool AllowResubmit, int ServantMaxPoints, bool ShopMapping, int ShopRatio, int ReminderHours);
public sealed record GamiAuditDto(Guid Id, DateTime At, Guid ActorId, string Action, string Target, string Detail);
public sealed record EarnedAchievementDto(Guid Id, string TitleAr, string TitleEn, string? Icon, DateTime EarnedAt);
public sealed record PublishResultsDto(int Awarded);
