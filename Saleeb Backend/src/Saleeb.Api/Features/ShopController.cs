using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Shop.Catalog;
using Saleeb.Application.Modules.Shop.Contracts;
using Saleeb.Application.Modules.Shop.Extras;
using Saleeb.Application.Modules.Shop.Orders;
using Saleeb.Application.Modules.Shop.Wallet;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Api.Features;



/// <summary>Family shop: categories, products, offers, wallet (family currency ledger), idempotent purchase, orders, statistics.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/shop"), Authorize, Produces("application/json")]
public sealed class ShopController : ControllerBase
{
    private readonly IMessenger _m;
    public ShopController(IMessenger m) => _m = m;


    // ------------------------------------------------------------------ categories
    /// <summary>Product categories.</summary>
    [HttpGet("categories"), ProducesResponseType(typeof(List<ShopCategoryDto>), 200)]
    public async Task<List<ShopCategoryDto>> Categories(Guid familyId, CancellationToken ct) => await _m.Send(new GetShopCategoriesQuery(familyId), ct);


    /// <summary>Creates a category (shop.categories_manage).</summary>
    [HttpPost("categories"), ProducesResponseType(typeof(ShopCategoryDto), 201)]
    public async Task<IActionResult> CreateCategory(Guid familyId, ShopCategoryWrite w, CancellationToken ct) => (await _m.Send(new CreateShopCategoryCommand(familyId, w), ct)).ToActionResult();


    /// <summary>Edits a category (shop.categories_manage).</summary>
    [HttpPut("categories/{id:guid}"), ProducesResponseType(typeof(ShopCategoryDto), 200)]
    public async Task<ShopCategoryDto> UpdateCategory(Guid familyId, Guid id, ShopCategoryWrite w, CancellationToken ct) => await _m.Send(new UpdateShopCategoryCommand(familyId, id, w), ct);


    /// <summary>Deletes a category; 409 while products use it.</summary>
    [HttpDelete("categories/{id:guid}")]
    public async Task<IActionResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new DeleteShopCategoryCommand(familyId, id), ct)).ToActionResult();


    // ------------------------------------------------------------------ products
    /// <summary>Products. Students see active products only; staff (shop.products_view) also hidden/archived with the `status` filter. Filters: categoryId, minPrice, maxPrice, inStock. Search by name. Sort: name | price | createdAt. `price` is the effective price after active offers; `originalPrice` is set when discounted.</summary>
    [HttpGet("products"), ProducesResponseType(typeof(PagedResult<ProductDto>), 200)]
    public async Task<PagedResult<ProductDto>> Products(Guid familyId, [FromQuery] PageQuery p, [FromQuery] Guid? categoryId, [FromQuery] int? minPrice, [FromQuery] int? maxPrice, [FromQuery] bool? inStock, [FromQuery] string? status, CancellationToken ct) => await _m.Send(new GetShopProductsQuery(familyId, p, categoryId, minPrice, maxPrice, inStock, status), ct);


    // ------------------------------------------------------------------ settings, banners, audit
    /// <summary>The family's shop settings (title, accent, currency). Any member of the family; defaults when never saved.</summary>
    [HttpGet("config")]
    public async Task<System.Text.Json.Nodes.JsonObject> Config(Guid familyId, CancellationToken ct) => await _m.Send(new GetShopConfigQuery(familyId), ct);

    /// <summary>Saves the settings: shop.manage, plus shop.currency_manage_settings when the currency definition changes.</summary>
    [HttpPut("config")]
    public async Task<System.Text.Json.Nodes.JsonObject> SaveConfig(Guid familyId, System.Text.Json.Nodes.JsonObject body, CancellationToken ct) => await _m.Send(new SaveShopConfigCommand(familyId, body), ct);

    /// <summary>All banners of the family (shop.banners_view), by priority.</summary>
    [HttpGet("banners")]
    public async Task<System.Text.Json.Nodes.JsonArray> Banners(Guid familyId, CancellationToken ct) => await _m.Send(new GetShopBannersQuery(familyId), ct);

    /// <summary>Banners a student sees now: published and inside their window.</summary>
    [HttpGet("banners/live")]
    public async Task<System.Text.Json.Nodes.JsonArray> LiveBanners(Guid familyId, CancellationToken ct) => await _m.Send(new GetLiveShopBannersQuery(familyId), ct);

    /// <summary>Creates a banner (shop.banners_create; publishing, schedule, product picks need their own keys).</summary>
    [HttpPost("banners")]
    public async Task<System.Text.Json.Nodes.JsonObject> CreateBanner(Guid familyId, System.Text.Json.Nodes.JsonObject body, CancellationToken ct) => await _m.Send(new SaveShopBannerCommand(familyId, null, body), ct);

    /// <summary>Edits a banner (shop.banners_edit + the finer keys for what changed).</summary>
    [HttpPut("banners/{id:guid}")]
    public async Task<System.Text.Json.Nodes.JsonObject> UpdateBanner(Guid familyId, Guid id, System.Text.Json.Nodes.JsonObject body, CancellationToken ct) => await _m.Send(new SaveShopBannerCommand(familyId, id, body), ct);

    /// <summary>Draft / published / disabled (shop.banners_publish).</summary>
    [HttpPost("banners/{id:guid}/status")]
    public async Task<System.Text.Json.Nodes.JsonObject> SetBannerStatus(Guid familyId, Guid id, OfferStateRequest r, CancellationToken ct) => await _m.Send(new SetShopBannerStatusCommand(familyId, id, r.Status), ct);

    /// <summary>Deletes a banner (shop.banners_delete).</summary>
    [HttpDelete("banners/{id:guid}")]
    public async Task<IActionResult> DeleteBanner(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new DeleteShopBannerCommand(familyId, id), ct)).ToActionResult();

    /// <summary>Sets the display order from the given banner ids (shop.banners_reorder).</summary>
    [HttpPut("banners/order")]
    public async Task<IActionResult> ReorderBanners(Guid familyId, [FromBody] List<Guid> ids, CancellationToken ct) => (await _m.Send(new ReorderShopBannersCommand(familyId, ids), ct)).ToActionResult();

    /// <summary>The shop audit trail (offers, categories, banners, settings, order statuses), newest first (shop.manage or currency_view_transactions).</summary>
    [HttpGet("audit")]
    public async Task<System.Text.Json.Nodes.JsonArray> Audit(Guid familyId, CancellationToken ct) => await _m.Send(new GetShopAuditQuery(familyId), ct);


    /// <summary>Creates a product (shop.products_create).</summary>
    [HttpPost("products"), ProducesResponseType(typeof(ProductDto), 201)]
    public async Task<IActionResult> CreateProduct(Guid familyId, ProductWrite w, CancellationToken ct) => (await _m.Send(new CreateShopProductCommand(familyId, w), ct)).ToActionResult();


    /// <summary>Edits a product (shop.products_edit). Stock is set absolutely.</summary>
    [HttpPut("products/{id:guid}"), ProducesResponseType(typeof(ProductDto), 200)]
    public async Task<ProductDto> UpdateProduct(Guid familyId, Guid id, ProductWrite w, CancellationToken ct) => await _m.Send(new UpdateShopProductCommand(familyId, id, w), ct);


    /// <summary>Archives a product (soft delete; existing orders keep it).</summary>
    [HttpDelete("products/{id:guid}")]
    public async Task<IActionResult> DeleteProduct(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new DeleteShopProductCommand(familyId, id), ct)).ToActionResult();


    // ------------------------------------------------------------------ offers
    /// <summary>Offers. Staff (shop.offers_view): all; students: published and currently active only.</summary>
    [HttpGet("offers"), ProducesResponseType(typeof(PagedResult<OfferDto>), 200)]
    public async Task<PagedResult<OfferDto>> Offers(Guid familyId, [FromQuery] PageQuery p, CancellationToken ct) => await _m.Send(new GetShopOffersQuery(familyId, p), ct);


    /// <summary>Creates an offer (shop.offers_create). Publishing needs shop.offers_publish.</summary>
    [HttpPost("offers"), ProducesResponseType(typeof(OfferDto), 201)]
    public async Task<IActionResult> CreateOffer(Guid familyId, OfferWrite w, CancellationToken ct) => (await _m.Send(new CreateShopOfferCommand(familyId, w), ct)).ToActionResult();


    /// <summary>Edits an offer (shop.offers_edit; going live needs shop.offers_publish).</summary>
    [HttpPut("offers/{id:guid}"), ProducesResponseType(typeof(OfferDto), 200)]
    public async Task<OfferDto> UpdateOffer(Guid familyId, Guid id, OfferWrite w, CancellationToken ct) => await _m.Send(new UpdateShopOfferCommand(familyId, id, w), ct);


    /// <summary>Sets the stored state: draft | active | disabled | archived.</summary>
    [HttpPost("offers/{id:guid}/state"), ProducesResponseType(typeof(OfferDto), 200)]
    public async Task<OfferDto> SetOfferState(Guid familyId, Guid id, OfferStateRequest r, CancellationToken ct) => await _m.Send(new SetShopOfferStateCommand(familyId, id, r.Status), ct);


    /// <summary>Deletes an offer (shop.offers_delete).</summary>
    [HttpDelete("offers/{id:guid}")]
    public async Task<IActionResult> DeleteOffer(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new DeleteShopOfferCommand(familyId, id), ct)).ToActionResult();


    // ------------------------------------------------------------------ wallet
    /// <summary>The student's wallet: balance = SUM(ledger), earned = SUM(positive), spent = SUM(purchases − refunds).</summary>
    [HttpGet("me/wallet"), ProducesResponseType(typeof(WalletDto), 200)]
    public async Task<WalletDto> Wallet(Guid familyId, CancellationToken ct) => await _m.Send(new GetShopWalletQuery(familyId), ct);


    /// <summary>The student's wallet transactions, newest first.</summary>
    [HttpGet("me/wallet/transactions"), ProducesResponseType(typeof(PagedResult<WalletTxDto>), 200)]
    public async Task<PagedResult<WalletTxDto>> WalletTx(Guid familyId, [FromQuery] PageQuery p, CancellationToken ct) => await _m.Send(new GetShopWalletTransactionsQuery(familyId, p), ct);


    /// <summary>Distributes currency to a student in the caller's scope (shop.currency_distribute).</summary>
    [HttpPost("currency/distribute"), ProducesResponseType(typeof(WalletTxDto), 201)]
    public async Task<IActionResult> Distribute(Guid familyId, DistributeRequest r, CancellationToken ct) => (await _m.Send(new DistributeShopCurrencyCommand(familyId, r), ct)).ToActionResult();


    // ------------------------------------------------------------------ purchase & orders
    /// <summary>
    /// Buys a product with the wallet. REQUIRES header `Idempotency-Key` (≤64 chars): repeating the call with the same key and body returns the original receipt and never charges twice.
    /// Atomic: stock is decremented with a conditional update, the balance is checked and the order + ledger rows are written in one serializable transaction.
    /// Errors: 409 out_of_stock | insufficient_balance | idempotency_mismatch, 404 product, 400 validation.
    /// </summary>
    [HttpPost("me/orders"), ProducesResponseType(typeof(ReceiptDto), 201)]
    public async Task<IActionResult> Purchase(Guid familyId, PurchaseRequest r, [FromHeader(Name = "Idempotency-Key")] string? key, CancellationToken ct) => (await _m.Send(new PurchaseShopProductCommand(familyId, r, key), ct)).ToActionResult();


    /// <summary>Orders. Students: their own. Staff (shop.orders_view): orders of students in their scope. Filters: status. Newest first.</summary>
    [HttpGet("orders"), ProducesResponseType(typeof(PagedResult<OrderDto>), 200)]
    public async Task<PagedResult<OrderDto>> Orders(Guid familyId, [FromQuery] PageQuery p, [FromQuery] string? status, CancellationToken ct) => await _m.Send(new GetShopOrdersQuery(familyId, p, status), ct);


    /// <summary>Changes an order's status (shop.orders_manage). Allowed: pending→completed, pending→cancelled, completed→refunded. Cancel/refund return the currency and the stock.</summary>
    [HttpPost("orders/{orderId:guid}/status"), ProducesResponseType(typeof(OrderDto), 200)]
    public async Task<OrderDto> SetOrderStatus(Guid familyId, Guid orderId, OrderStatusRequest r, CancellationToken ct) => await _m.Send(new SetShopOrderStatusCommand(familyId, orderId, r), ct);


    /// <summary>A student cancels their own pending order (currency and stock come back).</summary>
    [HttpPost("me/orders/{orderId:guid}/cancel"), ProducesResponseType(typeof(OrderDto), 200)]
    public async Task<OrderDto> CancelMine(Guid familyId, Guid orderId, CancellationToken ct) => await _m.Send(new CancelMyShopOrderCommand(familyId, orderId), ct);

    /// <summary>The currency ledger of students in scope (shop.currency_view_transactions). Filters: studentId, issuerId, type, from, to.</summary>
    [HttpGet("currency/ledger"), ProducesResponseType(typeof(List<LedgerTxDto>), 200)]
    public async Task<List<LedgerTxDto>> Ledger(Guid familyId, [FromQuery] Guid? studentId, [FromQuery] Guid? issuerId, [FromQuery] string? type, [FromQuery] DateTime? from, [FromQuery] DateTime? to, CancellationToken ct) => await _m.Send(new GetShopCurrencyLedgerQuery(familyId, studentId, issuerId, type, from, to), ct);

    /// <summary>Reverses a distribution/adjustment with a new opposite ledger line (shop.currency_distribute). Once only.</summary>
    [HttpPost("currency/transactions/{txId:guid}/reverse"), ProducesResponseType(typeof(LedgerTxDto), 200)]
    public async Task<LedgerTxDto> Reverse(Guid familyId, Guid txId, ReverseRequest r, CancellationToken ct) => await _m.Send(new ReverseShopCurrencyCommand(familyId, txId, r), ct);

    // ------------------------------------------------------------------ stats
    /// <summary>Shop statistics (shop.analytics_view): product/offer/order counts, currency distributed and spent (non-refunded orders), participants, top 5 products/categories by quantity.</summary>
    [HttpGet("stats"), ProducesResponseType(typeof(ShopStatsDto), 200)]
    public async Task<ShopStatsDto> Stats(Guid familyId, CancellationToken ct) => await _m.Send(new GetShopStatsQuery(familyId), ct);
}
