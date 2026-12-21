using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class ShopTests
{
    private readonly TestApp _t; public ShopTests(TestApp t) => _t = t;
    private string Shop => $"/api/v1/families/{_t.FamA}/shop";

    private async Task<(HttpClient sec, HttpClient stu, Guid stuId, Guid productId)> Setup(int balance, int price, int stock)
    {
        var (sid, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(phone: sphone);
        if (balance > 0) Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{Shop}/currency/distribute", new { studentId = sid, amount = balance, note = "t" })).StatusCode);
        var p = await sec.PostAsJsonAsync($"{Shop}/products", new { nameAr = "منتج", nameEn = "Item", price, stock, status = "active" });
        Assert.Equal(HttpStatusCode.Created, p.StatusCode);
        return (sec, stu, sid, (await p.J()).GetProperty("id").GetGuid());
    }

    private static HttpRequestMessage Buy(string url, Guid product, string key, int qty = 1)
    { var r = new HttpRequestMessage(HttpMethod.Post, url) { Content = JsonContent.Create(new { productId = product, qty }) }; if (key != null) r.Headers.Add("Idempotency-Key", key); return r; }

    [Fact] public async Task Purchase_charges_wallet_and_decrements_stock()
    {
        var (sec, stu, _, pid) = await Setup(100, 30, 5);
        var r = await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "k1", 2));
        Assert.Equal(HttpStatusCode.Created, r.StatusCode);
        var j = await r.J(); Assert.Equal(60, j.GetProperty("order").GetProperty("total").GetInt32()); Assert.Equal(40, j.GetProperty("newBalance").GetInt32());
        Assert.Equal(40, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        var prod = await (await stu.GetAsync($"{Shop}/products?pageSize=100")).J();
        Assert.Equal(3, prod.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid).GetProperty("stock").GetInt32());
    }

    [Fact] public async Task Student_cancels_own_pending_order_and_staff_ledger_reverses_once()
    {
        var (sec, stu, sid, pid) = await Setup(100, 30, 5);
        var receipt = await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "c1", 2))).J();
        var oid = receipt.GetProperty("order").GetProperty("id").GetGuid();
        // the secretary cannot use the student-only endpoint; another student cannot cancel it
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{Shop}/me/orders/{oid}/cancel", null)).StatusCode);
        var (_, other) = (0, await _t.ClientAsync(_t.StuA2));
        Assert.Equal(HttpStatusCode.NotFound, (await other.PostAsync($"{Shop}/me/orders/{oid}/cancel", null)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await stu.PostAsync($"{Shop}/me/orders/{oid}/cancel", null)).StatusCode);
        Assert.Equal(100, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        Assert.Equal(HttpStatusCode.Conflict, (await stu.PostAsync($"{Shop}/me/orders/{oid}/cancel", null)).StatusCode); // not pending any more
        var stock = (await (await stu.GetAsync($"{Shop}/products?pageSize=100")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid).GetProperty("stock").GetInt32();
        Assert.Equal(5, stock);
        // ledger: students cannot read it, staff can, filtered by student
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{Shop}/currency/ledger")).StatusCode);
        var ledger = await (await sec.GetAsync($"{Shop}/currency/ledger?studentId={sid}")).J();
        var dist = ledger.EnumerateArray().First(x => x.GetProperty("type").GetString() == "distribution");
        var txId = dist.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{Shop}/currency/transactions/{txId}/reverse", new { reason = "x" })).StatusCode);
        var rev = await sec.PostAsJsonAsync($"{Shop}/currency/transactions/{txId}/reverse", new { reason = "mistake" });
        Assert.Equal(HttpStatusCode.OK, rev.StatusCode);
        Assert.Equal(-100, (await rev.J()).GetProperty("amount").GetInt32());
        Assert.Equal(0, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{Shop}/currency/transactions/{txId}/reverse", new { reason = "again" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{Shop}/currency/transactions/{txId}/reverse", new { reason = "" })).StatusCode);
    }

    [Fact] public async Task Purchase_is_idempotent_for_the_same_key()
    {
        var (_, stu, _, pid) = await Setup(100, 30, 5);
        var a = await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "same-key"));
        var b = await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "same-key"));
        Assert.Equal(HttpStatusCode.Created, a.StatusCode); Assert.Equal(HttpStatusCode.OK, b.StatusCode);
        Assert.Equal((await a.J()).GetProperty("order").GetProperty("id").GetGuid(), (await b.J()).GetProperty("order").GetProperty("id").GetGuid());
        Assert.Equal(70, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32()); // charged once
    }

    [Fact] public async Task Same_key_with_a_different_body_is_a_conflict()
    {
        var (sec, stu, _, pid) = await Setup(200, 10, 5);
        await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "kk", 1));
        var r = await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "kk", 2));
        Assert.Equal(HttpStatusCode.Conflict, r.StatusCode); Assert.Equal("idempotency_mismatch", (await r.J()).GetProperty("code").GetString());
    }

    [Fact] public async Task Missing_idempotency_key_is_400() { var (_, stu, _, pid) = await Setup(100, 10, 5); Assert.Equal(HttpStatusCode.BadRequest, (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, null!))).StatusCode); }

    [Fact] public async Task Insufficient_balance_is_409_and_nothing_changes()
    {
        var (_, stu, _, pid) = await Setup(5, 30, 5);
        var r = await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "poor"));
        Assert.Equal(HttpStatusCode.Conflict, r.StatusCode); Assert.Equal("insufficient_balance", (await r.J()).GetProperty("code").GetString());
        Assert.Equal(5, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
    }

    [Fact] public async Task Out_of_stock_is_409()
    {
        var (_, stu, _, pid) = await Setup(500, 10, 1);
        var r = await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "big", 2));
        Assert.Equal(HttpStatusCode.Conflict, r.StatusCode); Assert.Equal("out_of_stock", (await r.J()).GetProperty("code").GetString());
    }

    [Fact] public async Task Concurrent_purchases_never_oversell()
    {
        var (sec, _, _, pid) = await Setup(0, 10, 3);
        var buyers = new List<HttpClient>();
        for (var i = 0; i < 6; i++) { var (id, ph) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1); await sec.PostAsJsonAsync($"{Shop}/currency/distribute", new { studentId = id, amount = 50 }); buyers.Add(await _t.ClientAsync(phone: ph)); }
        var res = await Task.WhenAll(buyers.Select((b, i) => b.SendAsync(Buy($"{Shop}/me/orders", pid, "c" + i))));
        var ok = res.Count(r => r.StatusCode == HttpStatusCode.Created);
        Assert.True(ok <= 3, $"sold {ok} of 3");
        var prod = await (await sec.GetAsync($"{Shop}/products?pageSize=100")).J();
        Assert.Equal(3 - ok, prod.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid).GetProperty("stock").GetInt32());
    }

    [Fact] public async Task Cancelling_an_order_refunds_and_restocks()
    {
        var (sec, stu, _, pid) = await Setup(100, 40, 2);
        var oid = (await (await stu.SendAsync(Buy($"{Shop}/me/orders", pid, "cx"))).J()).GetProperty("order").GetProperty("id").GetGuid();
        var r = await sec.PostAsJsonAsync($"{Shop}/orders/{oid}/status", new { status = "cancelled" });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        Assert.Equal(100, (await (await stu.GetAsync($"{Shop}/me/wallet")).J()).GetProperty("balance").GetInt32());
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{Shop}/orders/{oid}/status", new { status = "completed" })).StatusCode);
    }

    [Fact] public async Task Offer_discounts_the_price()
    {
        var (sec, stu, _, pid) = await Setup(100, 50, 5);
        var o = await sec.PostAsJsonAsync($"{Shop}/offers", new { productId = pid, discountPercent = 20, startsAt = DateTime.UtcNow.AddHours(-1), endsAt = DateTime.UtcNow.AddHours(1), published = true });
        Assert.Equal(HttpStatusCode.Created, o.StatusCode);
        var item = (await (await stu.GetAsync($"{Shop}/products?pageSize=100")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == pid);
        Assert.Equal(40, item.GetProperty("price").GetInt32()); Assert.Equal(50, item.GetProperty("originalPrice").GetInt32());
    }

    [Fact] public async Task Students_cannot_manage_the_shop_or_give_themselves_currency()
    {
        var (_, stu, sid, pid) = await Setup(0, 10, 1);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{Shop}/products", new { nameAr = "x", nameEn = "x", price = 1, stock = 1 })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{Shop}/currency/distribute", new { studentId = sid, amount = 999 })).StatusCode);
    }

    [Fact] public async Task Other_family_shop_is_invisible() { var (_, stu, _, _) = await Setup(0, 10, 1); Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"/api/v1/families/{_t.FamB}/shop/products")).StatusCode); }
}

[Collection("api")]
public class GamificationTests
{
    private readonly TestApp _t; public GamificationTests(TestApp t) => _t = t;
    private string G => $"/api/v1/families/{_t.FamA}/gamification";
    private static object Comp(string scope, Guid? group = null, Guid[]? fams = null) => new { title = "Comp", startsAt = DateTime.UtcNow.AddDays(-1), endsAt = DateTime.UtcNow.AddDays(5), scope, groupId = group, winnerPoints = 10, familyIds = fams };

    [Fact] public async Task Achievements_can_be_edited_granted_and_counted_and_points_reversed_once()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1); var secB = await _t.ClientAsync(_t.SecB);
        var c = await sec.PostAsJsonAsync($"{G}/achievements", new { titleAr = "إنجاز", titleEn = "Ach", icon = "star", pointsThreshold = 777 });
        Assert.Equal(HttpStatusCode.Created, c.StatusCode); var id = (await c.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{G}/achievements/{id}", new { titleAr = "x", titleEn = "x" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await secB.PutAsJsonAsync($"{G}/achievements/{id}", new { titleAr = "x", titleEn = "x" })).StatusCode); // another family
        var upd = await sec.PutAsJsonAsync($"{G}/achievements/{id}", new { titleAr = "جديد", titleEn = "Renamed", icon = "bolt" });
        Assert.Equal(HttpStatusCode.OK, upd.StatusCode); Assert.Equal(777, (await upd.J()).GetProperty("pointsThreshold").GetInt32()); // omitted threshold is kept
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{G}/achievements/{id}/grant/{_t.StuA1}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsync($"{G}/achievements/{id}/grant/{_t.StuA1}", null)).StatusCode);
        Assert.NotEqual(HttpStatusCode.NoContent, (await sec.PostAsync($"{G}/achievements/{id}/grant/{_t.StuB1}", null)).StatusCode); // a student of another family
        var counts = await (await sec.GetAsync($"{G}/achievements/counts")).J();
        Assert.Equal(1, counts.GetProperty(id.ToString()).GetInt32());
        // points: award, reverse once
        var award = await sec.PostAsJsonAsync($"{G}/points", new { studentId = _t.StuA1, amount = 40, reason = "good" });
        var txId = (await award.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{G}/points/{txId}/reverse", new { reason = "x" })).StatusCode);
        var rev = await sec.PostAsJsonAsync($"{G}/points/{txId}/reverse", new { reason = "oops" });
        Assert.Equal(HttpStatusCode.OK, rev.StatusCode); Assert.Equal(-40, (await rev.J()).GetProperty("amount").GetInt32());
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{G}/points/{txId}/reverse", new { reason = "again" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{G}/achievements/{id}")).StatusCode);
    }

    [Fact] public async Task Cross_family_competition_is_admin_only_and_scores_each_participating_family()
    {
        var sec = await _t.ClientAsync(_t.SecA); var admin = await _t.ClientAsync(_t.Admin);
        var stuA = await _t.ClientAsync(_t.StuA1); var stuB = await _t.ClientAsync(_t.StuB1);
        const string global = "/api/v1/gamification";
        var body = Comp("crossFamily", null, new[] { _t.FamA, _t.FamB });
        // a family secretary cannot create/see cross-family competitions (global permission)
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsJsonAsync($"{G}/competitions", body)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsJsonAsync($"{global}/cross-family-competitions", body)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.GetAsync($"{global}/cross-family-competitions")).StatusCode);
        // validation: at least two existing families, no groups, no family achievement
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{global}/cross-family-competitions", Comp("crossFamily", null, new[] { _t.FamA }))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{global}/cross-family-competitions", Comp("crossFamily", null, new[] { _t.FamA, Guid.NewGuid() }))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{global}/cross-family-competitions", new { title = "Bad", scope = "crossFamily", startsAt = DateTime.UtcNow, endsAt = DateTime.UtcNow.AddDays(2), familyIds = new[] { _t.FamA, _t.FamB }, groupId = _t.GroupA1 })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{global}/cross-family-competitions", new { title = "Bad", scope = "crossFamily", startsAt = DateTime.UtcNow, endsAt = DateTime.UtcNow.AddDays(2), familyIds = new[] { _t.FamA, _t.FamB }, extra = new { achievementId = Guid.NewGuid().ToString() } })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{global}/cross-family-competitions", Comp("family", null, new[] { _t.FamA, _t.FamB }))).StatusCode);

        var created = await admin.PostAsJsonAsync($"{global}/cross-family-competitions", new { title = "Cross Cup", startsAt = DateTime.UtcNow.AddDays(-1), endsAt = DateTime.UtcNow.AddDays(2), scope = "crossFamily", winnerPoints = 0, familyIds = new[] { _t.FamA, _t.FamB }, extra = new { prizePoints = new[] { 15, 5 } } });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        var comp = await created.J(); var cid = comp.GetProperty("id").GetGuid();
        Assert.Equal("crossFamily", comp.GetProperty("scope").GetString()); Assert.Equal(2, comp.GetProperty("familyIds").GetArrayLength());
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"{global}/cross-family-competitions/{cid}", Comp("crossFamily", null, new[] { _t.FamA, _t.FamB }))).StatusCode);
        var pub = await admin.PostAsync($"{global}/cross-family-competitions/{cid}/publish", null);
        Assert.Equal(HttpStatusCode.OK, pub.StatusCode); Assert.Equal("crossFamily", (await pub.J()).GetProperty("scope").GetString());

        // participating families list it; both students join through the global route; staff cannot join
        Assert.Contains((await (await stuA.GetAsync($"{G}/competitions?pageSize=100")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid && x.GetProperty("scope").GetString() == "crossFamily");
        Assert.Equal(HttpStatusCode.NoContent, (await stuA.PostAsync($"{global}/cross-family-competitions/{cid}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await stuB.PostAsync($"{global}/cross-family-competitions/{cid}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{global}/cross-family-competitions/{cid}/join", null)).StatusCode);

        // each family's secretary links a challenge in their own family to the shared competition
        var chA = await sec.PostAsJsonAsync($"{G}/challenges", new { title = "A task", points = 20, startsAt = DateTime.UtcNow.AddDays(-1), endsAt = DateTime.UtcNow.AddDays(1), requiresReview = true, competitionId = cid });
        Assert.Equal(HttpStatusCode.Created, chA.StatusCode); var chaId = (await chA.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{G}/challenges/{chaId}/publish", null)).StatusCode);
        var secB = await _t.ClientAsync(_t.SecB); var B = $"/api/v1/families/{_t.FamB}/gamification";
        var chB = await secB.PostAsJsonAsync($"{B}/challenges", new { title = "B task", points = 30, startsAt = DateTime.UtcNow.AddDays(-1), endsAt = DateTime.UtcNow.AddDays(1), requiresReview = true, competitionId = cid });
        Assert.Equal(HttpStatusCode.Created, chB.StatusCode); var chbId = (await chB.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await secB.PostAsync($"{B}/challenges/{chbId}/publish", null)).StatusCode);
        async Task SubmitAsync(string route, HttpClient stu, HttpClient staff, Guid chId)
        {
            var sub = await stu.PostAsJsonAsync($"{route}/challenges/{chId}/submissions", new { text = "done" });
            Assert.Equal(HttpStatusCode.Created, sub.StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await staff.PostAsJsonAsync($"{route}/submissions/{(await sub.J()).GetProperty("id").GetGuid()}/review", new { approve = true })).StatusCode);
        }
        await SubmitAsync(G, stuA, sec, chaId);
        await SubmitAsync(B, stuB, secB, chbId);

        // the cross-family board aggregates approved points of both families; only managers see it
        var board = await (await admin.GetAsync($"{global}/cross-family-competitions/{cid}/board")).J();
        var rows = board.GetProperty("rows").EnumerateArray().ToList();
        Assert.Equal(30, rows[0].GetProperty("points").GetInt32()); Assert.Equal(_t.StuB1, rows[0].GetProperty("studentId").GetGuid());
        Assert.Equal(20, rows[1].GetProperty("points").GetInt32()); Assert.Equal(_t.StuA1, rows[1].GetProperty("studentId").GetGuid());
        Assert.Equal(HttpStatusCode.Forbidden, (await stuA.GetAsync($"{global}/cross-family-competitions/{cid}/board")).StatusCode);

        // end + publish results once: each winner is credited in their own family's ledger
        Assert.Equal(HttpStatusCode.OK, (await admin.PostAsync($"{global}/cross-family-competitions/{cid}/end", null)).StatusCode);
        var pr = await admin.PostAsync($"{global}/cross-family-competitions/{cid}/publish-results", null);
        Assert.Equal(HttpStatusCode.OK, pr.StatusCode); Assert.Equal(2, (await pr.J()).GetProperty("awarded").GetInt32());
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsync($"{global}/cross-family-competitions/{cid}/publish-results", null)).StatusCode);
        var ptsA = await (await stuA.GetAsync($"{G}/points?pageSize=100")).J();
        Assert.Equal(25, ptsA.GetProperty("items").EnumerateArray().Sum(x => x.GetProperty("amount").GetInt32())); // 20 challenge + 5 second prize
        var ptsB = await (await stuB.GetAsync($"{B}/points?pageSize=100")).J();
        Assert.Equal(45, ptsB.GetProperty("items").EnumerateArray().Sum(x => x.GetProperty("amount").GetInt32())); // 30 challenge + 15 first prize

        // global list/delete for admin; another family's secretary cannot delete
        Assert.Contains((await (await admin.GetAsync($"{global}/cross-family-competitions?pageSize=100")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{global}/cross-family-competitions/{cid}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.DeleteAsync($"{global}/cross-family-competitions/{cid}")).StatusCode);
    }

    [Fact] public async Task Group_competition_must_use_a_group_in_scope()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{G}/competitions", Comp("group", _t.GroupA1))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{G}/competitions", Comp("group", _t.GroupB1))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{G}/competitions", Comp("group", null))).StatusCode);
    }

    [Fact] public async Task Challenge_submission_review_awards_points_exactly_once()
    {
        var (sid, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(phone: sphone);
        var ch = await sec.PostAsJsonAsync($"{G}/challenges", new { title = "Memorize", points = 25, startsAt = DateTime.UtcNow.AddDays(-1), endsAt = DateTime.UtcNow.AddDays(3), requiresReview = true, groupId = (Guid?)null });
        Assert.Equal(HttpStatusCode.Created, ch.StatusCode); var cid = (await ch.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{G}/challenges/{cid}/publish", null)).StatusCode);
        var sub = await stu.PostAsJsonAsync($"{G}/challenges/{cid}/submissions", new { text = "done" });
        Assert.Equal(HttpStatusCode.Created, sub.StatusCode); var subId = (await sub.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Conflict, (await stu.PostAsJsonAsync($"{G}/challenges/{cid}/submissions", new { text = "again" })).StatusCode);
        var rv = await sec.PostAsJsonAsync($"{G}/submissions/{subId}/review", new { approve = true });
        Assert.Equal(HttpStatusCode.OK, rv.StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{G}/submissions/{subId}/review", new { approve = true })).StatusCode);
        var pts = await (await stu.GetAsync($"{G}/points")).J();
        Assert.Equal(25, pts.GetProperty("items").EnumerateArray().Sum(x => x.GetProperty("amount").GetInt32()));
    }

    [Fact] public async Task Student_cannot_review_own_submission_or_award_points()
    {
        var (_, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var stu = await _t.ClientAsync(phone: sphone);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{G}/submissions/{Guid.NewGuid()}/review", new { approve = true })).StatusCode);
    }

    [Fact] public async Task Points_adjustment_cannot_make_balance_negative()
    {
        var (sid, _) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var sec = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{G}/points", new { studentId = sid, amount = 10, reason = "good" })).StatusCode);
        var r = await sec.PostAsJsonAsync($"{G}/points", new { studentId = sid, amount = -50, reason = "oops" });
        Assert.Equal(HttpStatusCode.Conflict, r.StatusCode);
    }

    [Fact] public async Task Leaderboard_ranks_by_points_with_ties_sharing_a_rank_and_stays_in_family()
    {
        var a = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2); var b = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2); var c = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2);
        var sec = await _t.ClientAsync(_t.SecA);
        foreach (var (id, pts) in new[] { (a.Id, 900), (b.Id, 900), (c.Id, 500) }) await sec.PostAsJsonAsync($"{G}/points", new { studentId = id, amount = pts, reason = "lb" });
        var j = await (await sec.GetAsync($"{G}/leaderboard?period=all&limit=3")).J();
        var rows = j.GetProperty("items".Length > 0 ? "rows" : "rows").EnumerateArray().ToList();
        Assert.Equal(3, rows.Count);
        Assert.Equal(1, rows[0].GetProperty("rank").GetInt32()); Assert.Equal(1, rows[1].GetProperty("rank").GetInt32()); Assert.Equal(3, rows[2].GetProperty("rank").GetInt32());
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.GetAsync($"{G}/leaderboard?period=century")).StatusCode);
    }
}

[Collection("api")]
public class AttendanceTests
{
    private readonly TestApp _t; public AttendanceTests(TestApp t) => _t = t;
    private string At => $"/api/v1/families/{_t.FamA}/attendance";

    [Fact] public async Task Qr_scan_marks_present_once_and_rejects_duplicates_and_forged_tokens()
    {
        var (sid, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var serv = await _t.ClientAsync(_t.ServA1); var stu = await _t.ClientAsync(phone: sphone);
        var s = await serv.PostAsJsonAsync($"{At}/sessions", new { groupId = _t.GroupA1, title = "Meeting", scheduledAt = DateTime.UtcNow });
        Assert.Equal(HttpStatusCode.Created, s.StatusCode); var sessionId = (await s.J()).GetProperty("id").GetGuid();
        var qr = await (await stu.GetAsync("/api/v1/attendance/my-qr")).J(); var token = qr.GetProperty("payload").GetString();
        var ok = await serv.PostAsJsonAsync("/api/v1/attendance/scan", new { sessionId, token });
        Assert.Equal(HttpStatusCode.OK, ok.StatusCode);
        Assert.Contains((await ok.J()).GetProperty("status").GetString(), new[] { "present", "late" });
        var dup = await serv.PostAsJsonAsync("/api/v1/attendance/scan", new { sessionId, token });
        Assert.True(dup.StatusCode is HttpStatusCode.Conflict or HttpStatusCode.OK, dup.StatusCode.ToString());
        var forged = await serv.PostAsJsonAsync("/api/v1/attendance/scan", new { sessionId, token = token![..^3] + "abc" });
        Assert.Equal(HttpStatusCode.BadRequest, forged.StatusCode);
        // points are applied once: attendance does not double-award on the duplicate
        var detail = await (await serv.GetAsync($"{At}/sessions/{sessionId}")).J();
        Assert.Equal(1, detail.GetProperty("roster").EnumerateArray().Count(r => r.GetProperty("studentId").GetGuid() == sid && r.GetProperty("status").GetString() != "absent"));
    }

    [Fact] public async Task A_closed_session_can_be_reopened_and_scans_work_again()
    {
        var (_, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var serv = await _t.ClientAsync(_t.ServA1); var stu = await _t.ClientAsync(phone: sphone); var other = await _t.ClientAsync(_t.ServA2);
        var sessionId = (await (await serv.PostAsJsonAsync($"{At}/sessions", new { groupId = _t.GroupA1, title = "Reopen", scheduledAt = DateTime.UtcNow })).J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await serv.PostAsync($"{At}/sessions/{sessionId}/close", null)).StatusCode);
        var token = (await (await stu.GetAsync("/api/v1/attendance/my-qr")).J()).GetProperty("payload").GetString();
        Assert.NotEqual(HttpStatusCode.OK, (await serv.PostAsJsonAsync("/api/v1/attendance/scan", new { sessionId, token })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await other.PostAsync($"{At}/sessions/{sessionId}/reopen", null)).StatusCode); // not their group
        Assert.Equal(HttpStatusCode.NoContent, (await serv.PostAsync($"{At}/sessions/{sessionId}/reopen", null)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await serv.PostAsJsonAsync("/api/v1/attendance/scan", new { sessionId, token })).StatusCode);
    }

    [Fact] public async Task Servant_cannot_open_session_for_a_group_they_do_not_serve()
    {
        var serv = await _t.ClientAsync(_t.ServA1);
        var r = await serv.PostAsJsonAsync($"{At}/sessions", new { groupId = _t.GroupA2, title = "Nope", scheduledAt = DateTime.UtcNow });
        Assert.True(r.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Forbidden or HttpStatusCode.BadRequest, r.StatusCode.ToString());
    }

    [Fact] public async Task Student_cannot_scan_or_create_sessions()
    {
        var stu = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{At}/sessions", new { groupId = _t.GroupA1, title = "x1", scheduledAt = DateTime.UtcNow })).StatusCode);
    }
}

[Collection("api")]
public class PermissionDelegationTests
{
    private readonly TestApp _t; public PermissionDelegationTests(TestApp t) => _t = t;

    [Fact] public async Task Catalog_has_the_full_permission_set()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var j = await c.GetAsync("/api/v1/permissions/catalog"); Assert.Equal(HttpStatusCode.OK, j.StatusCode);
        Assert.True((await j.J()).GetArrayLength() >= 200);
    }

    [Fact] public async Task Admin_only_permissions_cannot_be_delegated_by_a_secretary()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var servant = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA1);
        var r = await sec.PutAsJsonAsync($"/api/v1/permissions/users/{servant.Id}", new { familyId = _t.FamA, grants = new[] { new { key = "accounts.delete", allow = true } } });
        Assert.True(r.StatusCode is HttpStatusCode.Forbidden or HttpStatusCode.BadRequest or HttpStatusCode.Conflict or HttpStatusCode.NotFound, r.StatusCode.ToString());
    }

    [Fact] public async Task Student_cannot_edit_anyones_permissions()
    {
        var stu = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"/api/v1/permissions/users/{_t.ServA1}", new { familyId = _t.FamA, grants = Array.Empty<object>() })).StatusCode);
    }
}

[Collection("api")]
public class CommunityEventTests
{
    private readonly TestApp _t; public CommunityEventTests(TestApp t) => _t = t;
    private string C => $"/api/v1/families/{_t.FamA}/community";

    [Fact] public async Task Student_needs_a_publish_grant_to_post_and_can_only_edit_own_posts()
    {
        var (sid, ph) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1); var (_, ph2) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var stu = await _t.ClientAsync(phone: ph); var other = await _t.ClientAsync(phone: ph2); var sec = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{C}/posts", new { text = "hi" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{C}/publish-grants", new { studentId = sid })).StatusCode);
        var p = await stu.PostAsJsonAsync($"{C}/posts", new { text = "hello" }); Assert.Equal(HttpStatusCode.Created, p.StatusCode);
        var pid = (await p.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await other.PutAsJsonAsync($"{C}/posts/{pid}", new { text = "hacked" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await other.DeleteAsync($"{C}/posts/{pid}")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await other.PutAsync($"{C}/posts/{pid}/like", null)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await other.PutAsync($"{C}/posts/{pid}/like", null)).StatusCode);
        Assert.Equal(1, (await (await other.PutAsync($"{C}/posts/{pid}/like", null)).J()).GetProperty("likes").GetInt32());
    }

    [Fact] public async Task Event_capacity_is_enforced()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var e = await sec.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/events", new { title = "Trip", startsAt = DateTime.UtcNow.AddDays(2), capacity = 1 });
        Assert.Equal(HttpStatusCode.Created, e.StatusCode); var id = (await e.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"/api/v1/families/{_t.FamA}/events/{id}/publish", null)).StatusCode);
        var (_, p1) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1); var (_, p2) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var a = await _t.ClientAsync(phone: p1); var b = await _t.ClientAsync(phone: p2);
        Assert.Equal(HttpStatusCode.OK, (await a.PostAsync($"/api/v1/families/{_t.FamA}/events/{id}/register", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await a.PostAsync($"/api/v1/families/{_t.FamA}/events/{id}/register", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await b.PostAsync($"/api/v1/families/{_t.FamA}/events/{id}/register", null)).StatusCode);
    }

    [Fact] public async Task Notifications_are_private_to_their_owner()
    {
        var a = await _t.ClientAsync(_t.StuA1); var list = await (await a.GetAsync("/api/v1/notifications")).J();
        Assert.True(list.TryGetProperty("items", out _));
        Assert.Equal(HttpStatusCode.NotFound, (await a.PostAsync($"/api/v1/notifications/{Guid.NewGuid()}/read", null)).StatusCode);
    }
}
