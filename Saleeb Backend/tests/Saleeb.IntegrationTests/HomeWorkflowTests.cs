using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class HomeWorkflowTests
{
    private readonly TestApp _t; public HomeWorkflowTests(TestApp t) => _t = t;
    private string H => $"/api/v1/families/{_t.FamA}/home";
    private static object Layout(string id) => new { sections = new[] { new { id, type = "custom", enabled = true, titleAr = id, titleEn = id, items = Array.Empty<object>() } } };

    [Fact] public async Task Approval_schedule_unpublish_reset_copy_history_and_picker()
    {
        var admin = await _t.ClientAsync(_t.Admin); var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        // approval required for the family: a secretary cannot publish a plain draft
        Assert.Equal(HttpStatusCode.OK, (await admin.PutAsJsonAsync($"/api/v1/families/{_t.FamA}/content-policy", new { required = true, chain = Array.Empty<string>() })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"/api/v1/families/{_t.FamA}/content-policy", new { required = false, chain = Array.Empty<string>() })).StatusCode);
        try
        {
            Assert.Equal(HttpStatusCode.OK, (await sec.PutAsJsonAsync($"{H}/draft", Layout("wf1"))).StatusCode);
            var wf = await (await sec.GetAsync($"{H}/workflow")).J(); Assert.Equal("draft", wf.GetProperty("status").GetString());
            Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsync($"{H}/publish", null)).StatusCode); // needs approval
            Assert.Equal("submitted", (await (await sec.PostAsync($"{H}/submit", null)).J()).GetProperty("status").GetString());
            Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsync($"{H}/submit", null)).StatusCode);
            // the submitter cannot review their own work; the administrator can
            Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{H}/review", new { decision = "approve" })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{H}/review", new { decision = "nonsense" })).StatusCode);
            var rj = await (await admin.PostAsJsonAsync($"{H}/review", new { decision = "requestChanges", comment = "fix title" })).J();
            Assert.Equal("draft", rj.GetProperty("status").GetString()); Assert.Equal("fix title", rj.GetProperty("notes")[0].GetProperty("text").GetString());
            await sec.PostAsync($"{H}/submit", null);
            Assert.Equal("approved", (await (await admin.PostAsJsonAsync($"{H}/review", new { decision = "approve" })).J()).GetProperty("status").GetString());
            // an edit after approval goes back to draft; re-approve then publish
            await sec.PutAsJsonAsync($"{H}/draft", Layout("wf2"));
            Assert.Equal("draft", (await (await sec.GetAsync($"{H}/workflow")).J()).GetProperty("status").GetString());
            await sec.PostAsync($"{H}/submit", null); await admin.PostAsJsonAsync($"{H}/review", new { decision = "approve" });

            // schedule in the future, then cancel; nothing went live
            var at = DateTime.UtcNow.AddHours(2);
            var sj = await (await sec.PostAsJsonAsync($"{H}/schedule", new { at })).J(); Assert.Equal("scheduled", sj.GetProperty("status").GetString()); Assert.NotEqual(System.Text.Json.JsonValueKind.Null, sj.GetProperty("scheduledAt").ValueKind);
            var cj = await (await sec.DeleteAsync($"{H}/schedule")).J(); Assert.Equal("approved", cj.GetProperty("status").GetString()); Assert.Equal(System.Text.Json.JsonValueKind.Null, cj.GetProperty("scheduledAt").ValueKind);
            Assert.Equal(HttpStatusCode.OK, (await sec.PostAsync($"{H}/publish", null)).StatusCode);
            var live = await (await stu.GetAsync($"{H}/me")).J(); Assert.Equal("wf2", live.GetProperty("sections").EnumerateArray().First().GetProperty("id").GetString());

            // history entries carry the layout for previews
            var hist = (await (await sec.GetAsync($"{H}/history")).J()).GetProperty("items").EnumerateArray().First();
            var item = await (await sec.GetAsync($"{H}/history/{hist.GetProperty("id").GetGuid()}")).J();
            Assert.Equal("wf2", item.GetProperty("sections")[0].GetProperty("id").GetString());

            // unpublish takes it down
            Assert.Equal("draft", (await (await sec.PostAsync($"{H}/unpublish", null)).J()).GetProperty("status").GetString());
            Assert.Equal(0, (await (await stu.GetAsync($"{H}/me")).J()).GetProperty("sections").GetArrayLength());

            // reset / copy
            Assert.Equal(HttpStatusCode.OK, (await sec.PostAsync($"{H}/reset", null)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{H}/copy-from/{_t.FamB}", null)).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsync($"{H}/copy-from/{_t.FamA}", null)).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await admin.PostAsync($"{H}/copy-from/{_t.FamB}", null)).StatusCode);

            // featured picker
            var users = await (await sec.GetAsync($"/api/v1/home/options?source=users")).J();
            Assert.Contains(users.EnumerateArray(), u => u.GetProperty("id").GetGuid() == _t.StuA1);
            Assert.Equal(HttpStatusCode.BadRequest, (await sec.GetAsync($"/api/v1/home/options?source=nope")).StatusCode);
            var res = await (await sec.GetAsync($"/api/v1/home/resolve?source=users&refId={_t.StuA1}")).J(); Assert.Equal($"/shared/profile/{_t.StuA1}", res.GetProperty("route").GetString());
            Assert.Equal(HttpStatusCode.NoContent, (await sec.GetAsync($"/api/v1/home/resolve?source=users&refId={Guid.NewGuid()}")).StatusCode);
        }
        finally { await admin.PutAsJsonAsync($"/api/v1/families/{_t.FamA}/content-policy", new { required = false, chain = Array.Empty<string>() }); }
    }
}
