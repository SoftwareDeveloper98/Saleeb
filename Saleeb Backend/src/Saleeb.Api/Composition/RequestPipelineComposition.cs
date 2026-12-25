using Serilog;

namespace Saleeb.Api.Composition;

/// <summary>Orders the HTTP middleware pipeline and maps the public endpoints.</summary>
public static class RequestPipelineComposition
{
    public static WebApplication UseSaleebRequestPipeline(this WebApplication app, IConfiguration cfg)
    {
        app.UseForwardedHeaders();
        app.UseMiddleware<CorrelationIdMiddleware>();
        app.UseMiddleware<SecurityHeadersMiddleware>();
        // Request logging wraps the exception boundary so expected 4xx problem responses are logged
        // with their final status instead of being reported as unhandled 500 errors.
        if (!app.Environment.IsDevelopment() && cfg.GetValue("Https:Redirect", true)) { app.UseHsts(); app.UseHttpsRedirection(); }
        // Health probes, uploaded media, and static logo GETs would otherwise dominate request logs.
        app.UseWhen(ctx => !ctx.Request.Path.StartsWithSegments("/health") &&
                           !ctx.Request.Path.StartsWithSegments("/media") &&
                           !ctx.Request.Path.StartsWithSegments("/api/v1/assets"),
            branch => branch.UseSerilogRequestLogging());
        app.UseMiddleware<ExceptionMiddleware>();
        app.UseResponseCompression();
        app.UseCors();
        app.UseSaleebStaticAssets(cfg);

        app.UseAuthentication();
        // Rate limiting runs after authentication so the `write` policy can partition by authenticated
        // account, and before authorization so anonymous requests are throttled too.
        app.UseRateLimiter();
        app.UseAuthorization();

        if (cfg.GetValue("Swagger:Enabled", true))
        {
            app.UseSwagger();
            app.UseSwaggerUI(o => { o.SwaggerEndpoint("/swagger/v1/swagger.json", "Osrety API v1"); o.DocumentTitle = "Osrety API"; });
        }
        return app;
    }

    public static WebApplication MapSaleebEndpoints(this WebApplication app)
    {
        app.MapControllers();
        app.MapHealthChecks("/health/live", new() { Predicate = _ => false });
        app.MapHealthChecks("/health/ready", new() { Predicate = r => r.Tags.Contains("ready") });
        app.MapGet("/", () => Results.Redirect("/swagger")).ExcludeFromDescription();
        return app;
    }
}
