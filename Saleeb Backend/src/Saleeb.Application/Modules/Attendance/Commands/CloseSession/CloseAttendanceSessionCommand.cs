using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Attendance.Commands.CloseSession;

public sealed record CloseAttendanceSessionCommand(Guid FamilyId, Guid SessionId) : ICommand<ApiResult>;
