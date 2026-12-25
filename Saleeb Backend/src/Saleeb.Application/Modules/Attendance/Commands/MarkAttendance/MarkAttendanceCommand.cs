using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.MarkAttendance;

public sealed record MarkAttendanceCommand(Guid FamilyId, Guid SessionId, Guid StudentId, MarkRequest Request)
    : ICommand<ScanResultDto>, ITransactional;
