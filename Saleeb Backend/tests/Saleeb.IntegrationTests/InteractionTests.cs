using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class InteractionTests
{
    private readonly TestApp _t; public InteractionTests(TestApp t) => _t = t;
    private string C => $"/api/v1/families/{_t.FamA}/community";

    private async Task<Guid> Post(HttpClient staff, string text = "hello")
    { var r = await staff.PostAsJsonAsync($"{C}/posts", new { text }); Assert.Equal(HttpStatusCode.Created, r.StatusCode); return (await r.J()).GetProperty("id").GetGuid(); }

    private async Task<(Guid cat, Guid tpl)> Template(HttpClient sec, string scope = "both", bool active = true)
    {
        var c = await sec.PostAsJsonAsync($"{C}/comment-categories", new { nameAr = "فرحان", nameEn = "Happy" + Guid.NewGuid().ToString("N")[..4], emoji = "😊", isActive = active, availabilityScope = scope });
        Assert.Equal(HttpStatusCode.OK, c.StatusCode); var cat = (await c.J()).GetProperty("id").GetGuid();
        var t = await sec.PostAsJsonAsync($"{C}/comment-templates", new { categoryId = cat, textAr = "مبسوط", textEn = "So happy", emoji = "❤️" });
        Assert.Equal(HttpStatusCode.OK, t.StatusCode); return (cat, (await t.J()).GetProperty("id").GetGuid());
    }

    [Fact] public async Task Predefined_comments_are_managed_offered_snapshotted_and_removable()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1); var other = await _t.ClientAsync(_t.StuA2);
        var post = await Post(sec);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{C}/comment-categories", new { nameEn = "x" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{C}/comment-categories")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{C}/comment-categories", new { nameEn = "", nameAr = "" })).StatusCode);
        var (cat, tpl) = await Template(sec);
        var (reelsCat, reelsTpl) = await Template(sec, "reels");
        // a template needs a category of this family
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{C}/comment-templates", new { categoryId = Guid.NewGuid(), textEn = "x" })).StatusCode);
        // the student is offered the community category, not the reels-only one
        var choices = await (await stu.GetAsync($"{C}/interaction/community/{post}/comment-choices")).J();
        var ids = choices.EnumerateArray().Select(c => c.GetProperty("category").GetProperty("id").GetGuid()).ToList();
        Assert.Contains(cat, ids); Assert.DoesNotContain(reelsCat, ids);
        // a reels-only template cannot be posted on a post
        Assert.Equal(HttpStatusCode.BadRequest, (await stu.PostAsJsonAsync($"{C}/interaction/community/{post}/comments/predefined", new { templateId = reelsTpl })).StatusCode);
        var sent = await stu.PostAsJsonAsync($"{C}/interaction/community/{post}/comments/predefined", new { templateId = tpl });
        Assert.Equal(HttpStatusCode.Created, sent.StatusCode); var cj = await sent.J(); var cid = cj.GetProperty("id").GetGuid();
        Assert.Equal("مبسوط ❤️", cj.GetProperty("textAr").GetString()); Assert.Equal("So happy ❤️", cj.GetProperty("textEn").GetString());

        // Mentioning is limited to accepted friends and notifies the selected friend.
        var (senderId, senderPhone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (friendId, friendPhone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (nonFriendId, _) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2);
        var mentionSender = await _t.ClientAsync(phone: senderPhone);
        var friend = await _t.ClientAsync(phone: friendPhone);
        Assert.Equal(HttpStatusCode.BadRequest, (await mentionSender.PostAsJsonAsync($"{C}/interaction/community/{post}/comments/predefined", new { templateId = tpl, mentionUserId = nonFriendId })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await mentionSender.PostAsync($"/api/v1/social/requests/{friendId}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await friend.PostAsync($"/api/v1/social/requests/{senderId}/accept", null)).StatusCode);
        var mentioned = await (await mentionSender.PostAsJsonAsync($"{C}/interaction/community/{post}/comments/predefined", new { templateId = tpl, mentionUserId = friendId })).J();
        Assert.StartsWith("So happy ❤️ @", mentioned.GetProperty("textEn").GetString() ?? "");
        var mentionInbox = await (await friend.GetAsync("/api/v1/notifications?pageSize=50")).J();
        Assert.Contains(mentionInbox.GetProperty("items").EnumerateArray(), n => n.GetProperty("type").GetString() == "mention" && n.GetProperty("bodyEn").GetString()!.Contains("mentioned you in a comment"));

        // editing the template later does not change the sent comment
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{C}/comment-templates/{tpl}", new { categoryId = cat, textAr = "تغيير", textEn = "Changed", emoji = "" })).StatusCode);
        var list = await (await stu.GetAsync($"{C}/posts/{post}/comments")).J();
        Assert.Equal("So happy ❤️", list.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == cid).GetProperty("textEn").GetString());
        // reorder: both templates of a new category
        var t2 = await sec.PostAsJsonAsync($"{C}/comment-templates", new { categoryId = cat, textEn = "Second" }); var tpl2 = (await t2.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{C}/comment-categories/{cat}/templates/order", new[] { tpl2, tpl })).StatusCode);
        var all = (await (await sec.GetAsync($"{C}/comment-templates")).J()).EnumerateArray().Where(x => x.GetProperty("categoryId").GetGuid() == cat).OrderBy(x => x.GetProperty("displayOrder").GetInt32()).Select(x => x.GetProperty("id").GetGuid()).ToList();
        Assert.Equal(new[] { tpl2, tpl }, all);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PutAsJsonAsync($"{C}/comment-categories/{cat}/templates/order", new[] { Guid.NewGuid() })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{C}/comment-categories/order", new[] { reelsCat, cat })).StatusCode);
        // preview as the student would see it
        var prev = await (await sec.GetAsync($"{C}/comment-preview?kind=reel")).J();
        Assert.Contains(prev.EnumerateArray(), c => c.GetProperty("category").GetProperty("id").GetGuid() == reelsCat);
        // removing: another student may not; the author and a moderator may
        var api = $"/api/v1/community/comments/{cid}";
        Assert.Equal(HttpStatusCode.Forbidden, (await other.DeleteAsync(api)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await stu.DeleteAsync(api)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await sec.DeleteAsync(api)).StatusCode);
        var again = await (await stu.PostAsJsonAsync($"{C}/interaction/community/{post}/comments/predefined", new { templateId = tpl })).J();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"/api/v1/community/comments/{again.GetProperty("id").GetGuid()}")).StatusCode);
        // deleting a category takes its templates away
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{C}/comment-categories/{cat}")).StatusCode);
        Assert.DoesNotContain((await (await sec.GetAsync($"{C}/comment-templates")).J()).EnumerateArray(), x => x.GetProperty("categoryId").GetGuid() == cat);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{C}/comment-categories/{reelsCat}")).StatusCode);
        // Unknown reel content is consistently hidden as not found.
        Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"{C}/interaction/reel/{Guid.NewGuid()}/comment-choices")).StatusCode);
    }

    [Fact] public async Task Reactions_and_saves_follow_the_family_settings()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        var post = await Post(sec);
        var r = await stu.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "love" });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        Assert.Equal("love", (await (await stu.GetAsync($"{C}/posts/{post}")).J()).GetProperty("myReaction").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await stu.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "nope" })).StatusCode);
        Assert.Equal(1, (await (await stu.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "clap" })).J()).GetProperty("likes").GetInt32()); // switching keeps one
        Assert.Equal(0, (await (await stu.DeleteAsync($"{C}/interaction/community/{post}/reaction")).J()).GetProperty("likes").GetInt32());
        // save / unsave / list
        Assert.True((await (await stu.PostAsync($"{C}/interaction/community/{post}/save", null)).J()).GetProperty("saved").GetBoolean());
        Assert.Contains((await (await stu.GetAsync($"{C}/interaction/saved")).J()).EnumerateArray(), x => x.GetProperty("contentId").GetGuid() == post);
        Assert.Empty((await (await sec.GetAsync($"{C}/interaction/saved")).J()).EnumerateArray().Where(x => x.GetProperty("contentId").GetGuid() == post)); // only the caller's own
        Assert.False((await (await stu.PostAsync($"{C}/interaction/community/{post}/save", null)).J()).GetProperty("saved").GetBoolean());
        // settings: only managers save; switching a student capability off blocks students
        var cfg = await (await stu.GetAsync($"{C}/interaction/settings")).J(); Assert.True(cfg.GetProperty("communitySave").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{C}/interaction/settings", new { communitySave = false })).StatusCode);
        var off = await sec.PutAsJsonAsync($"{C}/interaction/settings", new { communitySave = false, communityReact = false });
        Assert.Equal(HttpStatusCode.OK, off.StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsync($"{C}/interaction/community/{post}/save", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "like" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = "like" })).StatusCode); // staff are not gated
        // the secretary can not change who may grant; reactions must keep one active
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"{C}/interaction/settings", new { grantRoles = new[] { "servant" } })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PutAsJsonAsync($"{C}/interaction/settings", new { reactions = new[] { new { id = "like", emoji = "👍", active = false } } })).StatusCode);
        await sec.PutAsJsonAsync($"{C}/interaction/settings", new { communitySave = true, communityReact = true });
        await sec.PutAsJsonAsync($"{C}/interaction/community/{post}/reaction", new { reaction = (string?)null });
    }

    [Fact] public async Task Publishing_switches_family_default_and_audit()
    {
        var (sid, phone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(phone: phone);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{C}/publish-state")).StatusCode);
        var ownState = await (await stu.GetAsync($"{C}/publish-self")).J();
        Assert.False(ownState.GetProperty("community").GetBoolean());
        Assert.False(ownState.GetProperty("reels").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{C}/posts", new { text = "x" })).StatusCode);
        // family default: yes for community -> the student may post
        var before = await (await sec.GetAsync($"{C}/publish-default")).J();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{C}/publish-default", new { community = true })).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await stu.PostAsJsonAsync($"{C}/posts", new { text = "allowed by default" })).StatusCode);
        ownState = await (await stu.GetAsync($"{C}/publish-self")).J();
        Assert.True(ownState.GetProperty("community").GetBoolean());
        Assert.False(ownState.GetProperty("reels").GetBoolean());
        var state = (await (await sec.GetAsync($"{C}/publish-state")).J()).EnumerateArray().First(x => x.GetProperty("studentId").GetGuid() == sid);
        Assert.True(state.GetProperty("community").GetBoolean()); Assert.False(state.GetProperty("reels").GetBoolean()); Assert.False(state.GetProperty("explicit").GetBoolean());
        // an own "no" beats the default; only the touched switch changes
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{C}/publish-state/{sid}", new { community = false })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{C}/posts", new { text = "now blocked" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{C}/publish-state/{sid}", new { reels = true, profileContent = true })).StatusCode);
        state = (await (await sec.GetAsync($"{C}/publish-state")).J()).EnumerateArray().First(x => x.GetProperty("studentId").GetGuid() == sid);
        Assert.False(state.GetProperty("community").GetBoolean()); Assert.True(state.GetProperty("reels").GetBoolean()); Assert.True(state.GetProperty("profileContent").GetBoolean()); Assert.True(state.GetProperty("explicit").GetBoolean());
        // the old grant endpoints use the same switches
        Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{C}/publish-grants", new { studentId = sid, kind = "community" })).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await stu.PostAsJsonAsync($"{C}/posts", new { text = "granted" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{C}/publish-grants/{sid}?kind=community")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{C}/posts", new { text = "revoked" })).StatusCode);
        // a servant can not set the family default, a student student can not see any of it
        var serv = await _t.ClientAsync(_t.ServA1);
        Assert.Equal(HttpStatusCode.Forbidden, (await serv.PutAsJsonAsync($"{C}/publish-default", new { community = false })).StatusCode);
        // audit has every real change, with who/what/scope
        var audit = (await (await sec.GetAsync($"{C}/publish-audit")).J()).EnumerateArray().ToList();
        Assert.Contains(audit, a => a.GetProperty("studentId").GetString() == "*" && a.GetProperty("permission").GetString() == "community" && a.GetProperty("next").GetBoolean());
        Assert.Contains(audit, a => a.GetProperty("studentId").GetString() == sid.ToString() && a.GetProperty("permission").GetString() == "profileContent" && a.GetProperty("next").GetBoolean() && a.GetProperty("scope").GetString() == "family");
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{C}/publish-audit")).StatusCode);
        // restore the family default for other tests
        await sec.PutAsJsonAsync($"{C}/publish-default", new { community = before.GetProperty("community").GetBoolean() });
    }

    [Fact] public async Task Reels_feed_is_unified_chronological_and_uses_independent_student_publishing()
    {
        var (sid, phone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var sec = await _t.ClientAsync(_t.SecA);
        var student = await _t.ClientAsync(phone: phone);

        // A Reels grant cannot be substituted by the Community publishing switch.
        Assert.Equal(HttpStatusCode.Forbidden, (await student.PostAsJsonAsync($"{C}/posts", new { text = "not a reel", mediaUrl = "https://cdn.test/a.mp4", kind = "video" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{C}/publish-state/{sid}", new { reels = true, community = false })).StatusCode);
        var videoResponse = await student.PostAsJsonAsync($"{C}/posts", new { text = "Video reel", mediaUrl = "https://cdn.test/a.mp4", kind = "video", durationSeconds = 12 });
        Assert.Equal(HttpStatusCode.Created, videoResponse.StatusCode);
        var videoId = (await videoResponse.J()).GetProperty("id").GetGuid();
        var photoResponse = await student.PostAsJsonAsync($"{C}/posts", new { text = "Photo reel", mediaUrl = "https://cdn.test/a.jpg", kind = "photo" });
        Assert.Equal(HttpStatusCode.Created, photoResponse.StatusCode);
        var photoId = (await photoResponse.J()).GetProperty("id").GetGuid();

        // Sharing is a separate family switch from publishing. Preserve the
        // server-side 403 and return a stable machine-readable reason to clients.
        await sec.PutAsJsonAsync($"{C}/interaction/settings", new { reelsShare = false });
        var disabledShare = await student.PostAsync($"{C}/interaction/reel/{videoId}/share", null);
        Assert.Equal(HttpStatusCode.Forbidden, disabledShare.StatusCode);
        Assert.Equal("interaction_disabled", (await disabledShare.J()).GetProperty("code").GetString());
        await sec.PutAsJsonAsync($"{C}/interaction/settings", new { reelsShare = true });
        Assert.Equal(HttpStatusCode.OK, (await student.PostAsync($"{C}/interaction/reel/{videoId}/share", null)).StatusCode);

        Assert.Equal(HttpStatusCode.Forbidden, (await student.PostAsJsonAsync($"{C}/posts", new { text = "community text" })).StatusCode);

        // The `reel` alias returns both supported media kinds on one DB-paged stream,
        // excludes text posts, and respects newest-first ordering across kinds.
        var page1 = await (await student.GetAsync($"{C}/posts?kind=reel&page=1&pageSize=100")).J();
        var rows = page1.GetProperty("items").EnumerateArray().ToList();
        var video = rows.FindIndex(x => x.GetProperty("id").GetGuid() == videoId);
        var photo = rows.FindIndex(x => x.GetProperty("id").GetGuid() == photoId);
        Assert.True(video >= 0); Assert.True(photo >= 0);
        Assert.All(rows, row => Assert.Contains(row.GetProperty("kind").GetString(), new[] { "video", "photo" }));
        for (var i = 1; i < rows.Count; i++)
            Assert.True(rows[i - 1].GetProperty("createdAt").GetDateTime() >= rows[i].GetProperty("createdAt").GetDateTime());
        var anchored = await (await student.GetAsync($"{C}/posts?kind=reel&aroundId={videoId}&pageSize=1")).J();
        Assert.Equal(videoId, anchored.GetProperty("items")[0].GetProperty("id").GetGuid());
        var videos = await (await student.GetAsync($"{C}/posts?kind=video&pageSize=100")).J();
        Assert.Contains(videos.GetProperty("items").EnumerateArray(), row => row.GetProperty("id").GetGuid() == videoId);
        Assert.DoesNotContain(videos.GetProperty("items").EnumerateArray(), row => row.GetProperty("id").GetGuid() == photoId);
    }

}
