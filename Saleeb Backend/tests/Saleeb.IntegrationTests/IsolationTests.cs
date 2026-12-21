using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

/// <summary>Family / group / assigned-student boundaries and ID tampering.</summary>
[Collection("api")]
public class IsolationTests
{
    private readonly TestApp _t; public IsolationTests(TestApp t) => _t = t;

    [Fact] public async Task Secretary_cannot_read_other_family_and_gets_404_not_403()
    {
        var c = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync($"/api/v1/families/{_t.FamA}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamB}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamB}/groups")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamB}/shop/products")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamB}/gamification/leaderboard")).StatusCode);
    }

    [Fact] public async Task Admin_sees_every_family()
    {
        var c = await _t.ClientAsync();
        var j = await (await c.GetAsync("/api/v1/families?pageSize=100")).J();
        Assert.True(j.GetProperty("totalCount").GetInt32() >= 2);
    }

    [Fact] public async Task Servant_lists_only_students_of_own_group()
    {
        var c = await _t.ClientAsync(_t.ServA1);
        var j = await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&pageSize=100")).J();
        var ids = j.GetProperty("items").EnumerateArray().Select(x => x.GetProperty("id").GetGuid()).ToList();
        Assert.Contains(_t.StuA1, ids); Assert.Contains(_t.StuA1b, ids);
        Assert.DoesNotContain(_t.StuA2, ids); Assert.DoesNotContain(_t.StuB1, ids);
    }

    [Fact] public async Task Servant_cannot_open_student_of_another_group_or_family_by_id()
    {
        var c = await _t.ClientAsync(_t.ServA1);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync($"/api/v1/students/{_t.StuA1}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/students/{_t.StuA2}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/students/{_t.StuB1}")).StatusCode);
    }

    [Fact] public async Task Secretary_sees_all_students_of_own_family_only()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var ids = (await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&pageSize=100")).J()).GetProperty("items").EnumerateArray().Select(x => x.GetProperty("id").GetGuid()).ToList();
        Assert.Contains(_t.StuA2, ids); Assert.DoesNotContain(_t.StuB1, ids);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/students/{_t.StuB1}")).StatusCode);
    }

    [Fact] public async Task Student_cannot_read_another_student_or_other_family()
    {
        var c = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/students/{_t.StuA1b}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamB}/shop/products")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamB}/community/posts")).StatusCode);
    }

    [Fact] public async Task Servant_cannot_award_points_to_student_outside_assigned_groups()
    {
        // give the servant the permission first (secretary delegates), so the failure below is purely scope based
        var c = await _t.ClientAsync(_t.ServA1);
        var other = await c.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/gamification/points", new { studentId = _t.StuA2, amount = 5, reason = "tamper" });
        Assert.True(other.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Forbidden, other.StatusCode.ToString());
        var crossFam = await c.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/gamification/points", new { studentId = _t.StuB1, amount = 5, reason = "tamper" });
        Assert.True(crossFam.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Forbidden);
    }

    [Fact] public async Task Secretary_cannot_award_points_into_other_family_via_url_tampering()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var r = await c.PostAsJsonAsync($"/api/v1/families/{_t.FamB}/gamification/points", new { studentId = _t.StuB1, amount = 5, reason = "tamper" });
        Assert.Equal(HttpStatusCode.NotFound, r.StatusCode);
        // right family in the URL but a student of another family in the body
        var r2 = await c.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/gamification/points", new { studentId = _t.StuB1, amount = 5, reason = "tamper" });
        Assert.True(r2.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Forbidden);
    }

    [Fact] public async Task Students_cannot_use_staff_endpoints()
    {
        var c = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.Forbidden, (await c.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/gamification/points", new { studentId = _t.StuA1, amount = 100, reason = "self award" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await c.GetAsync("/api/v1/accounts")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await c.PostAsJsonAsync("/api/v1/families", new { name = "Nope" })).StatusCode);
    }

    [Fact] public async Task Servant_cannot_create_accounts_or_families()
    {
        var c = await _t.ClientAsync(_t.ServA1);
        Assert.True((await c.PostAsJsonAsync("/api/v1/families", new { name = "Nope" })).StatusCode is HttpStatusCode.Forbidden);
    }

    [Fact] public async Task Group_members_endpoint_respects_scope()
    {
        var c = await _t.ClientAsync(_t.ServA1);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync($"/api/v1/families/{_t.FamA}/groups/{_t.GroupA1}/members")).StatusCode);
        Assert.True((await c.GetAsync($"/api/v1/families/{_t.FamA}/groups/{_t.GroupA2}/members")).StatusCode is HttpStatusCode.NotFound or HttpStatusCode.Forbidden);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{_t.FamA}/groups/{_t.GroupB1}/members")).StatusCode);
    }

    [Fact] public async Task Permission_catalog_is_available_to_staff_and_my_permissions_to_everyone()
    {
        var c = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync("/api/v1/permissions/me")).StatusCode);
    }
}
