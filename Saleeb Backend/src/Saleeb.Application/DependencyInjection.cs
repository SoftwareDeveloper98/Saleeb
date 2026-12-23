using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Branding;
using Saleeb.Application.Services;
using Saleeb.Application.Features;

namespace Saleeb.Application;

public static class DependencyInjection
{
    /// <summary>Application services (use-case level logic that only needs the abstractions).</summary>
    public static IServiceCollection AddApplication(this IServiceCollection s)
    {
        s.AddScoped<IAccessService, AccessService>();
        s.AddScoped<IPointsService, PointsService>();
        s.AddScoped<INotifier, Notifier>();
        s.AddScoped<PushOutboxDispatcher>();
        s.AddScoped<WorkerLeaseStore>();
        s.AddSingleton<IRecoverySender, RecoverySender>();
        s.AddScoped<BirthdayNotificationDispatcher>();
        s.AddScoped<FootballResultNotificationDispatcher>();
        s.AddMemoryCache();
        s.AddScoped<IAuthStateCache, AuthStateCache>();
        s.AddScoped<IBrandingService, BrandingService>();
        s.AddScoped<IAccountDeletionService, AccountDeletionService>();
        s.AddFeatureServices();
        return s;
    }
}
