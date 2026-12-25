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

    [Fact]
    public async Task Three_equal_servants_see_the_student_request_but_another_class_cannot()
    {
        using var secretary = await _t.ClientAsync(_t.SecA);
        var groups = $"/api/v1/families/{_t.FamA}/groups";
        var created = await secretary.PostAsJsonAsync(groups, new { stageId = _t.StageA, name = "Reset review class" });
        created.EnsureSuccessStatusCode();
        var groupId = (await created.J()).GetProperty("id").GetGuid();
        var members = $"{groups}/{groupId}/members";
        var (student, phone) = _t.NewUser(Roles.Student, _t.FamA);
        var (first, _) = _t.NewUser(Roles.Servant, _t.FamA);
        var (second, _) = _t.NewUser(Roles.Servant, _t.FamA);
        var (third, _) = _t.NewUser(Roles.Servant, _t.FamA);
        foreach (var userId in new[] { first, second, third, student })
        {
            var role = userId == student ? "student" : "servant";
            var assigned = await secretary.PostAsJsonAsync(members,
                new { userId, role, isLeader = userId == first || userId == student, servantId = userId == student ? (Guid?)first : null });
            Assert.Equal(HttpStatusCode.NoContent, assigned.StatusCode);
        }
        var rows = (await (await secretary.GetAsync(members)).J()).GetProperty("items").EnumerateArray().ToArray();
        Assert.Equal(4, rows.Length);
        Assert.All(rows, x => Assert.False(x.GetProperty("isLeader").GetBoolean()));
        var nationalId = _t.NationalIdOf(student);
        using var anon = _t.Factory.CreateClient();
        using var firstServant = await _t.ClientAsync(first);
        using var secondServant = await _t.ClientAsync(second);
        using var thirdServant = await _t.ClientAsync(third);
        using var outside = await _t.ClientAsync(_t.ServA2);
        async Task<Guid[]> Requests(HttpClient actor)
        {
            var response = await actor.GetAsync($"{R}?status=pending");
            response.EnsureSuccessStatusCode();
            return (await response.J()).EnumerateArray()
                .Where(x => x.GetProperty("targetUserId").GetGuid() == student)
                .Select(x => x.GetProperty("id").GetGuid()).ToArray();
        }
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = phone, studentMode = true })).StatusCode);
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = nationalId, studentMode = false })).StatusCode);
        Assert.Empty(await Requests(firstServant));
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = nationalId, studentMode = true })).StatusCode);
        var id = Assert.Single(await Requests(firstServant));
        Assert.Equal(id, Assert.Single(await Requests(secondServant)));
        Assert.Equal(id, Assert.Single(await Requests(thirdServant)));
        Assert.Empty(await Requests(outside));
        Assert.Equal(HttpStatusCode.NotFound, (await outside.GetAsync($"{R}/{id}")).StatusCode);
    }

    [Fact]
    public async Task Servant_uses_staff_form_with_national_id()
    {
        var (id, _) = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA2);
        using var anon = _t.Factory.CreateClient();
        using var supervisor = await _t.ClientAsync(_t.SecA);
        var request = new { identifier = _t.NationalIdOf(id), studentMode = false };
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, request)).StatusCode);
        var list = await (await supervisor.GetAsync($"{R}?status=pending")).J();
        Assert.Contains(list.EnumerateArray(), x => x.GetProperty("targetUserId").GetGuid() == id
            && x.GetProperty("identifierType").GetString() == "nationalId");
    }

    [Fact] public async Task Filing_never_reveals_accounts_and_only_the_chain_processes_it()
    {
        var (sid, phone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var anon = _t.Factory.CreateClient();
        // same answer for a real and an unknown account
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = _t.NationalIdOf(sid), studentMode = true })).StatusCode);
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = "00000000000000", studentMode = true })).StatusCode);
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = _t.NationalIdOf(sid), studentMode = true })).StatusCode); // duplicate is absorbed
        Assert.Equal(HttpStatusCode.Unauthorized, (await anon.GetAsync(R)).StatusCode);

        var serv = await _t.ClientAsync(_t.ServA1); var otherServ = await _t.ClientAsync(_t.ServA2); var secB = await _t.ClientAsync(_t.SecB); var secA = await _t.ClientAsync(_t.SecA);
        var list = await (await serv.GetAsync($"{R}?status=pending")).J();
        var mine = list.EnumerateArray().Where(x => x.GetProperty("targetUserId").GetGuid() == sid).ToList();
        Assert.Single(mine); var id = mine[0].GetProperty("id").GetGuid();
        Assert.Equal("nationalId", mine[0].GetProperty("identifierType").GetString());
        Assert.Contains(mine[0].GetProperty("managerNames").EnumerateArray(), n => n.GetString() == "Serv A1");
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
        Assert.Equal(HttpStatusCode.Accepted, (await anon.PostAsJsonAsync(R, new { identifier = _t.NationalIdOf(_t.Admin), studentMode = false })).StatusCode);
        Assert.DoesNotContain((await (await (await _t.ClientAsync(_t.Admin)).GetAsync(R)).J()).EnumerateArray(), x => x.GetProperty("targetRole").GetString() == "admin");
    }
}
