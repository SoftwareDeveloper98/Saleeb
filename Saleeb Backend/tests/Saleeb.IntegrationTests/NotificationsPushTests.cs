using System.Net;
using System.Net.Http.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public sealed class NotificationsPushTests
{
    private readonly TestApp _test;
    public NotificationsPushTests(TestApp test) => _test = test;

    [Fact]
    public async Task Device_token_is_upserted_moved_between_accounts_and_only_removed_by_owner()
    {
        var token = $"integration-test-token-{Guid.NewGuid():N}";
        var firstUser = await _test.ClientAsync(_test.StuA1);
        var secondUser = await _test.ClientAsync(_test.StuA2);
        var put = () => new { token, platform = "android" };

        Assert.Equal(HttpStatusCode.NoContent,
            (await firstUser.PutAsJsonAsync("/api/v1/notifications/device-token", put())).StatusCode);
        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var saved = await db.DeviceTokens.SingleAsync(x => x.Token == token);
            Assert.Equal(_test.StuA1, saved.UserId);
            Assert.Equal("android", saved.Platform);
            Assert.True(saved.Enabled);
        }

        Assert.Equal(HttpStatusCode.NoContent,
            (await secondUser.PutAsJsonAsync("/api/v1/notifications/device-token", put())).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent,
            (await firstUser.PostAsJsonAsync("/api/v1/notifications/device-token/remove", new { token })).StatusCode);
        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var saved = await db.DeviceTokens.SingleAsync(x => x.Token == token);
            Assert.Equal(_test.StuA2, saved.UserId);
            Assert.True(saved.Enabled);
        }

        Assert.Equal(HttpStatusCode.NoContent,
            (await secondUser.PostAsJsonAsync("/api/v1/notifications/device-token/remove", new { token })).StatusCode);
        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            Assert.Empty(await db.DeviceTokens.Where(x => x.Token == token).ToListAsync());
        }

        // Signing in again with the same FCM token revives the soft-deleted row.
        Assert.Equal(HttpStatusCode.NoContent,
            (await secondUser.PutAsJsonAsync("/api/v1/notifications/device-token", put())).StatusCode);
        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            Assert.Single(await db.DeviceTokens.IgnoreQueryFilters().Where(x => x.Token == token).ToListAsync());
            Assert.Single(await db.DeviceTokens.Where(x => x.Token == token && x.Enabled).ToListAsync());
        }
    }

    [Fact]
    public async Task Birthday_dispatcher_notifies_active_users_once_and_ignores_inactive_accounts()
    {
        var active = _test.NewUser(Roles.Student, _test.FamA, _test.GroupA1);
        var inactive = _test.NewUser(Roles.Student, _test.FamA, _test.GroupA1);
        var cairo = FindCairoTimeZone();
        var today = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, cairo).Date;
        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var activeUser = await db.Users.SingleAsync(user => user.Id == active.Id);
            activeUser.BirthDate = new DateTime(2000, today.Month, today.Day);
            var inactiveUser = await db.Users.SingleAsync(user => user.Id == inactive.Id);
            inactiveUser.BirthDate = activeUser.BirthDate;
            inactiveUser.Status = "inactive";
            await db.SaveChangesAsync();

            var dispatcher = scope.ServiceProvider.GetRequiredService<BirthdayNotificationDispatcher>();
            await dispatcher.DispatchTodayAsync(CancellationToken.None);
            await dispatcher.DispatchTodayAsync(CancellationToken.None);
        }

        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            Assert.Single(await db.Notifications.Where(n => n.UserId == active.Id && n.Type == "birthday").ToListAsync());
            Assert.Empty(await db.Notifications.Where(n => n.UserId == inactive.Id && n.Type == "birthday").ToListAsync());
            var greeting = await db.Notifications.SingleAsync(n => n.UserId == active.Id && n.Type == "birthday");
            Assert.Equal("Happy birthday, T " + active.Phone + "!", greeting.TitleEn);
        }
    }

    private static TimeZoneInfo FindCairoTimeZone()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); }
        catch (TimeZoneNotFoundException) { return TimeZoneInfo.FindSystemTimeZoneById("Egypt Standard Time"); }
    }

    [Fact]
    public async Task Device_token_registration_rejects_unknown_platforms()
    {
        var user = await _test.ClientAsync(_test.StuA1);
        var response = await user.PutAsJsonAsync("/api/v1/notifications/device-token", new
        {
            token = $"integration-test-token-{Guid.NewGuid():N}",
            platform = "desktop",
        });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }
}
