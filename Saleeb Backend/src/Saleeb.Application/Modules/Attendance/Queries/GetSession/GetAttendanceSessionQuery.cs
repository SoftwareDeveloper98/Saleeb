using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSession;

public sealed record GetAttendanceSessionQuery(Guid FamilyId, Guid SessionId) : IQuery<SessionDetailDto>;
