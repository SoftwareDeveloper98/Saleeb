using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSummary;

public sealed class GetAttendanceSummaryHandler(IAttendanceDbContext db, IAccessService access)
    : IQueryHandler<GetAttendanceSummaryQuery, AttendanceSummaryDto>
{
    public async Task<AttendanceSummaryDto> Handle(GetAttendanceSummaryQuery request, CancellationToken ct)
    {
        var groupIds = await access.GroupIdsInScopeAsync(request.FamilyId, ct);
        var sessions = db.AttendanceSessions.Where(s => s.FamilyId == request.FamilyId && groupIds.Contains(s.GroupId));
        if (request.From.HasValue) sessions = sessions.Where(s => s.ScheduledAt >= request.From);
        if (request.To.HasValue) sessions = sessions.Where(s => s.ScheduledAt < request.To);
        var records = db.AttendanceRecords.Where(r => sessions.Any(s => s.Id == r.SessionId));
        var byStatus = await records.GroupBy(r => r.Status).Select(g => new { g.Key, Count = g.Count() }).ToListAsync(ct);
        int Count(string status) => byStatus.FirstOrDefault(x => x.Key == status)?.Count ?? 0;
        var total = byStatus.Sum(x => x.Count);
        return new AttendanceSummaryDto(
            await sessions.CountAsync(ct),
            total,
            Count(AttendanceStatuses.Present),
            Count(AttendanceStatuses.Late),
            Count(AttendanceStatuses.Absent),
            Count(AttendanceStatuses.Excused),
            total == 0 ? null : (double)(Count(AttendanceStatuses.Present) + Count(AttendanceStatuses.Late)) / total);
    }
}
