using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.ReopenSession;

public sealed record ReopenAttendanceSessionCommand(Guid FamilyId, Guid SessionId) : ICommand<ApiResult>;
