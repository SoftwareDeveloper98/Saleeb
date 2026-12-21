using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class OnboardingTests
{
    private readonly TestApp _t; public OnboardingTests(TestApp t) => _t = t;

    [Fact] public async Task Admin_edits_a_draft_publishes_it_and_anyone_reads_it_without_signing_in()
    {
        var admin = await _t.ClientAsync(_t.Admin); var sec = await _t.ClientAsync(_t.SecA); var anon = _t.Anonymous();
        var cfg = new { revision = 3, seasonalEnabled = true, settings = new { skipVisible = true }, pages = new[] { new { id = "p1", enabled = true, titleAr = "أ", titleEn = "A" } } };
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync("/api/v1/onboarding/draft", cfg)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync("/api/v1/onboarding/draft", new { nope = 1 })).StatusCode);
        var d = await (await admin.PutAsJsonAsync("/api/v1/onboarding/draft", cfg)).J(); Assert.True(d.GetProperty("hasChanges").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync("/api/v1/onboarding/publish", null)).StatusCode);
        var pub = await admin.PostAsync("/api/v1/onboarding/publish", null); Assert.Equal(HttpStatusCode.OK, pub.StatusCode);
        var read = await anon.GetAsync("/api/v1/onboarding"); Assert.Equal(HttpStatusCode.OK, read.StatusCode);
        Assert.Equal("p1", (await read.J()).GetProperty("pages")[0].GetProperty("id").GetString());
        var after = await (await admin.GetAsync("/api/v1/onboarding/draft")).J(); Assert.False(after.GetProperty("hasChanges").GetBoolean());
        // edit again, discard, then reset to the shipped default
        await admin.PutAsJsonAsync("/api/v1/onboarding/draft", new { revision = 4, pages = new[] { new { id = "p2" } } });
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync("/api/v1/onboarding/draft")).StatusCode);
        Assert.Equal("p1", (await (await anon.GetAsync("/api/v1/onboarding")).J()).GetProperty("pages")[0].GetProperty("id").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PostAsync("/api/v1/onboarding/reset", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await anon.GetAsync("/api/v1/onboarding")).StatusCode);
    }
}
