using Saleeb.Application;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Services;
using Saleeb.Infrastructure;

namespace Saleeb.Api.Composition;

/// <summary>Registers persistence, application services, options and the current-user adapter.</summary>
public static class ApplicationComposition
{
    public static WebApplicationBuilder AddSaleebApplication(this WebApplicationBuilder builder)
    {
        var cfg = builder.Configuration;
        var env = builder.Environment;

        builder.Services.AddInfrastructure(cfg);
        builder.Services.AddApplication();
        builder.Services.AddSingleton(new RecoveryOptions(
            cfg.GetValue("Seed:DemoData", false) || env.IsDevelopment(),
            env.IsDevelopment() || env.IsEnvironment("Testing"),
            env.IsDevelopment() || env.IsEnvironment("Testing")));
        builder.Services.AddSingleton(cfg.GetSection("RecoveryDelivery").Get<RecoveryDeliveryOptions>()
            ?? new RecoveryDeliveryOptions());
        builder.Services.AddSingleton(cfg.GetSection("PushOutbox").Get<PushOutboxOptions>()
            ?? new PushOutboxOptions());
        builder.Services.AddSingleton(new LegalOptions(
            cfg.GetValue("Legal:RequireConsent", false) || env.IsProduction(),
            cfg["Legal:Version"] ?? LegalDocuments.CurrentVersion));

        builder.Services.AddScoped<ICurrentUser, HttpCurrentUser>();
        return builder;
    }
}
