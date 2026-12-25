using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Branding;
using Saleeb.Application.Common;
using Saleeb.Application.Services;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Attendance;
using Saleeb.Application.Modules.Identity;
using Saleeb.Application.Modules.Points;
using Saleeb.Application.Modules.Shop;
using Saleeb.Application.Modules.Wheel;

namespace Saleeb.Application;

public static class DependencyInjection
{
    /// <summary>Application services (use-case level logic that only needs the abstractions).</summary>
    public static IServiceCollection AddApplication(this IServiceCollection s)
    {
        s.AddScoped<IWallet, WalletService>();
        s.AddScoped<IPointsService, PointsService>();
        s.AddScoped<INotifier, Notifier>();
        s.AddScoped<PushOutboxDispatcher>();
        s.AddScoped<WorkerLeaseStore>();
        s.AddSingleton<IRecoverySender, RecoverySender>();
        s.AddScoped<BirthdayNotificationDispatcher>();
        s.AddScoped<FootballResultNotificationDispatcher>();
        s.AddMemoryCache();
        s.AddScoped<IAuthStateCache, AuthStateCache>();
        s.AddScoped<BrandingOperations>();
        s.AddScoped<AccountDeletionOperations>();
        s.AddFeatureServices();
        s.AddIdentityModule();
        s.AddAttendanceModule();
        s.AddShopModule();
        s.AddPointsModule();
        s.AddWheelModule();
        s.AddMessaging();
        return s;
    }
}
