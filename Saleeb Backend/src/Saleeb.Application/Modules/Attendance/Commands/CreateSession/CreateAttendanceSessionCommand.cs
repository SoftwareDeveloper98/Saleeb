using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.CreateSession;

public sealed record CreateAttendanceSessionCommand(Guid FamilyId, SessionWrite Write) : ICommand<ApiResult>;
