namespace Saleeb.Api.Composition;

/// <summary>Configures the per-environment browser CORS policy.</summary>
public static class CorsComposition
{
    public static WebApplicationBuilder AddSaleebCors(this WebApplicationBuilder builder)
    {
        var origins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? Array.Empty<string>();
        builder.Services.AddCors(o => o.AddDefaultPolicy(p =>
        {
            if (origins.Length > 0) p.WithOrigins(origins).AllowAnyHeader().AllowAnyMethod().WithExposedHeaders("X-Total-Count", ProblemResponse.CorrelationHeader, "Retry-After");
        }));
        return builder;
    }
}
