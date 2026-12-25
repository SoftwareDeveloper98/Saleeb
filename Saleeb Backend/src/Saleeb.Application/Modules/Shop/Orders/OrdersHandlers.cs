using System.Data;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Shop.Contracts;

namespace Saleeb.Application.Modules.Shop.Orders;

internal static class ShopOrderQueries
{
    public static async Task<OrderDto> OrderDtoAsync(IShopDbContext db, ShopOrder o, CancellationToken ct)
    {
        var pn = await db.ShopProducts.IgnoreQueryFilters().Where(p => p.Id == o.ProductId).Select(p => p.NameEn).FirstOrDefaultAsync(ct) ?? "";
        var sn = await db.Users.Where(u => u.Id == o.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefaultAsync(ct) ?? "";
        return new OrderDto(o.Id, o.ProductId, pn, o.StudentId, sn, o.Qty, o.UnitPrice, o.Total, o.Status, o.CreatedAt, o.Note, o.NoteEn);
    }

    public static async Task<ReceiptDto> ReceiptAsync(IShopDbContext db, ShopOrder o, CancellationToken ct)
    {
        var bal = await db.CurrencyTransactions.Where(t => t.FamilyId == o.FamilyId && t.StudentId == o.StudentId).SumAsync(t => (int?)t.Amount, ct) ?? 0;
        return new ReceiptDto(await OrderDtoAsync(db, o, ct), bal);
    }
}

public sealed class PurchaseShopProductHandler(IShopDbContext db, IAccessService access, IClock clock, IWallet wallet)
    : ICommandHandler<PurchaseShopProductCommand, ApiResult>
{
    public async Task<ApiResult> Handle(PurchaseShopProductCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        var s = await access.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students can purchase.");
        var key = command.IdempotencyKey;
        if (string.IsNullOrWhiteSpace(key) || key.Length > 64) throw ApiException.Validation("Idempotency-Key", "Header Idempotency-Key is required (max 64 characters).");
        var me = s.UserId;
        var r = command.Request;
        var existing = await db.ShopOrders.FirstOrDefaultAsync(o => o.StudentId == me && o.IdempotencyKey == key, ct);
        if (existing != null)
        {
            if (existing.ProductId != r.ProductId || existing.Qty != r.Qty) throw ApiException.Conflict("This Idempotency-Key was used for a different request.", "idempotency_mismatch");
            return ApiResult.Ok(await ShopOrderQueries.ReceiptAsync(db, existing, ct));
        }
        var strategy = db.Database.CreateExecutionStrategy();
        ShopOrder? order = null;
        await strategy.ExecuteAsync(async () =>
        {
            db.ChangeTracker.Clear();
            await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
            var product = await db.ShopProducts.FirstOrDefaultAsync(x => x.Id == r.ProductId && x.FamilyId == command.FamilyId && x.Status == "active", ct) ?? throw ApiException.NotFound("Product");
            var now = clock.UtcNow;
            var offers = await db.ShopOffers.Where(o => o.FamilyId == command.FamilyId && o.Published && (o.ProductId == product.Id || (o.CategoryId != null && o.CategoryId == product.CategoryId))).ToListAsync(ct);
            var grade = await (from ga in db.GroupAssignments join g in db.Groups on ga.GroupId equals g.Id where ga.UserId == me && ga.To == null select (Guid?)g.StageId).FirstOrDefaultAsync(ct);
            var offerIds = offers.Where(o => o.MaxPerUser != null).Select(o => o.Id).ToList();
            var bought = offerIds.Count == 0 ? new Dictionary<Guid, int>() : (await db.ShopOrders.Where(x => x.StudentId == me && x.OfferId != null && offerIds.Contains(x.OfferId.Value) && x.Status != "cancelled" && x.Status != "rejected" && x.Status != "expired" && x.Status != "refunded").GroupBy(x => x.OfferId!.Value).Select(g => new { g.Key, N = g.Sum(x => x.Qty) }).ToListAsync(ct)).ToDictionary(x => x.Key, x => x.N);
            var (unit, offer) = OfferPricing.Best(product, offers, now, grade, r.Qty, id => bought.GetValueOrDefault(id));
            var total = checked(unit * r.Qty);
            var balance = await db.CurrencyTransactions.Where(t => t.FamilyId == command.FamilyId && t.StudentId == me).SumAsync(t => (int?)t.Amount, ct) ?? 0;
            if (balance < total) throw ApiException.Conflict($"Insufficient balance: need {total}, have {balance}.", "insufficient_balance");
            var rows = await db.ShopProducts.Where(x => x.Id == product.Id && x.Stock >= r.Qty).ExecuteUpdateAsync(u => u.SetProperty(x => x.Stock, x => x.Stock - r.Qty), ct);
            if (rows == 0) throw ApiException.Conflict("Not enough stock.", "out_of_stock");
            if (offer != null && offer.Limit != null)
            {
                var sold = await db.ShopOffers.Where(x => x.Id == offer.Id && x.Sold + r.Qty <= x.Limit).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold + r.Qty), ct);
                if (sold == 0) throw ApiException.Conflict("The offer just ran out.", "offer_exhausted");
            }
            else if (offer != null) await db.ShopOffers.Where(x => x.Id == offer.Id).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold + r.Qty), ct);
            order = new ShopOrder { FamilyId = command.FamilyId, StudentId = me, ProductId = product.Id, Qty = r.Qty, UnitPrice = unit, Total = total, IdempotencyKey = key, CreatedBy = me, OfferId = offer?.Id };
            db.ShopOrders.Add(order);
            await wallet.RecordCurrencyAsync(command.FamilyId, me, -total, "purchase", order.Id, null, product.NameAr, product.NameEn, me, false, ct);
            try { await db.SaveChangesAsync(ct); }
            catch (DbUpdateException) { throw ApiException.Conflict("A request with this Idempotency-Key is already being processed.", "idempotency_conflict"); }
            await tx.CommitAsync(ct);
        });
        return ApiResult.StatusCode(201, await ShopOrderQueries.ReceiptAsync(db, order!, ct));
    }
}

public sealed class GetShopOrdersHandler(IShopDbContext db, IAccessService access)
    : IQueryHandler<GetShopOrdersQuery, PagedResult<OrderDto>>
{
    public async Task<PagedResult<OrderDto>> Handle(GetShopOrdersQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        var s = await access.ScopeAsync(ct);
        var q = db.ShopOrders.Where(o => o.FamilyId == request.FamilyId);
        if (s.IsStudent) { var me = s.UserId; q = q.Where(o => o.StudentId == me); }
        else { await access.RequirePermissionAsync("shop.orders_view", request.FamilyId, ct); var ids = await access.StudentIdsInScopeAsync(request.FamilyId, ct); q = q.Where(o => ids.Contains(o.StudentId)); }
        if (!string.IsNullOrWhiteSpace(request.Status)) q = q.Where(o => o.Status == request.Status);
        q = q.OrderByDescending(o => o.CreatedAt);
        return await q.ToPagedAsync(request.Page, o => new OrderDto(o.Id, o.ProductId, db.ShopProducts.IgnoreQueryFilters().Where(x => x.Id == o.ProductId).Select(x => x.NameEn).FirstOrDefault() ?? "", o.StudentId, db.Users.Where(u => u.Id == o.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", o.Qty, o.UnitPrice, o.Total, o.Status, o.CreatedAt, o.Note, o.NoteEn), ct);
    }
}

public sealed class SetShopOrderStatusHandler(IShopDbContext db, IAccessService access, IClock clock, INotifier notify, IWallet wallet)
    : ICommandHandler<SetShopOrderStatusCommand, OrderDto>
{
    public async Task<OrderDto> Handle(SetShopOrderStatusCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        await access.RequirePermissionAsync("shop.orders_manage", command.FamilyId, ct);
        var o = await db.ShopOrders.AsNoTracking().FirstOrDefaultAsync(x => x.Id == command.OrderId && x.FamilyId == command.FamilyId, ct) ?? throw ApiException.NotFound("Order");
        await access.EnsureStudentAsync(o.StudentId, command.FamilyId, ct);
        var r = command.Request;
        if (r.Status is not ("approved" or "ready" or "completed" or "rejected" or "cancelled" or "expired" or "refunded")) throw ApiException.Validation("status", "Unknown order status.");
        if (!OrderRules.CanTransition(o.Status, r.Status)) throw ApiException.Conflict($"Cannot change an order from {o.Status} to {r.Status}.", "invalid_transition");
        var expected = o.Status;
        var next = r.Status;
        var actorId = access.UserId;
        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            db.ChangeTracker.Clear();
            await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
            var now = clock.UtcNow;
            var noteEn = r.NoteEn ?? o.NoteEn;
            var changed = await db.ShopOrders
                .Where(x => x.Id == command.OrderId && x.FamilyId == command.FamilyId && x.Status == expected)
                .ExecuteUpdateAsync(u => u
                    .SetProperty(x => x.Status, next)
                    .SetProperty(x => x.Note, r.Note)
                    .SetProperty(x => x.NoteEn, noteEn)
                    .SetProperty(x => x.UpdatedAt, now)
                    .SetProperty(x => x.UpdatedBy, actorId), ct);
            if (changed == 0) throw ApiException.Conflict("The order changed. Reload it.", "invalid_transition");
            var returnsMoney = OrderRules.ReturnsMoneyAndStock(next);
            if (returnsMoney)
            {
                await wallet.RecordCurrencyAsync(command.FamilyId, o.StudentId, o.Total, "refund", o.Id, actorId, r.Note, r.NoteEn, null, false, ct);
                await db.ShopProducts.IgnoreQueryFilters().Where(x => x.Id == o.ProductId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Stock, x => x.Stock + o.Qty), ct);
                if (o.OfferId != null) await db.ShopOffers.IgnoreQueryFilters().Where(x => x.Id == o.OfferId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold >= o.Qty ? x.Sold - o.Qty : 0), ct);
            }
            db.ContentAudits.Add(new ContentAuditRec { Kind = "shop", ContentId = o.Id.ToString(), FamilyId = command.FamilyId, ActorId = actorId, Action = "order.status", Detail = next, CreatedBy = actorId });
            try { await db.SaveChangesAsync(ct); }
            catch (DbUpdateException ex) when (returnsMoney && PersistenceErrors.IsUniqueViolation(ex)) { throw ApiException.Conflict("A refund for this order already exists.", "already_refunded"); }
            await tx.CommitAsync(ct);
        });
        var updated = await db.ShopOrders.AsNoTracking().FirstAsync(x => x.Id == command.OrderId && x.FamilyId == command.FamilyId, ct);
        await notify.SendAsync(updated.StudentId, "تحديث الطلب", $"Order {next}", "order", ct, null, "Order update", $"Order {next}");
        return await ShopOrderQueries.OrderDtoAsync(db, updated, ct);
    }
}

public sealed class CancelMyShopOrderHandler(IShopDbContext db, IAccessService access, IClock clock, IWallet wallet)
    : ICommandHandler<CancelMyShopOrderCommand, OrderDto>
{
    public async Task<OrderDto> Handle(CancelMyShopOrderCommand command, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(command.FamilyId, ct);
        var s = await access.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students cancel their own orders.");
        var o = await db.ShopOrders.AsNoTracking().FirstOrDefaultAsync(x => x.Id == command.OrderId && x.FamilyId == command.FamilyId && x.StudentId == s.UserId, ct) ?? throw ApiException.NotFound("Order");
        if (o.Status != "pending") throw ApiException.Conflict($"Cannot cancel an order that is {o.Status}.", "invalid_transition");
        var studentId = s.UserId;
        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            db.ChangeTracker.Clear();
            await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, ct);
            var now = clock.UtcNow;
            var changed = await db.ShopOrders
                .Where(x => x.Id == command.OrderId && x.FamilyId == command.FamilyId && x.StudentId == studentId && x.Status == "pending")
                .ExecuteUpdateAsync(u => u
                    .SetProperty(x => x.Status, "cancelled")
                    .SetProperty(x => x.Note, "student")
                    .SetProperty(x => x.NoteEn, "student")
                    .SetProperty(x => x.UpdatedAt, now)
                    .SetProperty(x => x.UpdatedBy, studentId), ct);
            if (changed == 0) throw ApiException.Conflict("The order changed. Reload it.", "invalid_transition");
            await wallet.RecordCurrencyAsync(command.FamilyId, o.StudentId, o.Total, "refund", o.Id, studentId, "cancelled by student", "cancelled by student", studentId, false, ct);
            await db.ShopProducts.IgnoreQueryFilters().Where(x => x.Id == o.ProductId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Stock, x => x.Stock + o.Qty), ct);
            if (o.OfferId != null) await db.ShopOffers.IgnoreQueryFilters().Where(x => x.Id == o.OfferId).ExecuteUpdateAsync(u => u.SetProperty(x => x.Sold, x => x.Sold >= o.Qty ? x.Sold - o.Qty : 0), ct);
            try { await db.SaveChangesAsync(ct); }
            catch (DbUpdateException ex) when (PersistenceErrors.IsUniqueViolation(ex)) { throw ApiException.Conflict("A refund for this order already exists.", "already_refunded"); }
            await tx.CommitAsync(ct);
        });
        var updated = await db.ShopOrders.AsNoTracking().FirstAsync(x => x.Id == command.OrderId && x.FamilyId == command.FamilyId, ct);
        return await ShopOrderQueries.OrderDtoAsync(db, updated, ct);
    }
}

public sealed class GetShopStatsHandler(IShopDbContext db, IAccessService access, IClock clock)
    : IQueryHandler<GetShopStatsQuery, ShopStatsDto>
{
    public async Task<ShopStatsDto> Handle(GetShopStatsQuery request, CancellationToken ct)
    {
        await access.EnsureFamilyAsync(request.FamilyId, ct);
        await access.RequirePermissionAsync("shop.analytics_view", request.FamilyId, ct);
        var now = clock.UtcNow;
        var prods = db.ShopProducts.Where(p => p.FamilyId == request.FamilyId && p.Status != "archived");
        var orders = db.ShopOrders.Where(o => o.FamilyId == request.FamilyId);
        var live = orders.Where(o => o.Status != "refunded" && o.Status != "cancelled" && o.Status != "rejected" && o.Status != "expired");
        var topP = await (from o in live join p in db.ShopProducts.IgnoreQueryFilters() on o.ProductId equals p.Id group o by p.NameEn into g orderby g.Sum(x => x.Qty) descending select new NameCount(g.Key, g.Sum(x => x.Qty))).Take(5).ToListAsync(ct);
        var topC = await (from o in live join p in db.ShopProducts.IgnoreQueryFilters() on o.ProductId equals p.Id join c in db.ShopCategories on p.CategoryId equals c.Id group o by c.NameEn into g orderby g.Sum(x => x.Qty) descending select new NameCount(g.Key, g.Sum(x => x.Qty))).Take(5).ToListAsync(ct);
        return new ShopStatsDto(
            await prods.CountAsync(ct), await prods.CountAsync(p => p.Status == "active" && p.Stock > 0, ct), await prods.CountAsync(p => p.Stock == 0, ct),
            await db.ShopOffers.CountAsync(o => o.FamilyId == request.FamilyId && o.Published && o.Stored == "active" && o.StartsAt <= now && now < o.EndsAt, ct),
            await orders.CountAsync(ct), await orders.CountAsync(o => o.Status == "pending", ct), await orders.CountAsync(o => o.Status == "completed", ct),
            await db.CurrencyTransactions.Where(t => t.FamilyId == request.FamilyId && t.Type == "distribution").SumAsync(t => (int?)t.Amount, ct) ?? 0,
            await live.SumAsync(o => (int?)o.Total, ct) ?? 0, await orders.Select(o => o.StudentId).Distinct().CountAsync(ct), topP, topC);
    }
}
