using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Features.Scripture;
using Saleeb.Infrastructure.Persistence;
using Saleeb.Infrastructure.Security;
using Saleeb.Infrastructure.Services;

namespace Saleeb.Infrastructure;

public static class DependencyInjection
{
    /// <summary>EF Core (SQL Server; SQLite only for automated tests), security services, clock, push and storage options.</summary>
    public static IServiceCollection AddInfrastructure(this IServiceCollection s, IConfiguration cfg)
    {
        var provider = cfg["Database:Provider"] ?? "SqlServer";
        var conn = cfg.GetConnectionString("Default") ?? throw new InvalidOperationException("ConnectionStrings:Default is not configured.");
        s.AddDbContext<AppDbContext>(o =>
        {
            if (provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase)) o.UseSqlite(conn);
            else o.UseSqlServer(conn, sql => { sql.EnableRetryOnFailure(3); sql.CommandTimeout(30); });
        });
        s.AddScoped<IAppDbContext>(sp => sp.GetRequiredService<AppDbContext>());

        s.Configure<JwtOptions>(cfg.GetSection("Jwt"));
        s.Configure<StorageOptions>(cfg.GetSection("Storage"));
        s.Configure<ScriptureOptions>(cfg.GetSection("Scripture"));
        s.Configure<AgpeyaOptions>(cfg.GetSection("Agpeya"));
        s.AddSingleton<ITokenService, TokenService>();
        s.AddSingleton<IPasswordService, PasswordService>();
        s.AddSingleton<IQrTokenService, QrTokenService>();
        s.AddSingleton<IClock, SystemClock>();
        s.AddSingleton<IFileStorage, LocalFileStorage>();
        s.AddScoped<IPushSender, FirebasePushSender>();
        s.AddHttpClient<IFootballResultsProvider, ApiFootballResultsProvider>(client =>
        {
            client.BaseAddress = new Uri("https://v3.football.api-sports.io/");
            client.Timeout = TimeSpan.FromSeconds(20);
        });
        return s;
    }

    /// <summary>Applies pending migrations (only when Database:ApplyMigrationsOnStartup is true) and seeds the first administrator.</summary>
    public static async Task InitializeDatabaseAsync(this IServiceProvider sp, IConfiguration cfg, ILogger log)
    {
        using var scope = sp.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        if (cfg.GetValue("Database:ApplyMigrationsOnStartup", false))
        {
            if ((cfg["Database:Provider"] ?? "SqlServer").Equals("Sqlite", StringComparison.OrdinalIgnoreCase)) await db.Database.EnsureCreatedAsync();
            else await db.Database.MigrateAsync();
        }
        await FootballTeamCatalogSeed.EnsureSeededAsync(db, log);
        await Seeder.RunAsync(db, scope.ServiceProvider.GetRequiredService<IPasswordService>(), cfg, log);
    }
}
