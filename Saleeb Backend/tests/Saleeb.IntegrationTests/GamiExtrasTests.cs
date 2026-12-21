using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class GamiExtrasTests
{
    private readonly TestApp _t; public GamiExtrasTests(TestApp t) => _t = t;
    private string G => $"/api/v1/families/{_t.FamA}/gamification";

    [Fact] public async Task Multi_group_audience_join_board_results_config_audit_and_global_board()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1); var admin = await _t.ClientAsync(_t.Admin);
        // config round trip (secretary writes, student cannot)
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{G}/config", new { enabled = true, weekStartDay = 6, allowResubmit = false, servantMaxPoints = 0, shopMapping = false, shopRatio = 1, reminderHours = 24 })).StatusCode);
        var cfg = await sec.PutAsJsonAsync($"{G}/config", new { enabled = true, weekStartDay = 5, allowResubmit = true, servantMaxPoints = 50, shopMapping = true, shopRatio = 2, reminderHours = 12 });
        Assert.Equal(HttpStatusCode.OK, cfg.StatusCode);
        var got = await (await stu.GetAsync($"{G}/config")).J(); Assert.Equal(5, got.GetProperty("weekStartDay").GetInt32()); Assert.True(got.GetProperty("shopMapping").GetBoolean());
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PutAsJsonAsync($"{G}/config", new { enabled = true, weekStartDay = 9, allowResubmit = false, servantMaxPoints = 0, shopMapping = false, shopRatio = 1, reminderHours = 1 })).StatusCode);

        // a "groups" competition with prizes, visible to a student of one of its groups, hidden from the other
        var body = new { title = "MG", startsAt = DateTime.UtcNow.AddDays(-2), endsAt = DateTime.UtcNow.AddDays(3), scope = "groups", groupIds = new[] { _t.GroupA1 }, winnerPoints = 0, extra = new { prizePoints = new[] { 30, 20 }, titleEn = "Multi" } };
        var cr = await sec.PostAsJsonAsync($"{G}/competitions", body); Assert.Equal(HttpStatusCode.Created, cr.StatusCode);
        var comp = await cr.J(); var cid = comp.GetProperty("id").GetGuid();
        Assert.Equal("Multi", comp.GetProperty("extra").GetProperty("titleEn").GetString()); Assert.Equal(_t.GroupA1, comp.GetProperty("groupIds")[0].GetGuid());
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsync($"{G}/competitions/{cid}/publish", null)).StatusCode);
        var list = await (await stu.GetAsync($"{G}/competitions?pageSize=100")).J();
        Assert.Contains(list.GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
        Assert.Equal(HttpStatusCode.NoContent, (await stu.PostAsync($"{G}/competitions/{cid}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await stu.PostAsync($"{G}/competitions/{cid}/join", null)).StatusCode); // idempotent
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{G}/competitions/{cid}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsync($"{G}/competitions/{cid}/publish-results", null)).StatusCode); // not ended yet

        // a challenge for the competition; student submits, can cancel a pending one
        var ch = await sec.PostAsJsonAsync($"{G}/challenges", new { title = "CH", points = 10, startsAt = DateTime.UtcNow.AddDays(-1), endsAt = DateTime.UtcNow.AddDays(2), requiresReview = true, competitionId = cid, groupIds = new[] { _t.GroupA1 } });
        Assert.Equal(HttpStatusCode.Created, ch.StatusCode); var chId = (await ch.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{G}/challenges/{chId}/publish", null)).StatusCode);
        var sub = await stu.PostAsJsonAsync($"{G}/challenges/{chId}/submissions", new { text = "done" }); Assert.Equal(HttpStatusCode.Created, sub.StatusCode);
        var subId = (await sub.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await stu.PostAsync($"{G}/submissions/{subId}/cancel", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await stu.PostAsync($"{G}/submissions/{subId}/cancel", null)).StatusCode);
        var sub2 = await stu.PostAsJsonAsync($"{G}/challenges/{chId}/submissions", new { text = "again" }); var sub2Id = (await sub2.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{G}/submissions/{sub2Id}/review", new { approve = true })).StatusCode);
        var board = await (await sec.GetAsync($"{G}/competitions/{cid}/board")).J();
        Assert.Equal(10, board.GetProperty("rows")[0].GetProperty("points").GetInt32());

        // extra status ops
        Assert.Equal("paused", (await (await sec.PostAsync($"{G}/competitions/{cid}/pause", null)).J()).GetProperty("status").GetString());
        Assert.Equal("archived", (await (await sec.PostAsync($"{G}/competitions/{cid}/archive", null)).J()).GetProperty("status").GetString());
        // end by editing the dates into the past, then publish results once
        await sec.PostAsync($"{G}/competitions/{cid}/resume", null);
        var ended = new { title = "MG", startsAt = DateTime.UtcNow.AddDays(-5), endsAt = DateTime.UtcNow.AddDays(-1), scope = "groups", groupIds = new[] { _t.GroupA1 }, winnerPoints = 0, extra = new { prizePoints = new[] { 30, 20 } } };
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{G}/competitions/{cid}", ended)).StatusCode);
        var pr = await sec.PostAsync($"{G}/competitions/{cid}/publish-results", null); Assert.Equal(HttpStatusCode.OK, pr.StatusCode);
        Assert.Equal(1, (await pr.J()).GetProperty("awarded").GetInt32());
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsync($"{G}/competitions/{cid}/publish-results", null)).StatusCode);

        // audit + achievements of a student + global board
        var audit = await (await sec.GetAsync($"{G}/audit")).J(); Assert.True(audit.GetProperty("items").GetArrayLength() >= 4);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{G}/audit")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.GetAsync($"{G}/students/{_t.StuA1}/achievements")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"{G}/students/{_t.StuA2}/achievements")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await admin.GetAsync("/api/v1/gamification/leaderboard?period=all")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.GetAsync("/api/v1/gamification/leaderboard")).StatusCode);
        await sec.DeleteAsync($"{G}/competitions/{cid}"); await sec.DeleteAsync($"{G}/challenges/{chId}");
    }
}
