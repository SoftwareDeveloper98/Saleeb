using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop.Wallet;

public sealed class GetShopWalletHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopWalletQuery, WalletDto>
{
    public async Task<WalletDto> Handle(GetShopWalletQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var me = access.UserId;
        var q = db.CurrencyTransactions.Where(t => t.FamilyId == request.FamilyId && t.StudentId == me);
        var bal = await q.SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var earned = await q.Where(t => t.Amount > 0 && t.Type != "refund").SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var spent = -(await q.Where(t => t.Type == "purchase" || t.Type == "refund").SumAsync(t => (int?)t.Amount, ct) ?? 0);
        return new WalletDto(bal, earned, spent);
    }
}

public sealed class GetShopWalletTransactionsHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopWalletTransactionsQuery, PagedResult<WalletTxDto>>
{
    public async Task<PagedResult<WalletTxDto>> Handle(GetShopWalletTransactionsQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var me = access.UserId;
        return await db.CurrencyTransactions.Where(t => t.FamilyId == request.FamilyId && t.StudentId == me)
            .OrderByDescending(t => t.CreatedAt)
            .ToPagedAsync(request.Page, t => new WalletTxDto(t.Id, t.Amount, t.Type, t.Note, t.CreatedAt, t.NoteEn), ct);
    }
}

public sealed class DistributeShopCurrencyHandler(IShopDbContext db, IAccessService access, INotifier notify, IWallet wallet)
    : ICommandHandler<DistributeShopCurrencyCommand, ApiResult>
{
    public async Task<ApiResult> Handle(DistributeShopCurrencyCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        await access.RequirePermissionAsync("shop.currency_distribute", command.FamilyId, ct);
        var r = command.Request;
        await access.EnsureStudentAsync(r.StudentId, command.FamilyId, ct);
        var t = await wallet.RecordCurrencyAsync(command.FamilyId, r.StudentId, r.Amount, "distribution", null, access.UserId, r.Note, r.NoteEn, access.UserId, false, ct);
        await db.SaveChangesAsync(ct);
        await notify.SendAsync(r.StudentId, $"+{r.Amount}", r.Note ?? "Currency received", "wallet", ct, null, $"+{r.Amount}", r.NoteEn ?? r.Note ?? "Currency received");
        return ApiResult.Created("", new WalletTxDto(t.Id, t.Amount, t.Type, t.Note, t.CreatedAt, t.NoteEn));
    }
}

public sealed class GetShopCurrencyLedgerHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopCurrencyLedgerQuery, List<LedgerTxDto>>
{
    public async Task<List<LedgerTxDto>> Handle(GetShopCurrencyLedgerQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.currency_view_transactions", request.FamilyId, ct);
        var ids = await access.StudentIdsInScopeAsync(request.FamilyId, ct);
        var q = db.CurrencyTransactions.Where(t => t.FamilyId == request.FamilyId && ids.Contains(t.StudentId));
        if (request.StudentId != null) q = q.Where(t => t.StudentId == request.StudentId);
        if (request.IssuerId != null) q = q.Where(t => t.IssuerId == request.IssuerId);
        if (!string.IsNullOrWhiteSpace(request.Type)) q = q.Where(t => t.Type == request.Type);
        if (request.From != null) q = q.Where(t => t.CreatedAt >= request.From);
        if (request.To != null) q = q.Where(t => t.CreatedAt <= request.To);
        var rows = await q.OrderByDescending(t => t.CreatedAt).Take(500).Select(t => new { t.Id, t.StudentId, t.Amount, t.Type, t.Note, t.NoteEn, t.RefId, t.IssuerId, t.CreatedAt }).ToListAsync(ct);
        var uids = rows.Select(r => r.StudentId).Concat(rows.Where(r => r.IssuerId != null).Select(r => r.IssuerId!.Value)).Distinct().ToList();
        var users = await db.Users.Where(u => uids.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Role }).ToDictionaryAsync(u => u.Id, ct);
        return rows.Select(r => new LedgerTxDto(r.Id, r.StudentId, users.TryGetValue(r.StudentId, out var su) ? su.Name : "", r.Amount, r.Type, r.Note, r.RefId, r.IssuerId, r.IssuerId != null && users.TryGetValue(r.IssuerId.Value, out var iu) ? iu.Role : null, r.CreatedAt, r.NoteEn)).ToList();
    }
}

public sealed class ReverseShopCurrencyHandler(IShopDbContext db, IAccessService access, IWallet wallet)
    : ICommandHandler<ReverseShopCurrencyCommand, LedgerTxDto>
{
    public async Task<LedgerTxDto> Handle(ReverseShopCurrencyCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        await access.RequirePermissionAsync("shop.currency_distribute", command.FamilyId, ct);
        var o = await db.CurrencyTransactions.FirstOrDefaultAsync(t => t.Id == command.TxId && t.FamilyId == command.FamilyId, ct) ?? throw ApiException.NotFound("Transaction");
        await access.EnsureStudentAsync(o.StudentId, command.FamilyId, ct);
        if (o.Type is "purchase" or "refund" or "reversal") throw ApiException.Validation("txId", "shop.err.notReversible");
        if (await db.CurrencyTransactions.AnyAsync(t => t.RefId == o.Id && t.Type == "reversal", ct)) throw ApiException.Conflict("Already reversed.", "already_reversed");
        var r = command.Request;
        var t2 = await wallet.RecordCurrencyAsync(command.FamilyId, o.StudentId, -o.Amount, "reversal", o.Id, access.UserId, r.Reason, r.ReasonEn, access.UserId, false, ct);
        await db.SaveChangesAsync(ct);
        var name = await db.Users.Where(u => u.Id == o.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefaultAsync(ct) ?? "";
        return new LedgerTxDto(t2.Id, t2.StudentId, name, t2.Amount, t2.Type, t2.Note, t2.RefId, t2.IssuerId, access.Role, t2.CreatedAt, t2.NoteEn);
    }
}
