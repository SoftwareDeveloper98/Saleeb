using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class ReelsTests
{
    private readonly TestApp _t; public ReelsTests(TestApp t) => _t = t;
    private string C => $"/api/v1/families/{_t.FamA}/community";

    [Fact] public async Task A_reel_is_a_video_post_with_reaction_save_and_share_counter()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1); var other = await _t.ClientAsync(_t.StuA2); var secB = await _t.ClientAsync(_t.SecB);
        var cr = await sec.PostAsJsonAsync($"{C}/posts", new { kind = "video", text = "Reel title\nabout", mediaUrl = "/media/x.mp4" });
        Assert.Equal(HttpStatusCode.Created, cr.StatusCode); var id = (await cr.J()).GetProperty("id").GetGuid();
        var textPost = await sec.PostAsJsonAsync($"{C}/posts", new { kind = "text", text = "plain" }); var tid = (await textPost.J()).GetProperty("id").GetGuid();

        Assert.Equal(HttpStatusCode.OK, (await stu.PutAsJsonAsync($"{C}/interaction/reel/{id}/reaction", new { reaction = "love" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stu.PutAsJsonAsync($"{C}/interaction/reel/{tid}/reaction", new { reaction = "love" })).StatusCode); // a text post is not a reel
        Assert.True((await (await stu.PostAsync($"{C}/interaction/reel/{id}/save", null)).J()).GetProperty("saved").GetBoolean());
        Assert.Equal(1, (await (await stu.PostAsync($"{C}/interaction/reel/{id}/share", null)).J()).GetProperty("shares").GetInt32());
        Assert.Equal(2, (await (await other.PostAsync($"{C}/interaction/reel/{id}/share", null)).J()).GetProperty("shares").GetInt32());
        Assert.Equal(HttpStatusCode.NotFound, (await secB.PostAsync($"{C}/interaction/reel/{id}/share", null)).StatusCode); // another family

        var list = await (await stu.GetAsync($"{C}/posts?kind=video&pageSize=100")).J();
        var mine = list.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == id);
        Assert.Equal(2, mine.GetProperty("shares").GetInt32()); Assert.True(mine.GetProperty("savedByMe").GetBoolean()); Assert.Equal("love", mine.GetProperty("myReaction").GetString());
        var otherList = await (await other.GetAsync($"{C}/posts?kind=video&pageSize=100")).J();
        Assert.False(otherList.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == id).GetProperty("savedByMe").GetBoolean());
        Assert.Contains((await (await stu.GetAsync($"{C}/interaction/saved?kind=reel")).J()).EnumerateArray(), x => x.GetProperty("contentId").GetGuid() == id);
        await sec.DeleteAsync($"{C}/posts/{id}"); await sec.DeleteAsync($"{C}/posts/{tid}");
    }
}
