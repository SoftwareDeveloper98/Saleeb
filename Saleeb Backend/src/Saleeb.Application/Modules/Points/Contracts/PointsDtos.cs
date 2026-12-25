using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Modules.Points.Contracts;

public sealed record AwardRequest([Required] Guid StudentId, int Amount, [Required, StringLength(300, MinimumLength = 2)] string Reason, [StringLength(300)] string? ReasonEn = null);

public sealed record LedgerDto(Guid Id, Guid StudentId, int Amount, string Reason, string SourceType, DateTime CreatedAt, string? ReasonEn = null);

public sealed record BoardRow(int Rank, Guid StudentId, string Name, string? Avatar, int Points);

public sealed record BoardDto(string Period, DateTime? From, DateTime? To, List<BoardRow> Rows, BoardRow? Me);

public sealed record AchievementDto(Guid Id, string TitleAr, string TitleEn, string? Icon, int PointsThreshold, bool Earned);

public sealed record OverviewDto(int WeekPoints, int MonthPoints, int TotalPoints, int? FamilyRank, int? GroupRank, List<AchievementDto> RecentAchievements, int ActiveChallenges);

public sealed record GamiStatsDto(int Competitions, int ActiveCompetitions, int Challenges, int ActiveChallenges, int Participants, int Students, int PendingReviews, int Approved, int Rejected, int PointsAwarded, int AchievementsGranted, Dictionary<string, int> ByCategory, List<BoardRow> TopStudents);
