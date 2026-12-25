using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Features.Scripture;
using Saleeb.Application.Modules.Accounts;
using Saleeb.Application.Modules.Attendance;
using Saleeb.Application.Modules.BackgroundJobs;
using Saleeb.Application.Modules.Branding;
using Saleeb.Application.Modules.Chat;
using Saleeb.Application.Modules.ChurchManagement;
using Saleeb.Application.Modules.Community;
using Saleeb.Application.Modules.Content;
using Saleeb.Application.Modules.Engagement;
using Saleeb.Application.Modules.Events;
using Saleeb.Application.Modules.Gamification;
using Saleeb.Application.Modules.HotCampaign;
using Saleeb.Application.Modules.Identity;
using Saleeb.Application.Modules.Interaction;
using Saleeb.Application.Modules.Notifications;
using Saleeb.Application.Modules.Organisation;
using Saleeb.Application.Modules.Points;
using Saleeb.Application.Modules.Scripture;
using Saleeb.Application.Modules.Seasons;
using Saleeb.Application.Modules.Shop;
using Saleeb.Application.Modules.SocialProfile;
using Saleeb.Application.Modules.Wheel;
using Saleeb.Infrastructure.Persistence;
using Saleeb.Infrastructure.Security;
using Saleeb.Infrastructure.Services;

namespace Saleeb.Infrastructure;

public static class DependencyInjection
{
    /// <summary>EF Core (SQL Server), security services, clock, push and storage options.</summary>
    public static IServiceCollection AddInfrastructure(this IServiceCollection s, IConfiguration cfg)
    {
        if (cfg["Database:Provider"] is string provider && !string.Equals(provider, "SqlServer", StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Database:Provider must be SqlServer. Configure ConnectionStrings:Default for SQL Server.");
        var conn = cfg.GetConnectionString("Default") ?? throw new InvalidOperationException("ConnectionStrings:Default is not configured.");
        s.AddDbContext<AppDbContext>(o =>
        {
            o.UseSqlServer(conn, sql => { sql.EnableRetryOnFailure(3); sql.CommandTimeout(30); });
        });
        s.AddScoped<ITransactionDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IAccountDeletionDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IAccountsDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IAttendanceDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IBackgroundJobsDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IBrandingDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IChatDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IChurchManagementDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<ICommunityDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IContentDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IEngagementDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IEventsDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IGamificationDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IHotCampaignDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IIdentityDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IInteractionDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<INotificationsDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IOrganisationDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IPointsDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IScriptureDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<ISeasonsDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IShopDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<ISocialProfileDbContext>(sp => sp.GetRequiredService<AppDbContext>());
        s.AddScoped<IWheelDbContext>(sp => sp.GetRequiredService<AppDbContext>());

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
            await db.Database.MigrateAsync();
        }
        await FootballTeamCatalogSeed.EnsureSeededAsync(db, log);
        await Seeder.RunAsync(db, scope.ServiceProvider.GetRequiredService<IPasswordService>(), cfg, log);
    }
}
