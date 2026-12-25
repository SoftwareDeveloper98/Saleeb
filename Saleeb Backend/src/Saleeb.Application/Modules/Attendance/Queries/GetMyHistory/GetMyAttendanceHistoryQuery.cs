using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetMyHistory;

public sealed record GetMyAttendanceHistoryQuery(PageQuery Page) : IQuery<PagedResult<MyAttendanceDto>>;
