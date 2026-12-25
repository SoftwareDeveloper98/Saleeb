using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetSummary;

public sealed record GetAttendanceSummaryQuery(Guid FamilyId, DateTime? From, DateTime? To) : IQuery<AttendanceSummaryDto>;
