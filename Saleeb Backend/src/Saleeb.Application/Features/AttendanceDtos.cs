using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record SessionDto(Guid Id, Guid GroupId, string ClassName, string Title, DateTime ScheduledAt, string Status, int PresentCount, int LateCount, int ExcusedCount, int TotalStudents, string? TitleEn = null, string? ClassNameEn = null);

public sealed record SessionWrite([Required] Guid GroupId, [Required, StringLength(200, MinimumLength = 2)] string Title, [Required] DateTime ScheduledAt, [StringLength(200)] string? TitleEn = null);

public sealed record RosterRow(Guid StudentId, string Name, string? Avatar, string? Status, string? Method, DateTime? RecordedAt);

public sealed record SessionDetailDto(SessionDto Session, List<RosterRow> Roster);

public sealed record MarkRequest([Required] string Status);

public sealed record ScanRequest([Required] Guid SessionId, [Required, StringLength(300)] string Token);

public sealed record ScanResultDto(Guid RecordId, Guid StudentId, string StudentName, string Status, int PointsAwarded);

public sealed record QrDto(Guid StudentId, string Payload, DateTime IssuedAt, DateTime ExpiresAt);

public sealed record PolicyDto(int LateAfterMinutes, int PointsForPresent, int PointsForLate, int QrValiditySeconds, bool AllowOtherClassStudents);

public sealed record MyAttendanceDto(Guid SessionId, string Title, DateTime ScheduledAt, string Status, string? TitleEn = null);

public sealed record AttendanceSummaryDto(int Sessions, int Records, int Present, int Late, int Absent, int Excused, double? Rate);
