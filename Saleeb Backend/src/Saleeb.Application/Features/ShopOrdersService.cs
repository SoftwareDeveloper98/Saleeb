using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Data;

namespace Saleeb.Application.Features;

public interface IShopOrdersService
{
    Task<ApiResult> Purchase(Guid familyId, PurchaseRequest r, string? key, CancellationToken ct);
    Task<PagedResult<OrderDto>> Orders(Guid familyId, PageQuery p, string? status, CancellationToken ct);
    Task<OrderDto> SetOrderStatus(Guid familyId, Guid orderId, OrderStatusRequest r, CancellationToken ct);
    Task<ShopStatsDto> Stats(Guid familyId, CancellationToken ct);
    Task<OrderDto> CancelMine(Guid familyId, Guid orderId, CancellationToken ct);
}

public sealed class ShopOrdersService : ServiceBase, IShopOrdersService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly INotifier _notify;
    private readonly IClock _clock;

    public ShopOrdersService(IAppDbContext db, IAccessService a, INotifier n, IClock c) { _db = db; _a = a; _notify = n; _clock = c; }



    public async Task<ApiResult> Purchase(Guid familyId, PurchaseRequest r, string? key, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students can purchase.");
        if (string.IsNullOrWhiteSpace(key) || key.Length > 64) throw ApiException.Validation("Idempotency-Key", "Header Idempotency-Key is required (max 64 characters).");
        var me = s.UserId;
        var existing = await _db.ShopOrders.FirstOrDefaultAsync(o => o.StudentId == me && o.IdempotencyKey == key, ct);
        if (existing != null)
        {
            if (existing.ProductId != r.ProductId || existing.Qty != r.Qty) throw ApiException.Conflict("This Idempotency-Key was used for a different request.", "idempotency_mismatch");
            return Ok(await ReceiptAsync(existing, ct));
        }
        var strategy = _db.Database.CreateExecutionStrategy();
        ShopOrder? order = null;
        await strategy.ExecuteAsync(async () =>
        {
            _db.ChangeTracker.Clear();
            await using var tx = await _db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
            var product = await _db.ShopProducts.FirstOrDefaultAsync(x => x.Id == r.ProductId && x.FamilyId == familyId && x.Status == "active", ct) ?? throw ApiException.NotFound("Product");
            var now = _clock.UtcNow;
            var offers = await _db.ShopOffers.Where(o => o.FamilyId == familyId && o.Published && (o.ProductId == product.Id || (o.CategoryId != null && o.CategoryId == product.CategoryId))).ToListAsync(ct);
            var grade = await (from ga in _db.GroupAssignments join g in _db.Groups on ga.GroupId equals g.Id where ga.UserId == me && ga.To == null select (Guid?)g.StageId).FirstOrDefaultAsync(ct);
            var offerIds = offers.Where(o => o.MaxPerUser != null).Select(o => o.Id).ToList();
            var bought = offerIds.Count == 0 ? new Dictionary<Guid, int>() : (await _db.ShopOrders.Where(x => x.StudentId == me && x.OfferId != null && offerIds.Contains(x.OfferId.Value) && x.Status != "cancelled" && x.Status != "rejected" && x.Status != "expired" && x.Status != "refunded").GroupBy(x => x.OfferId!.Value).Select(g => new { g.Key, N = g.Sum(x => x.Qty) }).ToListAsync(ct)).ToDictionary(x => x.Key, x => x.N);
            var (unit, offer) = OfferPricing.Best(product, offers, now, grade, r.Qty, id => bought.GetValueOrDefault(id));
            var total = checked(unit * r.Qty);
            var balance = await _db.CurrencyTransactions.Where(t => t.FamilyId == familyId && t.StudentId == me).SumAsync(t => (int?)t.Amount, ct) ?? 0;
            if (balance < total) throw ApiException.Conflict($"Insufficient balance: need {total}, have {balance}.", "insufficient_balance");
            var rows = await _db.ShopProducts.Where(x => x.Id == product.Id && x.Stock >= r.Qty).ExecuteUpdateAsync(u => u.SetProperty(x => x.Stock, x => x.Stock - r.Qty), ct);
            if (rows == 0) throw ApiException.Conflict("Not enough stock.", "out_of_stock");
            if (offer != null && offer.Limit != null)
            {
                var sold = await _db.ShopOffers.Where(x => x.Id == offer.Id && x.Sold + r.Qty <= x.Limit).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold + r.Qty), ct);
                if (sold == 0) throw ApiException.Conflict("The offer just ran out.", "offer_exhausted");
            }
            else if (offer != null) await _db.ShopOffers.Where(x => x.Id == offer.Id).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold + r.Qty), ct);
            order = new ShopOrder { FamilyId = familyId, StudentId = me, ProductId = product.Id, Qty = r.Qty, UnitPrice = unit, Total = total, IdempotencyKey = key, CreatedBy = me, OfferId = offer?.Id };
            _db.ShopOrders.Add(order);
            _db.CurrencyTransactions.Add(new CurrencyTransaction { FamilyId = familyId, StudentId = me, Amount = -total, Type = "purchase", RefId = order.Id, CreatedBy = me, Note = product.NameAr, NoteEn = product.NameEn });
            try { await _db.SaveChangesAsync(ct); }
            catch (DbUpdateException) { throw ApiException.Conflict("A request with this Idempotency-Key is already being processed.", "idempotency_conflict"); }
            await tx.CommitAsync(ct);
        });
        return StatusCode(201, await ReceiptAsync(order!, ct));
    }


    public async Task<PagedResult<OrderDto>> Orders(Guid familyId, PageQuery p, string? status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        var q = _db.ShopOrders.Where(o => o.FamilyId == familyId);
        if (s.IsStudent) { var me = s.UserId; q = q.Where(o => o.StudentId == me); }
        else { await _a.RequirePermissionAsync("shop.orders_view", familyId, ct); var ids = await _a.StudentIdsInScopeAsync(familyId, ct); q = q.Where(o => ids.Contains(o.StudentId)); }
        if (!string.IsNullOrWhiteSpace(status)) q = q.Where(o => o.Status == status);
        q = q.OrderByDescending(o => o.CreatedAt);
        return await q.ToPagedAsync(p, o => new OrderDto(o.Id, o.ProductId, _db.ShopProducts.IgnoreQueryFilters().Where(x => x.Id == o.ProductId).Select(x => x.NameEn).FirstOrDefault() ?? "", o.StudentId, _db.Users.Where(u => u.Id == o.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", o.Qty, o.UnitPrice, o.Total, o.Status, o.CreatedAt, o.Note, o.NoteEn), ct);
    }


    public async Task<OrderDto> SetOrderStatus(Guid familyId, Guid orderId, OrderStatusRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.orders_manage", familyId, ct);
        var o = await _db.ShopOrders.FirstOrDefaultAsync(x => x.Id == orderId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Order");
        await _a.EnsureStudentAsync(o.StudentId, familyId, ct);
        if (r.Status is not ("approved" or "ready" or "completed" or "rejected" or "cancelled" or "expired" or "refunded")) throw ApiException.Validation("status", "Unknown order status.");
        if (!OrderRules.CanTransition(o.Status, r.Status)) throw ApiException.Conflict($"Cannot change an order from {o.Status} to {r.Status}.", "invalid_transition");
        var strategy = _db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await _db.Database.BeginTransactionAsync(ct);
            o.Status = r.Status; o.Note = r.Note; if (r.NoteEn != null) o.NoteEn = r.NoteEn; o.UpdatedBy = _a.UserId;
            if (OrderRules.ReturnsMoneyAndStock(r.Status))
            {
                _db.CurrencyTransactions.Add(new CurrencyTransaction { FamilyId = familyId, StudentId = o.StudentId, Amount = o.Total, Type = "refund", RefId = o.Id, IssuerId = _a.UserId, Note = r.Note, NoteEn = r.NoteEn });
                await _db.ShopProducts.IgnoreQueryFilters().Where(x => x.Id == o.ProductId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Stock, x => x.Stock + o.Qty), ct);
                if (o.OfferId != null) await _db.ShopOffers.IgnoreQueryFilters().Where(x => x.Id == o.OfferId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold >= o.Qty ? x.Sold - o.Qty : 0), ct);
            }
            _db.ContentAudits.Add(new ContentAuditRec { Kind = "shop", ContentId = o.Id.ToString(), FamilyId = familyId, ActorId = _a.UserId, Action = "order.status", Detail = r.Status, CreatedBy = _a.UserId });
            await _db.SaveChangesAsync(ct); await tx.CommitAsync(ct);
        });
        await _notify.SendAsync(o.StudentId, "تحديث الطلب", $"Order {r.Status}", "order", ct, null, "Order update", $"Order {r.Status}");
        return await OrderDtoAsync(o, ct);
    }


    /// <summary>A student cancels their OWN order while it is still pending: the currency and the stock come back.</summary>
    public async Task<OrderDto> CancelMine(Guid familyId, Guid orderId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students cancel their own orders.");
        var o = await _db.ShopOrders.FirstOrDefaultAsync(x => x.Id == orderId && x.FamilyId == familyId && x.StudentId == s.UserId, ct) ?? throw ApiException.NotFound("Order");
        if (o.Status != "pending") throw ApiException.Conflict($"Cannot cancel an order that is {o.Status}.", "invalid_transition");
        var strategy = _db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await _db.Database.BeginTransactionAsync(ct);
            o.Status = "cancelled"; o.Note = "student"; o.NoteEn = "student"; o.UpdatedBy = s.UserId;
            _db.CurrencyTransactions.Add(new CurrencyTransaction { FamilyId = familyId, StudentId = o.StudentId, Amount = o.Total, Type = "refund", RefId = o.Id, IssuerId = s.UserId, Note = "cancelled by student", NoteEn = "cancelled by student", CreatedBy = s.UserId });
            await _db.ShopProducts.IgnoreQueryFilters().Where(x => x.Id == o.ProductId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Stock, x => x.Stock + o.Qty), ct);
            if (o.OfferId != null) await _db.ShopOffers.IgnoreQueryFilters().Where(x => x.Id == o.OfferId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold >= o.Qty ? x.Sold - o.Qty : 0), ct);
            await _db.SaveChangesAsync(ct); await tx.CommitAsync(ct);
        });
        return await OrderDtoAsync(o, ct);
    }


    public async Task<ShopStatsDto> Stats(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("shop.analytics_view", familyId, ct);
        var now = _clock.UtcNow;
        var prods = _db.ShopProducts.Where(p => p.FamilyId == familyId && p.Status != "archived");
        var orders = _db.ShopOrders.Where(o => o.FamilyId == familyId);
        var live = orders.Where(o => o.Status != "refunded" && o.Status != "cancelled" && o.Status != "rejected" && o.Status != "expired");
        var topP = await (from o in live join p in _db.ShopProducts.IgnoreQueryFilters() on o.ProductId equals p.Id group o by p.NameEn into g orderby g.Sum(x => x.Qty) descending select new NameCount(g.Key, g.Sum(x => x.Qty))).Take(5).ToListAsync(ct);
        var topC = await (from o in live join p in _db.ShopProducts.IgnoreQueryFilters() on o.ProductId equals p.Id join c in _db.ShopCategories on p.CategoryId equals c.Id group o by c.NameEn into g orderby g.Sum(x => x.Qty) descending select new NameCount(g.Key, g.Sum(x => x.Qty))).Take(5).ToListAsync(ct);
        return new ShopStatsDto(await prods.CountAsync(ct), await prods.CountAsync(p => p.Status == "active" && p.Stock > 0, ct), await prods.CountAsync(p => p.Stock == 0, ct),
            await _db.ShopOffers.CountAsync(o => o.FamilyId == familyId && o.Published && o.Stored == "active" && o.StartsAt <= now && now < o.EndsAt, ct), await orders.CountAsync(ct), await orders.CountAsync(o => o.Status == "pending", ct), await orders.CountAsync(o => o.Status == "completed", ct),
            await _db.CurrencyTransactions.Where(t => t.FamilyId == familyId && t.Type == "distribution").SumAsync(t => (int?)t.Amount, ct) ?? 0, await live.SumAsync(o => (int?)o.Total, ct) ?? 0, await orders.Select(o => o.StudentId).Distinct().CountAsync(ct), topP, topC);
    }



    private async Task<ReceiptDto> ReceiptAsync(ShopOrder o, CancellationToken ct)
    {
        var bal = await _db.CurrencyTransactions.Where(t => t.FamilyId == o.FamilyId && t.StudentId == o.StudentId).SumAsync(t => (int?)t.Amount, ct) ?? 0;
        return new ReceiptDto(await OrderDtoAsync(o, ct), bal);
    }



    private async Task<OrderDto> OrderDtoAsync(ShopOrder o, CancellationToken ct)
    {
        var pn = await _db.ShopProducts.IgnoreQueryFilters().Where(p => p.Id == o.ProductId).Select(p => p.NameEn).FirstOrDefaultAsync(ct) ?? "";
        var sn = await _db.Users.Where(u => u.Id == o.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefaultAsync(ct) ?? "";
        return new OrderDto(o.Id, o.ProductId, pn, o.StudentId, sn, o.Qty, o.UnitPrice, o.Total, o.Status, o.CreatedAt, o.Note, o.NoteEn);
    }
}
