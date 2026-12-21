using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using System.ComponentModel.DataAnnotations;
using System.Text.Json;

namespace Saleeb.Application.Features;


public sealed record HomeConfigDto(Guid FamilyId, string Status, JsonElement Sections, DateTime? PublishedAt, DateTime UpdatedAt);

public sealed record HomeWrite([Required] JsonElement Sections);

public sealed record HomeHistoryDto(Guid Id, DateTime PublishedAt, Guid PublishedBy, JsonElement? Sections = null);
public sealed record HomePublishWrite(DateTime? At);
public sealed record HomeReviewWrite([Required] string Decision, [StringLength(1000)] string? Comment);
public sealed record HomeNoteDto(string ById, DateTime At, string Decision, string Text);
public sealed record HomeWorkflowDto(string Status, int Step, string? SubmittedBy, List<HomeNoteDto> Notes, DateTime? ScheduledAt);
public sealed record HomeRefOptionDto(string Id, string Label, string Subtitle);
public sealed record HomeResolvedDto(string Title, string Subtitle, string? Image, string? Route);

public sealed record StudentHomeDto(JsonElement Sections, int Balance, int PointsTotal, int ActiveChallenges, int ActiveCompetitions, int UnreadNotifications, List<EventDto> UpcomingEvents, DateTime? NextSessionAt = null, string? NextSessionTitle = null, string? NextSessionTitleEn = null);


public sealed record AboutDto(Guid Id, string Key, string TitleAr, string TitleEn, string ValueAr, string ValueEn, int Order);

public sealed record AboutWrite([Required, StringLength(100)] string Key, [StringLength(300)] string? TitleAr, [StringLength(300)] string? TitleEn, [StringLength(4000)] string? ValueAr, [StringLength(4000)] string? ValueEn, int Order = 0);


public sealed record MediaDto(Guid Id, string Url, string FileName, string ContentType, long Size, string Kind);


public sealed record DashboardSessionDto(Guid Id, string Title, string GroupName, DateTime ScheduledAt, string Status, int Present, int Absent);

public sealed record DashboardCountDto(string Name, int Count);

public sealed record DashboardPersonDto(Guid Id, string Name, string? Avatar, string Subtitle);

public sealed record DashboardDto(int Students, int ActiveStudents, int Servants, int Groups, int Sessions30d, double AttendanceRate30d, int PointsAwarded30d, int PendingReviews, int PendingOrders, int UpcomingEvents, int OpenReports,
    int PointsTotal = 0, List<DashboardSessionDto>? RecentSessions = null, List<DashboardSessionDto>? UpcomingSessions = null, List<DashboardCountDto>? StudentsByStage = null, List<DashboardCountDto>? TopStudents = null, List<DashboardPersonDto>? RecentStudents = null);

public sealed record ContentPolicyDto(bool Required, List<string> Chain);
public sealed record ContentAuditDto(string Kind, string ContentId, string ActorId, string Action, string? From, string? To, string Detail, DateTime At);
