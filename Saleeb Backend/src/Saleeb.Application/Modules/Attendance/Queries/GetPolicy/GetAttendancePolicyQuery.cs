using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetPolicy;

public sealed record GetAttendancePolicyQuery(Guid FamilyId) : IQuery<PolicyDto>;
