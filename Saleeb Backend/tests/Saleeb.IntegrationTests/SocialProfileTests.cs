using System.Net;
using System.Net.Http.Json;

namespace Saleeb.IntegrationTests;

/// <summary>Friendships stay inside a family; profile edits follow the family's published layout.</summary>
[Collection("api")]
public class SocialProfileTests
{
    private readonly TestApp _t; public SocialProfileTests(TestApp t) => _t = t;

    [Fact] public async Task Friend_request_flow_and_family_boundary()
    {
        var a = await _t.ClientAsync(_t.StuA1); var b = await _t.ClientAsync(_t.StuA1b); var other = await _t.ClientAsync(_t.StuB1);

        Assert.Equal(HttpStatusCode.NotFound, (await a.PostAsync($"/api/v1/social/requests/{_t.StuB1}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await a.GetAsync($"/api/v1/users/{_t.StuB1}/profile")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await a.PostAsync($"/api/v1/social/requests/{_t.StuA1}", null)).StatusCode);

        Assert.Equal(HttpStatusCode.NoContent, (await a.PostAsync($"/api/v1/social/requests/{_t.StuA1b}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await a.PostAsync($"/api/v1/social/requests/{_t.StuA1b}", null)).StatusCode);
        Assert.Equal("requestReceived", (await (await b.GetAsync($"/api/v1/users/{_t.StuA1}/profile")).J()).GetProperty("relation").GetString());
        Assert.Equal(HttpStatusCode.NotFound, (await a.PostAsync($"/api/v1/social/requests/{_t.StuA1b}/accept", null)).StatusCode); // only the receiver accepts
        Assert.Equal(HttpStatusCode.NoContent, (await b.PostAsync($"/api/v1/social/requests/{_t.StuA1}/accept", null)).StatusCode);
        Assert.Equal("friends", (await (await a.GetAsync($"/api/v1/users/{_t.StuA1b}/profile")).J()).GetProperty("relation").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await a.DeleteAsync($"/api/v1/social/friends/{_t.StuA1b}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await other.GetAsync($"/api/v1/users/{_t.StuA1}/profile")).StatusCode);
    }

    [Fact] public async Task Student_edit_is_limited_by_the_published_layout_and_other_fields_are_untouched()
    {
        var s = await _t.ClientAsync(_t.StuA1); var sec = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.OK, (await s.PutAsJsonAsync("/api/v1/me/profile", new { bio = "hello" })).StatusCode);

        var layout = new { layout = new { editable = new[] { "picture" }, bioMaxLength = 10 } };
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"/api/v1/families/{_t.FamA}/profile-layout/draft", layout)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsync($"/api/v1/families/{_t.FamA}/profile-layout/publish", null)).StatusCode);

        Assert.Equal(HttpStatusCode.Forbidden, (await s.PutAsJsonAsync("/api/v1/me/profile", new { bio = "no longer editable" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await s.PutAsJsonAsync("/api/v1/me/profile", new { displayName = "x" })).StatusCode);
        Assert.Equal("hello", (await (await s.GetAsync("/api/v1/me/profile")).J()).GetProperty("bio").GetString());
        // a student cannot edit the layout
        Assert.Equal(HttpStatusCode.Forbidden, (await s.PutAsJsonAsync($"/api/v1/families/{_t.FamA}/profile-layout/draft", layout)).StatusCode);
        // another family's secretary cannot either
        var other = await _t.ClientAsync(_t.SecB);
        Assert.Equal(HttpStatusCode.NotFound, (await other.PutAsJsonAsync($"/api/v1/families/{_t.FamA}/profile-layout/draft", layout)).StatusCode);
    }
}
