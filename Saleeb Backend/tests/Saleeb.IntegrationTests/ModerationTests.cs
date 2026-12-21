using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class ModerationTests
{
    private readonly TestApp _t; public ModerationTests(TestApp t) => _t = t;
    private string C => $"/api/v1/families/{_t.FamA}/community";

    [Fact] public async Task Reports_on_comments_and_profiles_warn_notes_history_and_removal()
    {
        var sec = await _t.ClientAsync(_t.SecA); var s1 = await _t.ClientAsync(_t.StuA1); var s2 = await _t.ClientAsync(_t.StuA2);
        var post = (await (await sec.PostAsJsonAsync($"{C}/posts", new { text = "mod test" })).J()).GetProperty("id").GetGuid();
        var cm = await (await s2.PostAsJsonAsync($"{C}/posts/{post}/comments", new { text = "rude words" })).J(); var cid = cm.GetProperty("id").GetGuid();
        // report the comment; the owner is the comment's author and cannot report themselves
        Assert.Equal(HttpStatusCode.BadRequest, (await s2.PostAsJsonAsync($"{C}/reports", new { targetType = "comment", targetId = cid, reason = "mine" })).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await s1.PostAsJsonAsync($"{C}/reports", new { targetType = "comment", targetId = cid, reason = "rude" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await s1.PostAsJsonAsync($"{C}/reports", new { targetType = "comment", targetId = cid, reason = "rude" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await s1.PostAsJsonAsync($"{C}/reports", new { targetType = "banana", targetId = cid, reason = "rude" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await s1.PostAsJsonAsync($"{C}/reports", new { targetType = "comment", targetId = Guid.NewGuid(), reason = "rude" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await s1.PostAsJsonAsync($"{C}/reports", new { targetType = "media", targetId = post, reason = "rude", mediaUrl = "x.jpg" })).StatusCode); // post has no such media
        // a profile report
        var pr = await s1.PostAsJsonAsync($"{C}/reports", new { targetType = "profile", targetId = _t.StuA2, reason = "bad profile" }); Assert.Equal(HttpStatusCode.Created, pr.StatusCode);
        // students cannot see the queue; staff see owner, excerpt
        Assert.Equal(HttpStatusCode.Forbidden, (await s1.GetAsync($"{C}/reports")).StatusCode);
        var rows = (await (await sec.GetAsync($"{C}/reports?status=open&pageSize=100")).J()).GetProperty("items").EnumerateArray().ToList();
        var rep = rows.First(r => r.GetProperty("targetType").GetString() == "comment" && r.GetProperty("targetId").GetGuid() == cid);
        Assert.Equal("rude words", rep.GetProperty("excerpt").GetString()); Assert.Equal(_t.StuA2, rep.GetProperty("ownerId").GetGuid());
        var rid = rep.GetProperty("id").GetGuid();
        // a note, then review: remove the comment, warn the owner, add a note
        Assert.Equal(HttpStatusCode.Forbidden, (await s1.PostAsJsonAsync($"{C}/reports/{rid}/notes", new { text = "x" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{C}/reports/{rid}/notes", new { text = "looking" })).StatusCode);
        var done = await sec.PostAsJsonAsync($"{C}/reports/{rid}/resolve", new { action = "hide", note = "removed it", warn = true });
        Assert.Equal(HttpStatusCode.OK, done.StatusCode); var dj = await done.J();
        Assert.True(dj.GetProperty("warned").GetBoolean()); Assert.True(dj.GetProperty("contentRemoved").GetBoolean()); Assert.Equal(2, dj.GetProperty("notes").GetArrayLength());
        Assert.DoesNotContain((await (await s1.GetAsync($"{C}/posts/{post}/comments")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
        // the owner got a warning notification
        var notes = await (await s2.GetAsync("/api/v1/notifications?pageSize=50")).J();
        Assert.Contains(notes.GetProperty("items").EnumerateArray(), n => n.GetProperty("type").GetString() == "warning");
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{C}/reports/{rid}/resolve", new { action = "dismiss" })).StatusCode);
        // a profile report cannot be removed, only dismissed / warned
        var prid = (await pr.J()).ValueKind == System.Text.Json.JsonValueKind.Object ? Guid.Empty : Guid.Empty;
        var prep = (await (await sec.GetAsync($"{C}/reports?status=open&pageSize=100")).J()).GetProperty("items").EnumerateArray().First(r => r.GetProperty("targetType").GetString() == "profile");
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{C}/reports/{prep.GetProperty("id").GetGuid()}/resolve", new { action = "hide" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsJsonAsync($"{C}/reports/{prep.GetProperty("id").GetGuid()}/resolve", new { action = "dismiss" })).StatusCode);
        // history
        Assert.Equal(HttpStatusCode.Forbidden, (await s1.GetAsync($"{C}/moderation-log")).StatusCode);
        var log = (await (await sec.GetAsync($"{C}/moderation-log")).J()).EnumerateArray().Where(l => l.GetProperty("reportId").GetGuid() == rid).Select(l => l.GetProperty("action").GetString()).ToList();
        Assert.Contains("removed", log); Assert.Contains("warned", log); Assert.Contains("noted", log); Assert.Contains("approved", log);
    }

    [Fact] public async Task Blocking_hides_a_user_and_comment_likes_and_reaction_counts_work()
    {
        var sec = await _t.ClientAsync(_t.SecA); var s1 = await _t.ClientAsync(_t.StuA1); var s2 = await _t.ClientAsync(_t.StuA2);
        var post = (await (await sec.PostAsJsonAsync($"{C}/posts", new { text = "block test" })).J()).GetProperty("id").GetGuid();
        var cid = (await (await s2.PostAsJsonAsync($"{C}/posts/{post}/comments", new { text = "from two" })).J()).GetProperty("id").GetGuid();
        // like the comment twice = like then unlike; counts are per comment
        var l1 = await (await s1.PostAsync($"/api/v1/community/comments/{cid}/like", null)).J(); Assert.True(l1.GetProperty("liked").GetBoolean()); Assert.Equal(1, l1.GetProperty("likes").GetInt32());
        var shown = (await (await s1.GetAsync($"{C}/posts/{post}/comments")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == cid);
        Assert.Equal(1, shown.GetProperty("likes").GetInt32()); Assert.True(shown.GetProperty("likedByMe").GetBoolean());
        Assert.False((await (await s1.PostAsync($"/api/v1/community/comments/{cid}/like", null)).J()).GetProperty("liked").GetBoolean());
        Assert.Equal(HttpStatusCode.NotFound, (await s1.PostAsync($"/api/v1/community/comments/{Guid.NewGuid()}/like", null)).StatusCode);
        // reaction counts on the post
        await s1.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "love" });
        await s2.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "love" });
        var rx = (await (await s1.GetAsync($"{C}/posts/{post}")).J()).GetProperty("reactions"); Assert.Equal(2, rx.GetProperty("love").GetInt32());
        // blocking: s1 stops seeing s2's comment; s2 still sees it; self-block is invalid; unblock restores
        Assert.Equal(HttpStatusCode.BadRequest, (await s1.PutAsync($"/api/v1/community/blocks/{_t.StuA1}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await s1.PutAsync($"/api/v1/community/blocks/{_t.StuA2}", null)).StatusCode);
        Assert.DoesNotContain((await (await s1.GetAsync($"{C}/posts/{post}/comments")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
        Assert.Contains((await (await s2.GetAsync($"{C}/posts/{post}/comments")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
        Assert.Equal(HttpStatusCode.OK, (await s1.DeleteAsync($"/api/v1/community/blocks/{_t.StuA2}")).StatusCode);
        Assert.Contains((await (await s1.GetAsync($"{C}/posts/{post}/comments")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
        Assert.Equal(HttpStatusCode.NotFound, (await s1.PutAsync($"/api/v1/community/blocks/{Guid.NewGuid()}", null)).StatusCode);
    }
}
