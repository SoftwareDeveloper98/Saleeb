using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Claims;
using System.Text;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.IdentityModel.Tokens;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class OpsHardeningTests
{
    private readonly TestApp _t;
    public OpsHardeningTests(TestApp t) => _t = t;

    /// <summary>Second host reusing the fixture's SQLite database with extra configuration overrides.</summary>
    private sealed class OverrideFactory : WebApplicationFactory<Program>
    {
        private readonly Dictionary<string, string?> _settings;
        public OverrideFactory(Dictionary<string, string?> settings) => _settings = settings;

        protected override void ConfigureWebHost(IWebHostBuilder builder) =>
            builder.ConfigureAppConfiguration((_, cfg) => cfg.AddInMemoryCollection(_settings));
    }

    private static string? CorrelationHeader(HttpResponseMessage r) =>
        r.Headers.TryGetValues("X-Correlation-Id", out var values) ? Assert.Single(values) : null;

    [Fact]
    public async Task Correlation_header_is_present_on_every_response_and_matches_problem_trace_id()
    {
        var anon = _t.Factory.CreateClient();
        var ok = await anon.GetAsync("/health/live");
        Assert.Equal(HttpStatusCode.OK, ok.StatusCode);
        var okId = CorrelationHeader(ok);
        Assert.False(string.IsNullOrWhiteSpace(okId));

        var bad = await anon.PostAsJsonAsync("/api/v1/auth/login", new { identifier = "no-such-account", password = "wrong" });
        Assert.Equal(HttpStatusCode.Unauthorized, bad.StatusCode);
        Assert.Equal("application/problem+json", bad.Content.Headers.ContentType?.MediaType);
        var problem = await bad.J();
        var traceId = problem.GetProperty("traceId").GetString();
        Assert.False(string.IsNullOrWhiteSpace(traceId));
        Assert.Equal(traceId, CorrelationHeader(bad));

        // Model-state validation responses carry the same content type, traceId and header.
        var validation = await anon.PostAsJsonAsync("/api/v1/auth/login", new { identifier = "", password = "" });
        Assert.Equal(HttpStatusCode.BadRequest, validation.StatusCode);
        Assert.Equal("application/problem+json", validation.Content.Headers.ContentType?.MediaType);
        var validationTrace = (await validation.J()).GetProperty("traceId").GetString();
        Assert.False(string.IsNullOrWhiteSpace(validationTrace));
        Assert.Equal(validationTrace, CorrelationHeader(validation));
    }

    [Fact]
    public async Task Missing_token_challenge_is_a_401_problem_response()
    {
        var r = await _t.Factory.CreateClient().GetAsync("/api/v1/auth/me");
        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
        Assert.Equal("application/problem+json", r.Content.Headers.ContentType?.MediaType);
        var j = await r.J();
        Assert.Equal(401, j.GetProperty("status").GetInt32());
        Assert.Equal("unauthorized", j.GetProperty("code").GetString());
        Assert.Equal(j.GetProperty("traceId").GetString(), CorrelationHeader(r));
        Assert.Equal("Bearer", Assert.Single(r.Headers.WwwAuthenticate).ToString());
    }

    [Fact]
    public async Task Invalid_token_challenge_is_a_401_problem_response()
    {
        var c = _t.Factory.CreateClient();
        c.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", "not-a-jwt");
        var r = await c.GetAsync("/api/v1/auth/me");
        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
        Assert.Equal("application/problem+json", r.Content.Headers.ContentType?.MediaType);
        var j = await r.J();
        Assert.Equal("invalid_token", j.GetProperty("code").GetString());
        Assert.Equal(j.GetProperty("traceId").GetString(), CorrelationHeader(r));
        Assert.Contains("invalid_token", Assert.Single(r.Headers.WwwAuthenticate).ToString());
    }

    [Fact]
    public async Task Expired_token_challenge_reports_token_expired()
    {
        using var scope = _t.Factory.Services.CreateScope();
        var cfg = scope.ServiceProvider.GetRequiredService<IConfiguration>();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var user = await db.Users.AsNoTracking().SingleAsync(u => u.Id == _t.StuA1);
        var claims = new[]
        {
            new Claim(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
            new Claim(ClaimTypes.Role, user.Role),
            new Claim("cv", user.CredentialVersion.ToString()),
            new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N")),
        };
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(cfg["Jwt:SigningKey"]!));
        var token = new JwtSecurityTokenHandler().WriteToken(new JwtSecurityToken(
            cfg["Jwt:Issuer"], cfg["Jwt:Audience"], claims,
            notBefore: DateTime.UtcNow.AddMinutes(-20), expires: DateTime.UtcNow.AddMinutes(-10),
            signingCredentials: new SigningCredentials(key, SecurityAlgorithms.HmacSha256)));

        var c = _t.Factory.CreateClient();
        c.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
        var r = await c.GetAsync("/api/v1/auth/me");
        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
        Assert.Equal("application/problem+json", r.Content.Headers.ContentType?.MediaType);
        var j = await r.J();
        Assert.Equal("token_expired", j.GetProperty("code").GetString());
        Assert.Equal(j.GetProperty("traceId").GetString(), CorrelationHeader(r));
        Assert.Contains("expired", Assert.Single(r.Headers.WwwAuthenticate).ToString(), StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public async Task Forbidden_policy_failure_is_a_403_problem_response()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var r = await sec.PutAsJsonAsync("/api/v1/branding", new { name = "x", subtitle = "y" });
        Assert.Equal(HttpStatusCode.Forbidden, r.StatusCode);
        Assert.Equal("application/problem+json", r.Content.Headers.ContentType?.MediaType);
        var j = await r.J();
        Assert.Equal(403, j.GetProperty("status").GetInt32());
        Assert.Equal("forbidden", j.GetProperty("code").GetString());
        Assert.Equal(j.GetProperty("traceId").GetString(), CorrelationHeader(r));
    }

    [Fact]
    public async Task Rate_limit_rejection_is_problem_json_with_retry_after()
    {
        using var factory = new OverrideFactory(new Dictionary<string, string?> { ["RateLimit:AuthPerMinute"] = "1" });
        var c = factory.CreateClient();
        var phone = _t.PhoneOf(_t.StuA1);
        var first = await c.PostAsJsonAsync("/api/v1/auth/login", new { identifier = phone, password = TestApp.Pw });
        Assert.Equal(HttpStatusCode.OK, first.StatusCode);

        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { identifier = phone, password = TestApp.Pw });
        Assert.Equal((HttpStatusCode)429, r.StatusCode);
        Assert.Equal("application/problem+json", r.Content.Headers.ContentType?.MediaType);
        var j = await r.J();
        Assert.Equal(429, j.GetProperty("status").GetInt32());
        Assert.Equal("rate_limited", j.GetProperty("code").GetString());
        Assert.Equal(j.GetProperty("traceId").GetString(), CorrelationHeader(r));
        Assert.True(r.Headers.TryGetValues("Retry-After", out var retryValues));
        var retry = Assert.Single(retryValues);
        Assert.True(int.TryParse(retry, out var seconds) && seconds >= 1 && seconds <= 60, retry);
    }

    [Fact]
    public async Task Ready_health_check_fails_when_storage_path_is_a_file()
    {
        var file = Path.Combine(Path.GetTempPath(), "saleeb-storage-probe-" + Guid.NewGuid().ToString("N") + ".tmp");
        await File.WriteAllTextAsync(file, "not a directory");
        try
        {
            using var factory = new OverrideFactory(new Dictionary<string, string?> { ["Storage:Path"] = file });
            var c = factory.CreateClient();
            Assert.Equal(HttpStatusCode.OK, (await c.GetAsync("/health/live")).StatusCode);
            Assert.Equal(HttpStatusCode.ServiceUnavailable, (await c.GetAsync("/health/ready")).StatusCode);
        }
        finally { File.Delete(file); }
    }

    [Fact]
    public async Task Api_writes_are_audit_stamped_from_the_authenticated_caller()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var created = await sec.PostAsJsonAsync($"/api/v1/families/{_t.FamA}/shop/categories",
            new { nameAr = "فئة", nameEn = "Audit" + Guid.NewGuid().ToString("N")[..6], order = 1 });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        var id = (await created.J()).GetProperty("id").GetGuid();

        using (var scope = _t.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var row = await db.ShopCategories.AsNoTracking().SingleAsync(x => x.Id == id);
            Assert.Equal(_t.SecA, row.CreatedBy);
            Assert.Null(row.UpdatedBy);
        }

        var admin = await _t.ClientAsync(_t.Admin);
        var deleted = await admin.DeleteAsync($"/api/v1/families/{_t.FamA}/shop/categories/{id}");
        Assert.Equal(HttpStatusCode.NoContent, deleted.StatusCode);

        using (var scope = _t.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var row = await db.ShopCategories.IgnoreQueryFilters().AsNoTracking().SingleAsync(x => x.Id == id);
            Assert.True(row.IsDeleted);
            Assert.Equal(_t.SecA, row.CreatedBy);
            Assert.Equal(_t.Admin, row.UpdatedBy);
            Assert.NotNull(row.UpdatedAt);
        }
    }
}
