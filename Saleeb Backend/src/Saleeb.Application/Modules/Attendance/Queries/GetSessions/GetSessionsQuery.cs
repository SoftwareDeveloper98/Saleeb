using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSessions;

public sealed record GetSessionsQuery(Guid FamilyId, PageQuery Page, Guid? GroupId, string? Status, DateTime? From, DateTime? To)
    : IQuery<PagedResult<SessionDto>>;
