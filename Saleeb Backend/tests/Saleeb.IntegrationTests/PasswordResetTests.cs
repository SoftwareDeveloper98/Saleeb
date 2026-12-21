using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

/// <summary>Forgotten-password requests: no enumeration, only the chain above the account may process, the password is returned once.</summary>
[Collection("api")]
public class PasswordResetTests
{
    private readonly TestApp _t; public PasswordResetTests(TestApp t) => _t = t;
    private const string R = "/api/v1/password-resets";

    [Fact] public async Task Filing_never_reveals_accounts_and_only_the_chain_processes_it()
    {
        var (sid, phone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var anon = _t.Factory.CreateClient();
        // same answer for a real and an unknown account
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = phone, studentMode = false })).StatusCode);
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = "no-such-user", studentMode = false })).StatusCode);
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = phone, studentMode = false })).StatusCode); // duplicate is absorbed
        Assert.Equal(HttpStatusCode.Unauthorized, (await anon.GetAsync(R)).StatusCode);

        var serv = await _t.ClientAsync(_t.ServA1); var otherServ = await _t.ClientAsync(_t.ServA2); var secB = await _t.ClientAsync(_t.SecB); var secA = await _t.ClientAsync(_t.SecA);
        var list = await (await serv.GetAsync($"{R}?status=pending")).J();
        var mine = list.EnumerateArray().Where(x => x.GetProperty("targetUserId").GetGuid() == sid).ToList();
        Assert.Single(mine); var id = mine[0].GetProperty("id").GetGuid();
        Assert.Equal("Serv A1", mine[0].GetProperty("managerNames")[0].GetString());
        // not in the chain: a servant of another group, a secretary of another family
        Assert.Equal(HttpStatusCode.NotFound, (await otherServ.GetAsync($"{R}/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await secB.PostAsync($"{R}/{id}/approve", null)).StatusCode);
        Assert.DoesNotContain((await (await otherServ.GetAsync(R)).J()).EnumerateArray(), x => x.GetProperty("id").GetGuid() == id);
        // the student cannot read or process
        var stu = await _t.ClientAsync(phone: phone);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{R}/{id}")).StatusCode);

        Assert.Equal(HttpStatusCode.NoContent, (await serv.PostAsync($"{R}/{id}/review", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await serv.PostAsJsonAsync($"{R}/{id}/notes", new { text = "called him" })).StatusCode);
        Assert.Equal("called him", (await (await secA.GetAsync($"{R}/{id}")).J()).GetProperty("notes")[0].GetProperty("text").GetString());
        // a weak password is refused; a temporary one is returned once and works, and must be changed
        Assert.Equal(HttpStatusCode.BadRequest, (await serv.PostAsJsonAsync($"{R}/{id}/set-password", new { password = "1" })).StatusCode);
        var tmp = await serv.PostAsync($"{R}/{id}/temporary", null);
        Assert.Equal(HttpStatusCode.OK, tmp.StatusCode); var pw = (await tmp.J()).GetProperty("password").GetString()!;
        var login = await _t.Factory.CreateClient().PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(sid), password = pw });
        Assert.Equal(HttpStatusCode.OK, login.StatusCode);
        // closed: no second completion, history has the steps but never the password
        Assert.Equal(HttpStatusCode.Conflict, (await serv.PostAsync($"{R}/{id}/temporary", null)).StatusCode);
        var hist = await (await serv.GetAsync($"{R}/{id}/history")).J(); var text = hist.ToString();
        Assert.Contains("submitted", text); Assert.Contains("temporary_generated", text); Assert.DoesNotContain(pw, text);
        // an admin account never gets a request
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = "01000000000", studentMode = false })).StatusCode);
        Assert.DoesNotContain((await (await (await _t.ClientAsync(_t.Admin)).GetAsync(R)).J()).EnumerateArray(), x => x.GetProperty("targetRole").GetString() == "admin");
    }
}
