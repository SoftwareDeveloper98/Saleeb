using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class AccountExtrasTests
{
    private readonly TestApp _t; public AccountExtrasTests(TestApp t) => _t = t;
    private const string A = "/api/v1/accounts";

    [Fact] public async Task Guardian_is_kept_set_password_forces_change_delete_is_admin_only_and_history_is_scoped()
    {
        var sec = await _t.ClientAsync(_t.SecA); var admin = await _t.ClientAsync(_t.Admin); var secB = await _t.ClientAsync(_t.SecB);
        var phone = "0129" + Random.Shared.Next(1000000, 9999999);
        var c = await sec.PostAsJsonAsync(A, new { role = "student", fullName = "Guard Test", phone, familyId = _t.FamA, groupId = _t.GroupA1, guardianName = "Dad", guardianPhone = "01234567890" });
        Assert.Equal(HttpStatusCode.Created, c.StatusCode); var created = await c.J(); var id = created.GetProperty("id").GetGuid();
        Assert.Matches(@"^\d{14}$", created.GetProperty("nationalId").GetString()!);
        var d = await (await sec.GetAsync($"{A}/{id}")).J();
        Assert.Equal("Dad", d.GetProperty("guardianName").GetString());
        // an update that omits the guardian keeps it; "" clears it
        var upd = new { fullName = "Guard Test 2", phone };
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{A}/{id}", upd)).StatusCode);
        Assert.Equal("Dad", (await (await sec.GetAsync($"{A}/{id}")).J()).GetProperty("guardianName").GetString());
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{A}/{id}", new { fullName = "Guard Test 2", phone, guardianName = "" })).StatusCode);
        Assert.Equal(System.Text.Json.JsonValueKind.Null, (await (await sec.GetAsync($"{A}/{id}")).J()).GetProperty("guardianName").ValueKind);
        // another family's secretary cannot touch it
        Assert.Equal(HttpStatusCode.NotFound, (await secB.PostAsJsonAsync($"{A}/{id}/set-password", new { password = "Newpass123!" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{A}/{id}/set-password", new { password = "1" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsJsonAsync($"{A}/{id}/set-password", new { password = "Newpass123!" })).StatusCode);
        var login = await _t.Factory.CreateClient().PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(id), password = "Newpass123!" });
        Assert.Equal(HttpStatusCode.OK, login.StatusCode);
        // history: the secretary sees actions about their accounts; another family does not
        var hist = await (await sec.GetAsync($"{A}/history")).J();
        Assert.Contains(hist.EnumerateArray(), x => x.GetProperty("action").GetString() == "account.set_password" && x.GetProperty("targetId").GetGuid() == id);
        Assert.DoesNotContain((await (await secB.GetAsync($"{A}/history")).J()).EnumerateArray(), x => x.GetProperty("targetId").GetGuid() == id);
        // reassign: into another group of the same family; a group of another family is refused
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsJsonAsync($"{A}/reassign", new { studentIds = new[] { id }, groupId = _t.GroupA2 })).StatusCode);
        Assert.Contains("A2", (await (await sec.GetAsync($"{A}/{id}")).J()).GetProperty("row").GetProperty("groupNames").EnumerateArray().Select(x => x.GetString()));
        Assert.NotEqual(HttpStatusCode.NoContent, (await sec.PostAsJsonAsync($"{A}/reassign", new { studentIds = new[] { id }, groupId = _t.GroupB1 })).StatusCode);
        // delete: only an admin
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.DeleteAsync($"{A}/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{A}/{id}")).StatusCode);
        Assert.NotEqual(HttpStatusCode.OK, (await _t.Factory.CreateClient().PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(id), password = "Newpass123!" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.DeleteAsync($"{A}/{_t.Admin}")).StatusCode); // not yourself
    }
}
