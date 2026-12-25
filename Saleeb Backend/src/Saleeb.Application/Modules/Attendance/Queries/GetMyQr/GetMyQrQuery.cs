using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Attendance.Contracts;

namespace Saleeb.Application.Modules.Attendance.Queries.GetMyQr;

public sealed record GetMyQrQuery : IQuery<QrDto>;
