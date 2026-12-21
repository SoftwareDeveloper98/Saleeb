using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class ContentPolicyAuditTests
{
    private readonly TestApp _t; public ContentPolicyAuditTests(TestApp t) => _t = t;

    [Fact] public async Task Changing_the_policy_is_audited_and_the_trail_is_readable_by_managers_only()
    {
        var admin = await _t.ClientAsync(_t.Admin); var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        var url = $"/api/v1/families/{_t.FamA}/content-policy";
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync(url, new { required = true, chain = new[] { "secretary" } })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await admin.PutAsJsonAsync(url, new { required = true, chain = new[] { "assistant_secretary", "secretary" } })).StatusCode);
        var rows = await (await sec.GetAsync(url + "/audit?kind=homeLayout")).J();
        Assert.Contains(rows.EnumerateArray(), r => r.GetProperty("action").GetString() == "policy_change" && r.GetProperty("to").GetString() == "assistant_secretary>secretary");
        Assert.NotEqual(HttpStatusCode.OK, (await stu.GetAsync(url + "/audit")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await admin.PutAsJsonAsync(url, new { required = false, chain = Array.Empty<string>() })).StatusCode);
    }
}
