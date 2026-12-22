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

        // Any active family member can be found and befriended, not only students.
        var discover = await (await a.GetAsync("/api/v1/social/search")).J();
        Assert.Contains(discover.EnumerateArray(), x => x.GetProperty("id").GetGuid() == _t.ServA1);
        var servant = await _t.ClientAsync(_t.ServA1);
        Assert.Equal(HttpStatusCode.NoContent, (await a.PostAsync($"/api/v1/social/requests/{_t.ServA1}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await servant.PostAsync($"/api/v1/social/requests/{_t.StuA1}/accept", null)).StatusCode);
        Assert.Equal("friends", (await (await a.GetAsync($"/api/v1/users/{_t.ServA1}/profile")).J()).GetProperty("relation").GetString());
        var secondServant = await _t.ClientAsync(_t.ServA2);
        var secretary = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.NoContent, (await secondServant.PostAsync($"/api/v1/social/requests/{_t.SecA}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await secretary.PostAsync($"/api/v1/social/requests/{_t.ServA2}/accept", null)).StatusCode);
    }

    [Fact] public async Task Student_avatar_requires_approval_from_an_assigned_servant()
    {
        var student = await _t.ClientAsync(_t.StuA1);
        var upload = await student.PostAsJsonAsync("/api/v1/me/profile/avatar-request", new { avatar = "uploads/student-avatar.jpg" });
        Assert.Equal(HttpStatusCode.OK, upload.StatusCode);
        var own = await (await student.GetAsync($"/api/v1/users/{_t.StuA1}/profile")).J();
        Assert.Equal("uploads/student-avatar.jpg", own.GetProperty("pendingAvatar").GetString());
        Assert.NotEqual("uploads/student-avatar.jpg", own.GetProperty("avatar").GetString());

        var servant = await _t.ClientAsync(_t.ServA1);
        var queue = await (await servant.GetAsync("/api/v1/profile/avatar-requests")).J();
        Assert.Contains(queue.EnumerateArray(), x => x.GetProperty("studentId").GetGuid() == _t.StuA1);
        var approve = await servant.PostAsJsonAsync($"/api/v1/profile/avatar-requests/{_t.StuA1}/review", new { approve = true });
        Assert.Equal(HttpStatusCode.OK, approve.StatusCode);
        own = await (await student.GetAsync($"/api/v1/users/{_t.StuA1}/profile")).J();
        Assert.Equal("uploads/student-avatar.jpg", own.GetProperty("avatar").GetString());
        Assert.True(!own.TryGetProperty("pendingAvatar", out var pending) || pending.ValueKind == System.Text.Json.JsonValueKind.Null);

        await student.PostAsJsonAsync("/api/v1/me/profile/avatar-request", new { avatar = "uploads/second-avatar.jpg" });
        var otherServant = await _t.ClientAsync(_t.ServA2);
        Assert.Equal(HttpStatusCode.NotFound, (await otherServant.PostAsJsonAsync($"/api/v1/profile/avatar-requests/{_t.StuA1}/review", new { approve = true })).StatusCode);
    }

    [Fact] public async Task Students_can_update_their_own_bio_and_hobbies_without_approval_but_not_account_data()
    {
        var student = await _t.ClientAsync(_t.StuA1);
        var bioEdit = await student.PutAsJsonAsync("/api/v1/me/profile/bio", new { phraseIds = new[] { "reading", "music" }, isArabic = false, talents = new[] { "music", "custom-hobby", "football" } });
        Assert.Equal(HttpStatusCode.OK, bioEdit.StatusCode);
        var ownProfile = await (await student.GetAsync("/api/v1/me/profile")).J();
        Assert.Equal("I enjoy reading and discovering stories.\nMusic and singing make me happy.", ownProfile.GetProperty("bio").GetString());
        Assert.Equal(new[] { "music", "custom-hobby", "football" }, ownProfile.GetProperty("talents").EnumerateArray().Select(x => x.GetString()).ToArray());
        var publicProfile = await (await student.GetAsync($"/api/v1/users/{_t.StuA1}/profile")).J();
        Assert.Equal(ownProfile.GetProperty("bio").GetString(), publicProfile.GetProperty("bio").GetString());
        Assert.Equal(new[] { "music", "custom-hobby", "football" }, publicProfile.GetProperty("talents").EnumerateArray().Select(x => x.GetString()).ToArray());
        Assert.Equal(HttpStatusCode.BadRequest, (await student.PutAsJsonAsync("/api/v1/me/profile/bio", new { phraseIds = new[] { "arbitrary free text" }, isArabic = false, talents = Array.Empty<string>() })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await student.PutAsJsonAsync("/api/v1/me/profile/bio", new { phraseIds = new[] { "learning", "helping", "reading", "music" }, isArabic = false, talents = Array.Empty<string>() })).StatusCode);
        var selfSocialEdit = await student.PutAsJsonAsync("/api/v1/me/profile", new { bio = "self edit attempt", fullName = "Should Not Change" });
        Assert.Equal(HttpStatusCode.Forbidden, selfSocialEdit.StatusCode);
        var selfAccountEdit = await student.PutAsJsonAsync($"/api/v1/accounts/{_t.StuA1}", new { fullName = "Changed By Student" });
        Assert.Equal(HttpStatusCode.Forbidden, selfAccountEdit.StatusCode);

        var servant = await _t.ClientAsync(_t.ServA1);
        var editStudent = await servant.PutAsJsonAsync($"/api/v1/accounts/{_t.StuA1}", new { fullName = "Updated By Assigned Servant", talents = new[] { "singing", "cycling" } });
        Assert.Equal(HttpStatusCode.OK, editStudent.StatusCode);
        var edited = await editStudent.J();
        Assert.Equal("Updated By Assigned Servant", edited.GetProperty("displayName").GetString());
        Assert.Equal(new[] { "singing", "cycling" }, edited.GetProperty("talents").EnumerateArray().Select(x => x.GetString()).ToArray());

        // A servant cannot edit a student outside the servant's assigned group.
        var otherServant = await _t.ClientAsync(_t.ServA2);
        Assert.Equal(HttpStatusCode.NotFound, (await otherServant.PutAsJsonAsync($"/api/v1/accounts/{_t.StuA1}", new { fullName = "Out Of Scope" })).StatusCode);
    }
}
