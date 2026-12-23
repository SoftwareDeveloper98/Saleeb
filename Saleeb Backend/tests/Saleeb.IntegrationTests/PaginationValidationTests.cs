using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class PaginationValidationTests
{
    private readonly TestApp _t; public PaginationValidationTests(TestApp t) => _t = t;

    [Fact] public async Task Paged_response_has_full_envelope_and_is_paged_in_the_database()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var j = await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&page=1&pageSize=2")).J();
        foreach (var f in new[] { "items", "page", "pageSize", "totalCount", "totalPages", "hasNext", "hasPrevious" }) Assert.True(j.TryGetProperty(f, out _), f);
        Assert.Equal(2, j.GetProperty("items").GetArrayLength());
        Assert.True(j.GetProperty("totalCount").GetInt32() >= 3);
        Assert.True(j.GetProperty("hasNext").GetBoolean()); Assert.False(j.GetProperty("hasPrevious").GetBoolean());
        Assert.Equal((int)Math.Ceiling(j.GetProperty("totalCount").GetInt32() / 2.0), j.GetProperty("totalPages").GetInt32());
        var j2 = await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&page=2&pageSize=2")).J();
        Assert.True(j2.GetProperty("hasPrevious").GetBoolean());
        var first = j.GetProperty("items").EnumerateArray().Select(x => x.GetProperty("id").GetGuid());
        var second = j2.GetProperty("items").EnumerateArray().Select(x => x.GetProperty("id").GetGuid());
        Assert.Empty(first.Intersect(second));
    }

    [Fact] public async Task Page_beyond_the_end_is_empty_not_an_error()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var j = await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&page=999&pageSize=10")).J();
        Assert.Equal(0, j.GetProperty("items").GetArrayLength()); Assert.False(j.GetProperty("hasNext").GetBoolean());
    }

    [Theory] [InlineData("pageSize=101")] [InlineData("pageSize=0")] [InlineData("page=0")] [InlineData("page=-1")] [InlineData("pageSize=abc")]
    public async Task Invalid_paging_parameters_are_400_with_field_errors(string qs)
    {
        var c = await _t.ClientAsync(_t.SecA);
        var r = await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&{qs}");
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
        var j = await r.J(); Assert.True(j.TryGetProperty("errors", out _)); Assert.True(j.TryGetProperty("traceId", out _));
    }

    [Fact] public async Task Search_is_applied_server_side_and_wildcards_are_escaped()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var j = await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&q=A1b")).J();
        Assert.Equal(1, j.GetProperty("totalCount").GetInt32());
        var w = await (await c.GetAsync($"/api/v1/students?familyId={_t.FamA}&q=%25")).J(); // a literal '%' must not match everything
        Assert.Equal(0, w.GetProperty("totalCount").GetInt32());
    }

    [Fact] public async Task Unknown_sort_key_is_400_and_known_sort_works()
    {
        var c = await _t.ClientAsync();
        Assert.Equal(HttpStatusCode.BadRequest, (await c.GetAsync("/api/v1/accounts?sort=passwordHash")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync("/api/v1/accounts?sort=fullName&dir=desc")).StatusCode);
    }

    [Fact] public async Task Validation_errors_use_the_common_error_shape()
    {
        var c = _t.Factory.CreateClient();
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = "", password = "" });
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
        var j = await r.J();
        Assert.Equal(400, j.GetProperty("status").GetInt32());
        Assert.Equal("validation", j.GetProperty("code").GetString());
        Assert.True(j.GetProperty("errors").EnumerateObject().Any());
    }

    [Fact] public async Task Malformed_json_is_400_not_500()
    {
        var c = await _t.ClientAsync(_t.SecA);
        var r = await c.PostAsync($"/api/v1/families/{_t.FamA}/stages", new StringContent("{bad json", System.Text.Encoding.UTF8, "application/json"));
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
    }

    [Fact] public async Task Unknown_route_is_404_and_bad_guid_is_404()
    {
        var c = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync("/api/v1/nothing-here")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync("/api/v1/families/not-a-guid")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await c.GetAsync($"/api/v1/families/{Guid.NewGuid()}")).StatusCode);
    }

    [Fact] public async Task Stage_crud_validates_and_dates_are_iso_utc()
    {
        var c = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.BadRequest, (await c.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/stages", new { name = "" })).StatusCode);
        var all = await (await c.GetAsync($"/api/v1/families/{_t.FamA}/stages")).J();
        var j = await (await c.GetAsync($"/api/v1/accounts?pageSize=5")).J();
        var dates = j.GetProperty("items").EnumerateArray().SelectMany(i => i.EnumerateObject()).Where(p => p.Name.EndsWith("At") && p.Value.ValueKind == System.Text.Json.JsonValueKind.String).Select(p => p.Value.GetString()!).ToList();
        Assert.NotEmpty(dates);
        Assert.All(dates, d => Assert.Matches(@"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?Z$", d));
    }

    [Fact] public async Task Health_endpoints_respond_without_auth()
    {
        var c = _t.Factory.CreateClient();
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync("/health/live")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync("/health/ready")).StatusCode);
    }

    [Fact] public async Task Swagger_document_lists_the_api()
    {
        var j = await (await _t.Factory.CreateClient().GetAsync("/swagger/v1/swagger.json")).J();
        var paths = j.GetProperty("paths").EnumerateObject().Select(p => p.Name).ToList();
        var ops = j.GetProperty("paths").EnumerateObject().Sum(p => p.Value.EnumerateObject().Count());
        Assert.True(ops > 120, ops.ToString());
        Assert.Contains("/api/v1/auth/login", paths);
        Assert.Contains("/api/v1/families/{familyId}/shop/me/orders", paths);
        Assert.Contains("/api/v1/families/{familyId}/gamification/leaderboard", paths);

        foreach (var route in new[] { "/api/v1/accounts/import/preview", "/api/v1/accounts/import" })
        {
            var uploadSchema = j.GetProperty("paths").GetProperty(route).GetProperty("post")
                .GetProperty("requestBody").GetProperty("content")
                .GetProperty("multipart/form-data").GetProperty("schema");
            Assert.Equal("binary", uploadSchema.GetProperty("properties").GetProperty("file")
                .GetProperty("format").GetString());
        }
    }
}
