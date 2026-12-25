using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSessions;

public sealed class GetSessionsHandler(IAttendanceDbContext db, IAccessService access, AttendanceSupport support)
    : IQueryHandler<GetSessionsQuery, PagedResult<SessionDto>>
{
    public async Task<PagedResult<SessionDto>> Handle(GetSessionsQuery request, CancellationToken ct)
    {
        var groupIds = await access.GroupIdsInScopeAsync(request.FamilyId, ct);
        var query = db.AttendanceSessions.Where(s => s.FamilyId == request.FamilyId && groupIds.Contains(s.GroupId));
        if (request.GroupId.HasValue) query = query.Where(s => s.GroupId == request.GroupId);
        if (!string.IsNullOrWhiteSpace(request.Status)) query = query.Where(s => s.Status == request.Status);
        if (request.From.HasValue) query = query.Where(s => s.ScheduledAt >= request.From);
        if (request.To.HasValue) query = query.Where(s => s.ScheduledAt < request.To);
        if (!string.IsNullOrWhiteSpace(request.Page.Q)) query = query.Where(s => EF.Functions.Like(s.Title, Text.Like(request.Page.Q!), "\\"));
        var sort = new Dictionary<string, Expression<Func<AttendanceSession, object?>>>
        {
            ["scheduledAt"] = s => s.ScheduledAt,
            ["title"] = s => s.Title,
        };
        query = query.OrderByKey(request.Page, sort, "scheduledAt", true);
        return await query.ToPagedAsync(request.Page, support.SessionProjection(), ct);
    }
}
