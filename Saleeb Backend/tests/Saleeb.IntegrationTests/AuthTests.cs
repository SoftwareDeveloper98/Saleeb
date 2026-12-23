using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Saleeb.Domain;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Features;
using Saleeb.Infrastructure.Persistence;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class AuthTests
{
    private readonly TestApp _t; public AuthTests(TestApp t) => _t = t;

    [Fact] public async Task Registration_team_catalogs_are_public_and_searchable()
    {
        var client = _t.Anonymous();
        var egyptian = await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/teams?category=egyptian");
        var international = await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/teams?category=international");
        var searched = await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/teams?category=egyptian&search=Ahly");
        var searchedArabic = await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/teams?category=egyptian&search=الأهلي");
        Assert.NotNull(egyptian); Assert.NotNull(international); Assert.NotNull(searched); Assert.NotNull(searchedArabic);
        Assert.Equal(35, egyptian!.Length);
        Assert.Equal("Al Ahly", egyptian[0].GetProperty("name").GetString());
        Assert.Equal("Zamalek", egyptian[1].GetProperty("name").GetString());
        foreach (var club in new[]
        {
            "Abu Qir Fertilizers", "Asyut Petroleum", "Eastern Company", "El Qanah SC",
            "El Mansoura SC", "El Olympi", "Tersana SC"
        })
            Assert.Contains(egyptian, team => team.GetProperty("name").GetString() == club);
        Assert.All(egyptian, team =>
        {
            Assert.False(string.IsNullOrWhiteSpace(team.GetProperty("nameAr").GetString()));
            Assert.False(string.IsNullOrWhiteSpace(team.GetProperty("countryAr").GetString()));
        });
        var ahly = Assert.Single(egyptian, team => team.GetProperty("name").GetString() == "Al Ahly");
        Assert.Contains(egyptian, team => team.GetProperty("nameAr").GetString() == "الأهلي");
        var ahlyLogoUrl = ahly.GetProperty("logoUrl").GetString();
        Assert.Equal($"assets/football/clubs/{ahly.GetProperty("id").GetGuid():D}.webp", ahlyLogoUrl);
        var logoResponse = await client.GetAsync($"/api/v1/{ahlyLogoUrl}");
        Assert.Equal(HttpStatusCode.OK, logoResponse.StatusCode);
        Assert.Equal("image/webp", logoResponse.Content.Headers.ContentType?.MediaType);
        Assert.Contains("max-age=86400", logoResponse.Headers.CacheControl?.ToString());
        Assert.Equal(150, international!.Length);
        Assert.Equal("Real Madrid", international[0].GetProperty("name").GetString());
        Assert.Equal("FC Barcelona", international[1].GetProperty("name").GetString());
        Assert.Equal("Bayern München", international[2].GetProperty("name").GetString());
        Assert.All(international, team =>
        {
            Assert.Equal("club", team.GetProperty("kind").GetString());
            Assert.False(string.IsNullOrWhiteSpace(team.GetProperty("nameAr").GetString()));
            Assert.False(string.IsNullOrWhiteSpace(team.GetProperty("countryAr").GetString()));
        });
        Assert.Contains(international, team => team.GetProperty("name").GetString() == "Real Madrid");
        Assert.Contains(international, team => team.GetProperty("name").GetString() == "Flamengo RJ");
        Assert.Contains(international, team => team.GetProperty("name").GetString() == "Mamelodi Sundowns");
        Assert.DoesNotContain(international, team => team.GetProperty("country").GetString() == "Egypt");
        var premierLeagueClubs = new[]
        {
            "Arsenal FC", "Aston Villa FC", "AFC Bournemouth", "Brentford FC", "Brighton & Hove Albion FC",
            "Chelsea FC", "Coventry City FC", "Crystal Palace FC", "Everton FC", "Fulham FC",
            "Hull City AFC", "Ipswich Town FC", "Leeds United FC", "Liverpool FC", "Manchester City FC",
            "Manchester United FC", "Newcastle United FC", "Nottingham Forest FC", "Sunderland AFC", "Tottenham Hotspur FC"
        };
        foreach (var club in premierLeagueClubs)
            Assert.Contains(international, team => team.GetProperty("name").GetString() == club);
        Assert.Contains(searched!, team => team.GetProperty("name").GetString() == "Al Ahly");
        Assert.Contains(searchedArabic!, team => team.GetProperty("nameAr").GetString() == "الأهلي");
    }

    [Fact] public async Task Registration_requires_valid_choices_from_both_football_catalogs()
    {
        var client = _t.Anonymous();
        var grade = (await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/grades"))!.First().GetProperty("id").GetGuid();
        var egyptianTeam = (await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/teams?category=egyptian"))!.First().GetProperty("id").GetGuid();
        var internationalTeam = (await client.GetFromJsonAsync<JsonElement[]>("/api/v1/auth/teams?category=international"))!.First().GetProperty("id").GetGuid();
        var missing = await client.PostAsJsonAsync("/api/v1/auth/register", new { fullName = "Test Full Name Student", phone = "01099990001", password = TestApp.Pw, gradeId = grade });
        Assert.Equal(HttpStatusCode.BadRequest, missing.StatusCode);
        var invalidNationalId = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "Test Full Name Student", phone = "01099990005", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = egyptianTeam, internationalFootballTeamId = internationalTeam,
            nationalId = "123", fatherPhone = "01099990052", motherPhone = "01099990053",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = false, outsideArea = false
        });
        Assert.Equal(HttpStatusCode.BadRequest, invalidNationalId.StatusCode);

        var registered = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "Test Full Name Student", phone = "01099990002", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = egyptianTeam, internationalFootballTeamId = internationalTeam,
            nationalId = "30101010000001", fatherPhone = "01099990012", motherPhone = "01099990013",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = true, outsideArea = false,
            whatsAppPhone = "01099990014", registrationNotes = "Test registration"
        });
        Assert.Equal(HttpStatusCode.Created, registered.StatusCode);
        var registeredBody = await registered.Content.ReadFromJsonAsync<JsonElement>();
        var registeredId = registeredBody.GetProperty("user").GetProperty("id").GetGuid();
        client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", registeredBody.GetProperty("accessToken").GetString());
        var accountDetails = await client.GetFromJsonAsync<JsonElement>($"/api/v1/accounts/{registeredId}");
        Assert.Equal("01099990014", accountDetails!.GetProperty("whatsAppPhone").GetString());
        Assert.False(accountDetails.GetProperty("outsideArea").GetBoolean());
        Assert.Equal("Test registration", accountDetails.GetProperty("registrationNotes").GetString());
        using var scope = _t.Factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var created = db.Users.Single(user => user.Phone == "01099990002");
        Assert.Equal(egyptianTeam, created.EgyptianFootballTeamId);
        Assert.Equal(internationalTeam, created.InternationalFootballTeamId);
        Assert.Equal("30101010000001", created.NationalId);
        Assert.Equal("01099990012", created.FatherPhone);
        Assert.Equal("01099990013", created.MotherPhone);
        Assert.Equal("01099990014", created.WhatsAppPhone);
        Assert.Equal("Father Mark", created.ConfessionFather);
        Assert.Equal("St Mark Church", created.ConfessionChurch);
        Assert.True(created.IsDeacon);
        Assert.False(created.OutsideArea);
        Assert.Equal("Test registration", created.RegistrationNotes);

        var fatherOnly = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "Father Contact Only Student", phone = "01099990006", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = egyptianTeam, internationalFootballTeamId = internationalTeam,
            nationalId = "30101010000004", fatherPhone = "01099990062", motherPhone = "",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = false, outsideArea = false
        });
        Assert.Equal(HttpStatusCode.Created, fatherOnly.StatusCode);
        var motherOnly = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "Mother Contact Only Student", phone = "01099990007", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = egyptianTeam, internationalFootballTeamId = internationalTeam,
            nationalId = "30101010000005", fatherPhone = "", motherPhone = "01099990072",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = false, outsideArea = false
        });
        Assert.Equal(HttpStatusCode.Created, motherOnly.StatusCode);
        var noParentContact = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "No Contact Student", phone = "01099990008", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = egyptianTeam, internationalFootballTeamId = internationalTeam,
            nationalId = "30101010000006", fatherPhone = "", motherPhone = "",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = false, outsideArea = false
        });
        Assert.Equal(HttpStatusCode.BadRequest, noParentContact.StatusCode);
        Assert.Contains("Please provide at least one parent/guardian mobile number.", await noParentContact.Content.ReadAsStringAsync());

        var invalidEgyptianChoice = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "Test Full Name Two", phone = "01099990003", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = internationalTeam, internationalFootballTeamId = internationalTeam,
            nationalId = "30101010000002", fatherPhone = "01099990022", motherPhone = "01099990023",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = false, outsideArea = false
        });
        Assert.Equal(HttpStatusCode.BadRequest, invalidEgyptianChoice.StatusCode);

        var nationalTeamId = db.FootballTeams.Single(team => team.Kind == "national_team").Id;
        var invalidNationalTeamChoice = await client.PostAsJsonAsync("/api/v1/auth/register", new
        {
            fullName = "Test Full Name Three", phone = "01099990004", password = TestApp.Pw, gradeId = grade,
            egyptianFootballTeamId = egyptianTeam, internationalFootballTeamId = nationalTeamId,
            nationalId = "30101010000003", fatherPhone = "01099990032", motherPhone = "01099990033",
            confessionFather = "Father Mark", confessionChurch = "St Mark Church", isDeacon = false, outsideArea = false
        });
        Assert.Equal(HttpStatusCode.BadRequest, invalidNationalTeamChoice.StatusCode);
    }

    [Fact] public async Task Final_team_results_notify_winners_losers_and_draws_once()
    {
        using var scope = _t.Factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var ahly = db.FootballTeams.Single(team => team.Category == "egyptian" && team.Name == "Al Ahly");
        var zamalek = db.FootballTeams.Single(team => team.Category == "egyptian" && team.Name == "Zamalek");
        var international = db.FootballTeams.First(team => team.Category == "international");
        var (winnerUserId, _) = _t.NewUser(Roles.Student);
        var (loserUserId, _) = _t.NewUser(Roles.Student);
        var winnerUser = db.Users.Single(user => user.Id == winnerUserId);
        winnerUser.EgyptianFootballTeamId = ahly.Id;
        winnerUser.InternationalFootballTeamId = international.Id;
        var loserUser = db.Users.Single(user => user.Id == loserUserId);
        loserUser.EgyptianFootballTeamId = zamalek.Id;
        loserUser.InternationalFootballTeamId = international.Id;
        await db.SaveChangesAsync();

        var provider = new FakeFootballResultsProvider(
        [
            new FootballResultFixture(711001, DateTime.UtcNow, "FT", "Egypt",
                new FootballResultTeam(91001, "Al Ahly", true), new FootballResultTeam(91002, "Zamalek", false), 2, 1, null, null),
            new FootballResultFixture(711002, DateTime.UtcNow, "FT", "Egypt",
                new FootballResultTeam(91001, "Al Ahly", null), new FootballResultTeam(91002, "Zamalek", null), 0, 0, null, null),
        ]);
        var dispatcher = new FootballResultNotificationDispatcher(
            db, provider, scope.ServiceProvider.GetRequiredService<INotifier>(),
            scope.ServiceProvider.GetRequiredService<ILogger<FootballResultNotificationDispatcher>>());

        Assert.Equal(4, (await dispatcher.DispatchDateAsync(DateOnly.FromDateTime(DateTime.UtcNow), CancellationToken.None)).NotificationCount);
        Assert.Equal(0, (await dispatcher.DispatchDateAsync(DateOnly.FromDateTime(DateTime.UtcNow), CancellationToken.None)).NotificationCount);
        var notifications = db.Notifications.Where(notification => notification.Type == "footballResult" &&
            (notification.UserId == winnerUserId || notification.UserId == loserUserId)).ToList();
        Assert.Equal(4, notifications.Count);
        Assert.Contains(notifications, item => item.UserId == winnerUserId && item.Body.Contains("فاز") && item.Body.Contains("٢-١"));
        Assert.Contains(notifications, item => item.UserId == loserUserId && item.Body.Contains("خسر") && item.Body.Contains("١-٢") && item.BodyEn!.Contains("1-2"));
        Assert.Equal(2, notifications.Count(item => item.Body.Contains("تعادل")));
        Assert.Equal(4, notifications.Select(item => (item.UserId, item.DeduplicationKey)).Distinct().Count());
    }

    private sealed class FakeFootballResultsProvider(IReadOnlyList<FootballResultFixture> fixtures) : IFootballResultsProvider
    {
        public bool IsConfigured => true;
        public Task<FootballResultsSnapshot> GetFixturesForDateAsync(DateOnly date, CancellationToken ct) =>
            Task.FromResult(new FootballResultsSnapshot(fixtures, 90, 1));
    }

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
