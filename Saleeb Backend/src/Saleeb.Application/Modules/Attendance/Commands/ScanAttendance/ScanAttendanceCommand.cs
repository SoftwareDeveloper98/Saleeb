using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.ScanAttendance;

public sealed record ScanAttendanceCommand(ScanRequest Request) : ICommand<ScanResultDto>, ITransactional;
