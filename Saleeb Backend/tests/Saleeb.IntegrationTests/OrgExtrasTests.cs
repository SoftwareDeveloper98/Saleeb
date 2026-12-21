using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class OrgExtrasTests
{
    private readonly TestApp _t; public OrgExtrasTests(TestApp t) => _t = t;
    private string F => $"/api/v1/families/{_t.FamA}";

    [Fact] public async Task Status_servant_links_move_with_students_announce_audit_placement_and_secretary()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        // fresh stage + two groups so shared test state stays untouched
        var st = (await (await sec.PostAsJsonAsync($"{F}/stages", new { name = "Org extras stage" })).J()).GetProperty("id").GetGuid();
        var g1 = (await (await sec.PostAsJsonAsync($"{F}/groups", new { stageId = st, name = "OE g1" })).J()).GetProperty("id").GetGuid();
        var g2 = (await (await sec.PostAsJsonAsync($"{F}/groups", new { stageId = st, name = "OE g2" })).J()).GetProperty("id").GetGuid();
        var sv = _t.NewUser(Roles.Servant, _t.FamA, null); var s1 = _t.NewUser(Roles.Student, _t.FamA, null); var s2 = _t.NewUser(Roles.Student, _t.FamA, null);
        Task<HttpResponseMessage> Put(Guid g, Guid u, string role, Guid? servant = null) => sec.PostAsJsonAsync($"{F}/groups/{g}/members", new { userId = u, role, servantId = servant });
        Assert.Equal(HttpStatusCode.NoContent, (await Put(g1, sv.Id, "servant")).StatusCode);
        // a student cannot be linked to someone who is not serving in the group
        Assert.Equal(HttpStatusCode.BadRequest, (await Put(g2, s1.Id, "student", sv.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Put(g1, s1.Id, "student", sv.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Put(g1, s2.Id, "student", sv.Id)).StatusCode);
        var members = (await (await sec.GetAsync($"{F}/groups/{g1}/members?role=student&pageSize=50")).J()).GetProperty("items").EnumerateArray().ToList();
        Assert.All(members, m => Assert.Equal(sv.Id, m.GetProperty("servantId").GetGuid()));

        // move the servant with his students
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsJsonAsync($"{F}/groups/{g1}/members/{sv.Id}/move", new { toGroupId = g2, withStudents = true })).StatusCode);
        var m2 = (await (await sec.GetAsync($"{F}/groups/{g2}/members?pageSize=50")).J()).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal(3, m2.Count); Assert.Equal(2, m2.Count(m => m.GetProperty("servantId").ValueKind != System.Text.Json.JsonValueKind.Null && m.GetProperty("servantId").GetGuid() == sv.Id));
        Assert.Empty((await (await sec.GetAsync($"{F}/groups/{g1}/members?pageSize=50")).J()).GetProperty("items").EnumerateArray());

        // unassigning a servant moves his students to another group
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{F}/groups/{g2}/members/{sv.Id}?moveStudentsTo={g1}")).StatusCode);
        var back = (await (await sec.GetAsync($"{F}/groups/{g1}/members?pageSize=50")).J()).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal(2, back.Count); Assert.All(back, m => Assert.Equal(System.Text.Json.JsonValueKind.Null, m.GetProperty("servantId").ValueKind));

        // status: an inactive group refuses new people; an inactive stage refuses new groups
        var sg = await sec.PostAsJsonAsync($"{F}/groups/{g2}/status", new { status = "inactive" }); Assert.Equal(HttpStatusCode.OK, sg.StatusCode);
        Assert.Equal("inactive", (await sg.J()).GetProperty("status").GetString());
        Assert.Equal(HttpStatusCode.Conflict, (await Put(g2, sv.Id, "servant")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{F}/groups/{g2}/status", new { status = "weird" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{F}/stages/{st}/status", new { status = "archived" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{F}/groups", new { stageId = st, name = "nope" })).StatusCode);
        Assert.Equal("archived", (await (await sec.GetAsync($"{F}/stages")).J()).EnumerateArray().First(x => x.GetProperty("id").GetGuid() == st).GetProperty("status").GetString());

        // placement for the student
        var stu = await _t.ClientAsync(s1.Id);
        var pl = await (await stu.GetAsync("/api/v1/org/me/placement")).J();
        Assert.Equal("OE g1", pl.GetProperty("group").GetString()); Assert.Equal("Org extras stage", pl.GetProperty("stage").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await (await _t.ClientAsync(_t.Admin)).GetAsync("/api/v1/org/me/placement")).StatusCode);

        // announce: group audience reaches its students; students cannot announce
        var an = await sec.PostAsJsonAsync("/api/v1/org/announce", new { audience = $"group:{g1}", title = "Hello group", body = "Meeting" });
        Assert.Equal(2, (await an.J()).GetProperty("reached").GetInt32());
        var inbox = await (await stu.GetAsync("/api/v1/notifications?pageSize=50")).J();
        Assert.Contains(inbox.GetProperty("items").EnumerateArray(), n => n.GetProperty("title").GetString() == "Hello group");
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync("/api/v1/org/announce", new { audience = $"group:{g1}", title = "x", body = "y" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync("/api/v1/org/announce", new { audience = "nonsense", title = "x", body = "y" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsJsonAsync("/api/v1/org/announce", new { audience = "all", title = "x", body = "y" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await sec.PostAsJsonAsync("/api/v1/org/announce", new { audience = $"family:{_t.FamB}", title = "x", body = "y" })).StatusCode);

        // audit of the family: our status changes and the announcement
        var au = (await (await sec.GetAsync($"/api/v1/org/audit?familyId={_t.FamA}")).J()).EnumerateArray().Select(x => x.GetProperty("action").GetString()).ToList();
        Assert.Contains("stage.status", au); Assert.Contains("group.moveServant", au); Assert.Contains("org.notify", au);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"/api/v1/org/audit?familyId={_t.FamA}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.GetAsync("/api/v1/org/audit")).StatusCode);
    }

    [Fact] public async Task Secretary_can_be_replaced_and_cleared_by_admin_only()
    {
        var admin = await _t.ClientAsync(_t.Admin); var sec = await _t.ClientAsync(_t.SecA);
        var other = _t.NewUser(Roles.Secretary, _t.FamA, null);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"{F}/secretary", new { userId = other.Id })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{F}/secretary", new { userId = _t.StuA1 })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{F}/secretary", new { userId = other.Id })).StatusCode);
        var accs = await (await admin.GetAsync($"/api/v1/accounts?role=secretary&familyId={_t.FamA}&pageSize=50")).J();
        Assert.Contains(accs.GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == other.Id);
        Assert.DoesNotContain(accs.GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == _t.SecA);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{F}/secretary", new { userId = (Guid?)null })).StatusCode);
        accs = await (await admin.GetAsync($"/api/v1/accounts?role=secretary&familyId={_t.FamA}&pageSize=50")).J();
        Assert.Empty(accs.GetProperty("items").EnumerateArray());
        // restore the shared state
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{F}/secretary", new { userId = _t.SecA })).StatusCode);
    }
}
