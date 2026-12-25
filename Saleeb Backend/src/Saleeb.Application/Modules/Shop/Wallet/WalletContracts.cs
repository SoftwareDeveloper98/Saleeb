using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop.Wallet;

public sealed record GetShopWalletQuery(Guid FamilyId) : IQuery<WalletDto>;
public sealed record GetShopWalletTransactionsQuery(Guid FamilyId, PageQuery Page) : IQuery<PagedResult<WalletTxDto>>;
public sealed record DistributeShopCurrencyCommand(Guid FamilyId, DistributeRequest Request) : ICommand<ApiResult>;
public sealed record GetShopCurrencyLedgerQuery(Guid FamilyId, Guid? StudentId, Guid? IssuerId, string? Type, DateTime? From, DateTime? To) : IQuery<List<LedgerTxDto>>;
public sealed record ReverseShopCurrencyCommand(Guid FamilyId, Guid TxId, ReverseRequest Request) : ICommand<LedgerTxDto>;
