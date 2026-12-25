using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;
using Saleeb.Infrastructure.Persistence;
using Saleeb.Infrastructure.Services;

namespace Saleeb.UnitTests;

public sealed class FirebasePushSenderTests
{
    [Fact]
    public async Task Missing_firebase_project_is_a_safe_no_op()
    {
        var config = new ConfigurationBuilder().AddInMemoryCollection().Build();
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseSqlServer("Server=localhost;Database=NoNetworkExpected;Integrated Security=True;Connect Timeout=1")
            .Options;
        await using var db = new AppDbContext(options);
        var sender = new FirebasePushSender(config, db, NullLogger<FirebasePushSender>.Instance);

        await sender.SendAsync(
            [new DeviceToken { Token = "not-a-real-fcm-token", Enabled = true }],
            "Test title",
            "Test body",
            CancellationToken.None);
    }

    [Fact]
    public async Task Empty_token_batch_does_not_initialize_firebase()
    {
        var config = new ConfigurationBuilder().AddInMemoryCollection().Build();
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseSqlServer("Server=localhost;Database=NoNetworkExpected;Integrated Security=True;Connect Timeout=1")
            .Options;
        await using var db = new AppDbContext(options);
        var sender = new FirebasePushSender(config, db, NullLogger<FirebasePushSender>.Instance);

        await sender.SendAsync([], "Test title", "Test body", CancellationToken.None);
    }
}
