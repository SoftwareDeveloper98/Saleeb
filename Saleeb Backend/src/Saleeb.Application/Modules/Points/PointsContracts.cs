using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Points.Contracts;

namespace Saleeb.Application.Modules.Points;

public sealed record AwardPointsCommand(Guid FamilyId, AwardRequest Request) : ICommand<ApiResult>;
public sealed record ReversePointsCommand(Guid FamilyId, Guid TxId, ReverseRequest Request) : ICommand<LedgerDto>;
public sealed record GetPointsLedgerQuery(Guid FamilyId, PageQuery Page, Guid? StudentId) : IQuery<PagedResult<LedgerDto>>;
public sealed record GetLeaderboardQuery(Guid FamilyId, string Period, Guid? GroupId, int Limit) : IQuery<BoardDto>;
public sealed record GetPointsOverviewQuery(Guid FamilyId) : IQuery<OverviewDto>;
public sealed record GetGamificationStatsQuery(Guid FamilyId) : IQuery<GamiStatsDto>;
