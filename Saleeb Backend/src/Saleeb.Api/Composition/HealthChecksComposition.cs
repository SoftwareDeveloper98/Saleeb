using Saleeb.Infrastructure.Persistence;

namespace Saleeb.Api.Composition;

/// <summary>Registers liveness/readiness health checks for the database and storage path.</summary>
public static class HealthChecksComposition
{
    public static WebApplicationBuilder AddSaleebHealthChecks(this WebApplicationBuilder builder)
    {
        builder.Services.AddHealthChecks()
            .AddDbContextCheck<AppDbContext>("database", tags: new[] { "ready" })
            .AddCheck<StorageWritableHealthCheck>("storage", tags: new[] { "ready" });
        return builder;
    }
}
