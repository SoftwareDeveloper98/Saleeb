using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.Application.Modules.Points;

public static class PointsRegistration
{
    /// <summary>Registers the Points module; handlers and event handlers are discovered by AddMessaging.</summary>
    public static IServiceCollection AddPointsModule(this IServiceCollection s) => s;
}
