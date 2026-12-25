using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.Application.Modules.Wheel;

public static class WheelRegistration
{
    /// <summary>Registers the shared Wheel helpers; handlers, validators and event handlers are discovered by AddMessaging.</summary>
    public static IServiceCollection AddWheelModule(this IServiceCollection s)
    {
        s.AddScoped<WheelSupport>();
        return s;
    }
}
