using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class ShopExtrasTests
{
    private readonly TestApp _t; public ShopExtrasTests(TestApp t) => _t = t;
    private string Shop => $"/api/v1/families/{_t.FamA}/shop";

    private async Task<(HttpClient sec, HttpClient stu, Guid sid, Guid pid, Guid cat)> Setup(int balance, int price, int stock)
    {
        var (sid, phone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(phone: phone);
        if (balance > 0) Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{Shop}/currency/distribute", new { studentId = sid, amount = balance, note = "t" })).StatusCode);
        var c = await sec.PostAsJsonAsync($"{Shop}/categories", new { nameAr = "فئة", nameEn = "Cat" + Guid.NewGuid().ToString("N")[..6], order = 1 });
        Assert.Equal(HttpStatusCode.Created, c.StatusCode); var cat = (await c.J()).GetProperty("id").GetGuid();
        var p = await sec.PostAsJsonAsync($"{Shop}/products", new { nameAr = "منتج", nameEn = "Item", price, stock, status = "active", categoryId = cat });
        Assert.Equal(HttpStatusCode.Created, p.StatusCode);
        return (sec, stu, sid, (await p.J()).GetProperty("id").GetGuid(), cat);
    }

    private static HttpRequestMessage Buy(string url, Guid product, string key, int qty = 1)
    { var r = new HttpRequestMessage(HttpMethod.Post, url) { Content = JsonContent.Create(new { productId = product, qty }) }; r.Headers.Add("Idempotency-Key", key); return r; }

    [Fact] public async Task Category_can_be_edited_and_audited()
    {
        var (sec, stu, _, _, cat) = await Setup(0, 10, 1);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{Shop}/categories/{cat}", new { nameAr = "x", nameEn = "x", order = 2 })).StatusCode);
        var r = await sec.PutAsJsonAsync($"{Shop}/categories/{cat}", new { nameAr = "جديد", nameEn = "Renamed", order = 7 });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode); Assert.Equal("Renamed", (await r.J()).GetProperty("nameEn").GetString());
        Assert.Equal(HttpStatusCode.NotFound, (await sec.PutAsJsonAsync($"{Shop}/categories/{Guid.NewGuid()}", new { nameAr = "x", nameEn = "x", order = 2 })).StatusCode);
        var audit = await (await sec.GetAsync($"{Shop}/audit")).J();
        Assert.Contains(audit.EnumerateArray(), a => a.GetProperty("action").GetString() == "category.edit");
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{Shop}/audit")).StatusCode);
    }

    [Fact] public async Task Category_offer_fixed_price_grade_limit_and_state_apply_at_purchase()
    {
        var (sec, stu, sid, pid, cat) = await Setup(1000, 100, 20);
        var now = DateTime.UtcNow;
        // a category offer: 50% off, limited to 3 units, 2 per student
        var o = await sec.PostAsJsonAsync($"{Shop}/offers", new { categoryId = cat, discountPercent = 50, startsAt = now.AddHours(-1), endsAt = now.AddHours(5), status = "active", titleEn = "Half", limit = 3, maxPerUser = 2 });
        Assert.Equal(HttpStatusCode.Created, o.StatusCode); var oj = await o.J(); var oid = oj.GetProperty("id").GetGuid();
        Assert.Equal("active", oj.GetProperty("status").GetString());
        // both a product and a category target is invalid; a fixed price needs a product
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/offers", new { productId = pid, categoryId = cat, discountPercent = 10, startsAt = now, endsAt = now.AddDays(1) })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/offers", new { categoryId = cat, discountedPrice = 10, startsAt = now, endsAt = now.AddDays(1) })).StatusCode);
        // student sees the discounted price on the product
        var prod = (await (await stu.GetAsync($"{Shop}/products?categoryId={cat}")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid);
        Assert.Equal(50, prod.GetProperty("price").GetInt32()); Assert.Equal(100, prod.GetProperty("originalPrice").GetInt32());
        // 3 units at once is over the per-user cap (2) so the offer is skipped -> full price
        var big = await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "big", 3))).J();
        Assert.Equal(100, big.GetProperty("order").GetProperty("unitPrice").GetInt32());
        var two = await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "two", 2))).J();
        Assert.Equal(50, two.GetProperty("order").GetProperty("unitPrice").GetInt32());
        // the student has used the cap, so the next unit is full price again
        var next = await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "next", 1))).J();
        Assert.Equal(100, next.GetProperty("order").GetProperty("unitPrice").GetInt32());
        var list = await (await sec.GetAsync($"{Shop}/offers?pageSize=100")).J();
        Assert.Equal(2, list.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == oid).GetProperty("sold").GetInt32());
        // disabling it removes the discount; re-activating needs the publish key (secretary has it)
        var d = await sec.PostAsJsonAsync($"{Shop}/offers/{oid}/state", new { status = "disabled" }); Assert.Equal(HttpStatusCode.OK, d.StatusCode); Assert.Equal("disabled", (await d.J()).GetProperty("status").GetString());
        var p2 = (await (await stu.GetAsync($"{Shop}/products?categoryId={cat}")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid);
        Assert.Equal(100, p2.GetProperty("price").GetInt32());
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/offers/{oid}/state", new { status = "bogus" })).StatusCode);
        // edit: switch to a fixed price on the product
        var e = await sec.PutAsJsonAsync($"{Shop}/offers/{oid}", new { productId = pid, discountedPrice = 40, discountPercent = 0, startsAt = now.AddHours(-1), endsAt = now.AddHours(5), status = "active", titleEn = "Fixed" });
        Assert.Equal(HttpStatusCode.OK, e.StatusCode); Assert.Equal(40, (await e.J()).GetProperty("discountedPrice").GetInt32());
        var fx = await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "fx", 1))).J();
        Assert.Equal(40, fx.GetProperty("order").GetProperty("unitPrice").GetInt32());
        // a student cannot edit offers
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{Shop}/offers/{oid}", new { productId = pid, discountPercent = 5, startsAt = now, endsAt = now.AddDays(1) })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{Shop}/offers/{oid}")).StatusCode);
    }

    [Fact] public async Task Extended_order_statuses_follow_the_flow_and_refund_when_they_end_badly()
    {
        var (sec, stu, sid, pid, _) = await Setup(100, 30, 5);
        async Task<Guid> Order(string k) => (await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, k, 1))).J()).GetProperty("order").GetProperty("id").GetGuid();
        var a = await Order("a");
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{Shop}/orders/{a}/status", new { status = "ready" })).StatusCode); // pending can not jump to ready
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/orders/{a}/status", new { status = "weird" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{Shop}/orders/{a}/status", new { status = "approved" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{Shop}/orders/{a}/status", new { status = "ready" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{Shop}/orders/{a}/status", new { status = "completed" })).StatusCode);
        Assert.Equal(70, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        var b = await Order("b"); // approved -> rejected gives the money and the stock back
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{Shop}/orders/{b}/status", new { status = "approved" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{Shop}/orders/{b}/status", new { status = "rejected", note = "no" })).StatusCode);
        Assert.Equal(70, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        var c = await Order("c"); Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{Shop}/orders/{c}/status", new { status = "expired" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{Shop}/orders/{c}/status", new { status = "completed" })).StatusCode); // final
        Assert.Equal(70, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        var prod = (await (await stu.GetAsync($"{Shop}/products?pageSize=100")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid);
        Assert.Equal(4, prod.GetProperty("stock").GetInt32()); // only order a still holds a unit
        var audit = await (await sec.GetAsync($"{Shop}/audit")).J();
        Assert.Contains(audit.EnumerateArray(), x => x.GetProperty("action").GetString() == "order.status" && x.GetProperty("detail").GetString() == "rejected");
    }

    [Fact] public async Task Config_and_banners_round_trip_with_permissions()
    {
        var (sec, stu, _, pid, cat) = await Setup(0, 10, 3);
        var cfg0 = await (await stu.GetAsync($"{Shop}/config")).J(); Assert.True(cfg0.GetProperty("enabled").GetBoolean());
        var body = new { enabled = true, titleAr = "متجر", titleEn = "Shop", accent = "#112233", orderExpiryDays = 9, currency = new { nameAr = "نقطة", nameEn = "Coin", icon = "star", color = "#FFAA00", active = true } };
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{Shop}/config", body)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"{Shop}/config", body)).StatusCode); // the secretary may not redefine the currency
        var admin = await _t.ClientAsync(_t.Admin);
        Assert.Equal(HttpStatusCode.OK, (await admin.PutAsJsonAsync($"{Shop}/config", body)).StatusCode);
        var after = await (await stu.GetAsync($"{Shop}/config")).J(); Assert.Equal("Coin", after.GetProperty("currency").GetProperty("nameEn").GetString()); Assert.Equal(9, after.GetProperty("orderExpiryDays").GetInt32());
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{Shop}/config", new { enabled = true, titleAr = "متجر", titleEn = "Shop2", accent = "#112233", orderExpiryDays = 9 })).StatusCode); // same currency kept
        Assert.Equal("Coin", (await (await stu.GetAsync($"{Shop}/config")).J()).GetProperty("currency").GetProperty("nameEn").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Shop}/config", new { enabled = true, accent = "red", orderExpiryDays = 9 })).StatusCode);
        // restore defaults for other tests
        await admin.PutAsJsonAsync($"{Shop}/config", new { enabled = true, titleAr = "", titleEn = "", accent = "#6D1B3A", orderExpiryDays = 14, currency = new { nameAr = "نقطة", nameEn = "Point", icon = "star", color = "#FFAA00", active = true } });

        // banners
        var b = await sec.PostAsJsonAsync($"{Shop}/banners", new { categoryId = cat, titleAr = "بانر", titleEn = "Banner", productIds = new[] { pid }, status = "draft", maxItems = 4 });
        Assert.Equal(HttpStatusCode.OK, b.StatusCode); var bj = await b.J(); var bid = bj.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{Shop}/banners")).StatusCode);
        Assert.DoesNotContain((await (await stu.GetAsync($"{Shop}/banners/live")).J()).EnumerateArray(), x => x.GetProperty("id").GetGuid() == bid); // a draft is not live
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/banners", new { categoryId = Guid.NewGuid(), titleEn = "x" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/banners", new { categoryId = cat, titleEn = "x", productIds = new[] { Guid.NewGuid() } })).StatusCode);
        var pub = await sec.PostAsJsonAsync($"{Shop}/banners/{bid}/status", new { status = "published" }); Assert.Equal(HttpStatusCode.OK, pub.StatusCode);
        Assert.Contains((await (await stu.GetAsync($"{Shop}/banners/live")).J()).EnumerateArray(), x => x.GetProperty("id").GetGuid() == bid);
        var ed = await sec.PutAsJsonAsync($"{Shop}/banners/{bid}", new { categoryId = cat, titleAr = "بانر", titleEn = "Edited", productIds = new[] { pid }, status = "published", maxItems = 4 });
        Assert.Equal("Edited", (await ed.J()).GetProperty("titleEn").GetString());
        var b2 = await (await sec.PostAsJsonAsync($"{Shop}/banners", new { categoryId = cat, titleEn = "Second", status = "draft" })).J(); var bid2 = b2.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{Shop}/banners/order", new[] { bid2, bid })).StatusCode);
        var all = (await (await sec.GetAsync($"{Shop}/banners")).J()).EnumerateArray().Where(x => x.GetProperty("id").GetGuid() == bid || x.GetProperty("id").GetGuid() == bid2).Select(x => x.GetProperty("id").GetGuid()).ToList();
        Assert.Equal(new[] { bid2, bid }, all);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{Shop}/banners/{bid}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{Shop}/banners/{bid2}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await sec.DeleteAsync($"{Shop}/banners/{bid}")).StatusCode);
    }
}
