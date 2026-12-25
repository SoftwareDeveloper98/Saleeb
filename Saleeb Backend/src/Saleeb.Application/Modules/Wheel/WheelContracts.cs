using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Modules.Wheel;

public sealed class WheelHistoryQuery
{
    public DateTime? From { get; set; }
    public DateTime? To { get; set; }
    public string? PrizeId { get; set; }
    public Guid? UserId { get; set; }
    public Guid? GradeId { get; set; }
    public Guid? FamilyId { get; set; }
    public Guid? WheelId { get; set; }
}

public sealed record GetWheelSettingsQuery : IQuery<System.Text.Json.Nodes.JsonObject>;
public sealed record SaveWheelSettingsCommand(System.Text.Json.Nodes.JsonObject Body) : ICommand<System.Text.Json.Nodes.JsonObject>;

public sealed record GetAllWheelsQuery : IQuery<System.Text.Json.Nodes.JsonArray>;
public sealed record GetFamilyWheelsQuery(Guid FamilyId) : IQuery<System.Text.Json.Nodes.JsonArray>;
public sealed record GetLiveWheelsQuery : IQuery<System.Text.Json.Nodes.JsonArray>;
public sealed record GetWheelStatusQuery(string WheelId) : IQuery<System.Text.Json.Nodes.JsonObject>;

public sealed record SpinWheelCommand(string WheelId, string Key) : ICommand<System.Text.Json.Nodes.JsonObject>;
public sealed record BuyWheelExtraSpinCommand(string WheelId, string Key) : ICommand<System.Text.Json.Nodes.JsonObject>;
public sealed record CollectWheelSpinCommand(Guid SpinId) : ICommand<Common.ApiResult>;

public sealed record SaveWheelCommand(Guid Id, System.Text.Json.Nodes.JsonObject Body) : ICommand<System.Text.Json.Nodes.JsonObject>;
public sealed record ArchiveWheelCommand(Guid Id, bool Archived) : ICommand<Common.ApiResult>;
public sealed record DeleteWheelCommand(Guid Id) : ICommand<Common.ApiResult>;

public sealed record GetWheelHistoryQuery(WheelHistoryQuery Filter) : IQuery<System.Text.Json.Nodes.JsonArray>;
public sealed record GetMyWheelHistoryQuery : IQuery<System.Text.Json.Nodes.JsonArray>;

public sealed record GetWheelConfigQuery(Guid FamilyId) : IQuery<System.Text.Json.Nodes.JsonObject>;
public sealed record SaveWheelConfigCommand(Guid FamilyId, System.Text.Json.Nodes.JsonObject Body) : ICommand<Common.ApiResult>;
public sealed record GetWheelRedemptionsQuery(Guid FamilyId) : IQuery<System.Text.Json.Nodes.JsonArray>;
public sealed record SetWheelRedemptionStatusCommand(Guid Id, string Status, string? Note) : ICommand<Common.ApiResult>;

public sealed record GetWheelStatsQuery(Guid FamilyId) : IQuery<System.Text.Json.Nodes.JsonObject>;
public sealed record GetWheelAuditQuery(Guid FamilyId) : IQuery<System.Text.Json.Nodes.JsonArray>;
public sealed record GetWheelPointsTransactionsQuery(Guid FamilyId) : IQuery<System.Text.Json.Nodes.JsonArray>;
