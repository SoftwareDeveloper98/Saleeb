using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Data;

namespace Saleeb.Application.Features;

public interface IShopWalletService
{
    Task<WalletDto> Wallet(Guid familyId, CancellationToken ct);
    Task<PagedResult<WalletTxDto>> WalletTx(Guid familyId, PageQuery p, CancellationToken ct);
    Task<ApiResult> Distribute(Guid familyId, DistributeRequest r, CancellationToken ct);
    Task<List<LedgerTxDto>> Ledger(Guid familyId, Guid? studentId, Guid? issuerId, string? type, DateTime? from, DateTime? to, CancellationToken ct);
    Task<LedgerTxDto> Reverse(Guid familyId, Guid txId, ReverseRequest r, CancellationToken ct);
}

public sealed class ShopWalletService : ServiceBase, IShopWalletService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly INotifier _notify;

    public ShopWalletService(IAppDbContext db, IAccessService a, INotifier n) { _db = db; _a = a; _notify = n; }



    public async Task<WalletDto> Wallet(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var me = _a.UserId;
        var q = _db.CurrencyTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me);
        var bal = await q.SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var earned = await q.Where(t => t.Amount > 0 && t.Type != "refund").SumAsync(t => (int?)t.Amount, ct) ?? 0;
        var spent = -(await q.Where(t => t.Type == "purchase" || t.Type == "refund").SumAsync(t => (int?)t.Amount, ct) ?? 0);
        return new WalletDto(bal, earned, spent);
    }


    public async Task<PagedResult<WalletTxDto>> WalletTx(Guid familyId, PageQuery p, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var me = _a.UserId;
        return await _db.CurrencyTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me).OrderByDescending(t => t.CreatedAt).ToPagedAsync(p, t => new WalletTxDto(t.Id, t.Amount, t.Type, t.Note, t.CreatedAt, t.NoteEn), ct);
    }


    public async Task<ApiResult> Distribute(Guid familyId, DistributeRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.currency_distribute", familyId, ct);
        await _a.EnsureStudentAsync(r.StudentId, familyId, ct);
        var t = new CurrencyTransaction { FamilyId = familyId, StudentId = r.StudentId, Amount = r.Amount, Type = "distribution", IssuerId = _a.UserId, Note = r.Note, NoteEn = r.NoteEn, CreatedBy = _a.UserId };
        _db.CurrencyTransactions.Add(t); await _db.SaveChangesAsync(ct);
        await _notify.SendAsync(r.StudentId, $"+{r.Amount}", r.Note ?? "Currency received", "wallet", ct, null, $"+{r.Amount}", r.NoteEn ?? r.Note ?? "Currency received");
        return Created("", new WalletTxDto(t.Id, t.Amount, t.Type, t.Note, t.CreatedAt, t.NoteEn));
    }


    /// <summary>The currency ledger of students in the caller's scope (shop.currency_view_transactions), newest first.</summary>
    public async Task<List<LedgerTxDto>> Ledger(Guid familyId, Guid? studentId, Guid? issuerId, string? type, DateTime? from, DateTime? to, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.currency_view_transactions", familyId, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        var q = _db.CurrencyTransactions.Where(t => t.FamilyId == familyId && ids.Contains(t.StudentId));
        if (studentId != null) q = q.Where(t => t.StudentId == studentId);
        if (issuerId != null) q = q.Where(t => t.IssuerId == issuerId);
        if (!string.IsNullOrWhiteSpace(type)) q = q.Where(t => t.Type == type);
        if (from != null) q = q.Where(t => t.CreatedAt >= from);
        if (to != null) q = q.Where(t => t.CreatedAt <= to);
        var rows = await q.OrderByDescending(t => t.CreatedAt).Take(500).Select(t => new { t.Id, t.StudentId, t.Amount, t.Type, t.Note, t.NoteEn, t.RefId, t.IssuerId, t.CreatedAt }).ToListAsync(ct);
        var uids = rows.Select(r => r.StudentId).Concat(rows.Where(r => r.IssuerId != null).Select(r => r.IssuerId!.Value)).Distinct().ToList();
        var users = await _db.Users.Where(u => uids.Contains(u.Id)).Select(u => new { u.Id, Name = u.DisplayName ?? u.FullName, u.Role }).ToDictionaryAsync(u => u.Id, ct);
        return rows.Select(r => new LedgerTxDto(r.Id, r.StudentId, users.TryGetValue(r.StudentId, out var su) ? su.Name : "", r.Amount, r.Type, r.Note, r.RefId, r.IssuerId, r.IssuerId != null && users.TryGetValue(r.IssuerId.Value, out var iu) ? iu.Role : null, r.CreatedAt, r.NoteEn)).ToList();
    }

    /// <summary>A correction is a NEW opposite line (type reversal, RefId = the original); the original is never edited and can be reversed once. Purchases and refunds are corrected through the order, not here.</summary>
    public async Task<LedgerTxDto> Reverse(Guid familyId, Guid txId, ReverseRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.currency_distribute", familyId, ct);
        var o = await _db.CurrencyTransactions.FirstOrDefaultAsync(t => t.Id == txId && t.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Transaction");
        await _a.EnsureStudentAsync(o.StudentId, familyId, ct);
        if (o.Type is "purchase" or "refund" or "reversal") throw ApiException.Validation("txId", "shop.err.notReversible");
        if (await _db.CurrencyTransactions.AnyAsync(t => t.RefId == o.Id && t.Type == "reversal", ct)) throw ApiException.Conflict("Already reversed.", "already_reversed");
        var t2 = new CurrencyTransaction { FamilyId = familyId, StudentId = o.StudentId, Amount = -o.Amount, Type = "reversal", RefId = o.Id, IssuerId = _a.UserId, Note = r.Reason, NoteEn = r.ReasonEn, CreatedBy = _a.UserId };
        _db.CurrencyTransactions.Add(t2); await _db.SaveChangesAsync(ct);
        var name = await _db.Users.Where(u => u.Id == o.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefaultAsync(ct) ?? "";
        return new LedgerTxDto(t2.Id, t2.StudentId, name, t2.Amount, t2.Type, t2.Note, t2.RefId, t2.IssuerId, _a.Role, t2.CreatedAt, t2.NoteEn);
    }
}
