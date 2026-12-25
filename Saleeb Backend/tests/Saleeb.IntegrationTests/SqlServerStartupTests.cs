using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public sealed class SqlServerStartupTests
{
    private readonly TestApp _app;

    public SqlServerStartupTests(TestApp app) => _app = app;

    [Fact]
    public async Task Startup_applies_sql_server_migrations_in_an_isolated_catalog()
    {
        using var scope = _app.Factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        Assert.True(db.Database.IsSqlServer());
        Assert.StartsWith("saleebTest_", db.Database.GetDbConnection().Database);
        Assert.NotEmpty(await db.Database.GetAppliedMigrationsAsync());
        Assert.Empty(await db.Database.GetPendingMigrationsAsync());

        // Execute a real query even when there are no points yet.
        await db.PointsTransactions.Select(p => p.IdempotencyKey).Take(1).ToListAsync();
    }
}
