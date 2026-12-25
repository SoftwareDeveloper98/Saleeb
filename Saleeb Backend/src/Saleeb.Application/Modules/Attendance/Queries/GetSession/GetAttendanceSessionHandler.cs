using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSession;

public sealed class GetAttendanceSessionHandler(IAttendanceDbContext db, AttendanceSupport support, IClock clock)
    : IQueryHandler<GetAttendanceSessionQuery, SessionDetailDto>
{
    public async Task<SessionDetailDto> Handle(GetAttendanceSessionQuery request, CancellationToken ct)
    {
        var session = await support.LoadSessionForStaffAsync(request.FamilyId, request.SessionId, ct);
        var now = clock.UtcNow;
        var roster = await (from a in db.GroupAssignments
                            where a.GroupId == session.GroupId && a.AssignmentRole == "student" && (a.To == null || a.To > now)
                            join u in db.Users on a.UserId equals u.Id
                            where u.Status == "active"
                            join r in db.AttendanceRecords.Where(x => x.SessionId == request.SessionId) on u.Id equals r.StudentId into records
                            from record in records.DefaultIfEmpty()
                            orderby u.FullName
                            select new RosterRow(u.Id, u.DisplayName ?? u.FullName, u.Avatar, record == null ? null : record.Status, record == null ? null : record.Method, record == null ? null : record.RecordedAt)).ToListAsync(ct);
        var dto = await db.AttendanceSessions.Where(x => x.Id == request.SessionId).Select(support.SessionProjection()).FirstAsync(ct);
        return new SessionDetailDto(dto, roster);
    }
}
