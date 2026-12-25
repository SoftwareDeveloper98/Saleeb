using Saleeb.Api.Composition;
using Saleeb.Api.Extensions;
using Saleeb.Infrastructure;

var builder = WebApplication.CreateBuilder(args);

// Local runs of the Production environment (launch profile "production-local") read the same user-secrets store as
// Development, so the JWT key and seed passwords never live in the repository. A deployed server never sets this flag.
if (!builder.Environment.IsDevelopment() && builder.Configuration.GetValue("UseUserSecrets", false))
{
    builder.Configuration.AddUserSecrets<Program>(optional: true);
    builder.Configuration.AddEnvironmentVariables();   // environment variables keep the last word, as in Development
}

// Serilog + OpenTelemetry must be registered before Build() so startup logs are captured
// and every request gets a trace id that is reused as `traceId` in error responses.
builder.AddObservability();

var cfg = builder.Configuration;
Saleeb.Api.ProductionDeploymentValidator.Validate(cfg, builder.Environment);

// Database and infrastructure (SQL Server), application services,
// options, hosted workers, authentication and HTTP concerns are each registered by one extension.
builder.AddSaleebApplication()
    .AddSaleebBackgroundWorkers()
    .AddSaleebAuthentication()
    .AddSaleebJsonApi()
    .AddSaleebCors()
    .AddSaleebRateLimiting()
    .AddSaleebSwagger()
    .AddSaleebHealthChecks()
    .AddSaleebResponseCompression()
    .AddSaleebForwardedHeaders();

var app = builder.Build();
app.UseSaleebRequestPipeline(cfg);
app.MapSaleebEndpoints();

await app.Services.InitializeDatabaseAsync(cfg, app.Logger);

app.Run();

public partial class Program { }
