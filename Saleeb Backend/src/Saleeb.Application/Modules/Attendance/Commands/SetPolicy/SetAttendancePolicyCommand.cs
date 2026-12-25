using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Commands.SetPolicy;

public sealed record SetAttendancePolicyCommand(Guid FamilyId, PolicyDto Policy) : ICommand<PolicyDto>;
