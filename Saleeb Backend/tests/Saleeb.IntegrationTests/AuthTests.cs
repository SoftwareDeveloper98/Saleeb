using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class AuthTests
{
    private readonly TestApp _t; public AuthTests(TestApp t) => _t = t;

    [Fact] public async Task Login_ok_returns_tokens_and_user()
    {
        var c = _t.Factory.CreateClient();
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(_t.StuA1), password = TestApp.Pw });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var j = await r.J();
        Assert.False(string.IsNullOrEmpty(j.GetProperty("accessToken").GetString()));
        Assert.False(string.IsNullOrEmpty(j.GetProperty("refreshToken").GetString()));
        Assert.Equal("student", j.GetProperty("user").GetProperty("role").GetString());
    }

    [Fact] public async Task Phone_is_not_accepted_as_a_login_identifier()
    {
        var c = _t.Factory.CreateClient();
        var phone = _t.PhoneOf(_t.StuA1);
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = phone, password = TestApp.Pw });
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
        var legacyField = await c.PostAsJsonAsync("/api/v1/auth/login", new { identifier = phone, password = TestApp.Pw });
        Assert.Equal(HttpStatusCode.BadRequest, legacyField.StatusCode);
    }

    [Fact] public async Task Wrong_password_is_401_with_problem_details()
    {
        var c = _t.Factory.CreateClient();
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(_t.StuA1), password = "nope-nope-1" });
        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
        var j = await r.J();
        Assert.Equal("invalid_credentials", j.GetProperty("code").GetString());
        Assert.True(j.TryGetProperty("traceId", out _));
    }

    [Fact] public async Task Unknown_user_gets_same_error_as_wrong_password()
    {
        var c = _t.Factory.CreateClient();
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = "39999999999999", password = "whatever-1" });
        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
        Assert.Equal("invalid_credentials", (await r.J()).GetProperty("code").GetString());
    }

    [Fact] public async Task Lockout_after_five_failures()
    {
        var (userId, _) = _t.NewUser(Roles.Student, _t.FamA);
        var nationalId = _t.NationalIdOf(userId);
        var c = _t.Factory.CreateClient();
        for (var i = 0; i < 5; i++) await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId, password = "bad-password-1" });
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId, password = TestApp.Pw });
        Assert.Equal((HttpStatusCode)423, r.StatusCode);
    }

    [Fact] public async Task Every_signed_in_user_can_get_a_personal_qr_code()
    {
        foreach (var userId in new[] { _t.Admin, _t.SecA, _t.ServA1, _t.StuA1 })
        {
            var client = await _t.ClientAsync(userId);
            var response = await client.GetAsync("/api/v1/auth/me/qr");
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            var qr = await response.J();
            Assert.Equal(userId, qr.GetProperty("userId").GetGuid());
            Assert.False(string.IsNullOrWhiteSpace(qr.GetProperty("payload").GetString()));
            Assert.True(qr.GetProperty("expiresAt").GetDateTime() > DateTime.UtcNow);
        }
    }

    [Fact] public async Task Protected_endpoint_without_token_is_401()
    {
        var r = await _t.Factory.CreateClient().GetAsync("/api/v1/auth/me");
        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
    }

    [Fact] public async Task Refresh_rotates_and_reuse_revokes_everything()
    {
        var (userId, _) = _t.NewUser(Roles.Student, _t.FamA);
        var c = _t.Factory.CreateClient();
        var login = await (await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(userId), password = TestApp.Pw })).J();
        var rt1 = login.GetProperty("refreshToken").GetString();
        var r2 = await c.PostAsJsonAsync("/api/v1/auth/refresh", new { refreshToken = rt1 });
        Assert.Equal(HttpStatusCode.OK, r2.StatusCode);
        var rt2 = (await r2.J()).GetProperty("refreshToken").GetString();
        Assert.NotEqual(rt1, rt2);
        // replaying the old token is detected ...
        var reuse = await c.PostAsJsonAsync("/api/v1/auth/refresh", new { refreshToken = rt1 });
        Assert.Equal(HttpStatusCode.Unauthorized, reuse.StatusCode);
        Assert.Equal("token_reused", (await reuse.J()).GetProperty("code").GetString());
        // ... and the legitimate newer token is revoked too
        var after = await c.PostAsJsonAsync("/api/v1/auth/refresh", new { refreshToken = rt2 });
        Assert.Equal(HttpStatusCode.Unauthorized, after.StatusCode);
    }

    [Fact] public async Task Change_password_invalidates_existing_access_tokens()
    {
        var (_, phone) = _t.NewUser(Roles.Student, _t.FamA);
        var c = await _t.ClientAsync(phone: phone);
        Assert.Equal(HttpStatusCode.OK, (await c.GetAsync("/api/v1/auth/me")).StatusCode);
        var r = await c.PostAsJsonAsync("/api/v1/auth/change-password", new { current = TestApp.Pw, next = "NewPassw0rd!", confirm = "NewPassw0rd!" });
        Assert.True(r.IsSuccessStatusCode, await r.Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.Unauthorized, (await c.GetAsync("/api/v1/auth/me")).StatusCode);
    }

    [Fact] public async Task Logout_revokes_refresh_token()
    {
        var (userId, _) = _t.NewUser(Roles.Student, _t.FamA);
        var c = _t.Factory.CreateClient();
        var rt = (await (await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = _t.NationalIdOf(userId), password = TestApp.Pw })).J()).GetProperty("refreshToken").GetString();
        Assert.Equal(HttpStatusCode.NoContent, (await c.PostAsJsonAsync("/api/v1/auth/logout", new { refreshToken = rt })).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await c.PostAsJsonAsync("/api/v1/auth/refresh", new { refreshToken = rt })).StatusCode);
    }

    [Fact] public async Task Deactivating_an_account_rejects_its_cached_access_token_immediately()
    {
        var (id, phone) = _t.NewUser(Roles.Student, _t.FamA);
        var user = await _t.ClientAsync(phone: phone);
        Assert.Equal(HttpStatusCode.OK, (await user.GetAsync("/api/v1/auth/me")).StatusCode);   // warms the auth-state cache
        var admin = await _t.ClientAsync(_t.Admin);
        var r = await admin.PutAsJsonAsync($"/api/v1/accounts/{id}/status", new { active = false });
        Assert.True(r.IsSuccessStatusCode, await r.Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.Unauthorized, (await user.GetAsync("/api/v1/auth/me")).StatusCode);
    }
}
