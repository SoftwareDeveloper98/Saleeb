using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.Application.Modules.Shop;

public static class ShopRegistration
{
    /// <summary>Registers the shared Shop module helpers; handlers and validators are discovered by AddMessaging.</summary>
    public static IServiceCollection AddShopModule(this IServiceCollection s)
    {
        s.AddScoped<ShopSupport>();
        return s;
    }
}
