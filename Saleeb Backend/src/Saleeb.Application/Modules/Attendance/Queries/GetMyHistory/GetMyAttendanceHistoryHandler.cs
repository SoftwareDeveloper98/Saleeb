using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetMyHistory;

public sealed class GetMyAttendanceHistoryHandler(IAttendanceDbContext db, IAccessService access)
    : IQueryHandler<GetMyAttendanceHistoryQuery, PagedResult<MyAttendanceDto>>
{
    public async Task<PagedResult<MyAttendanceDto>> Handle(GetMyAttendanceHistoryQuery request, CancellationToken ct)
    {
        var studentId = access.UserId;
        var query = from record in db.AttendanceRecords
                    where record.StudentId == studentId
                    join session in db.AttendanceSessions on record.SessionId equals session.Id
                    orderby session.ScheduledAt descending
                    select new { record, session };
        return await query.ToPagedAsync(request.Page, x => new MyAttendanceDto(x.session.Id, x.session.Title, x.session.ScheduledAt, x.record.Status, x.session.TitleEn), ct);
    }
}
