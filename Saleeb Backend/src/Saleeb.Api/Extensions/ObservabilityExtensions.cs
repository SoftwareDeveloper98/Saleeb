using OpenTelemetry.Metrics;
using OpenTelemetry.Resources;
using OpenTelemetry.Trace;
using Serilog;
using Serilog.Enrichers.Span;

namespace Saleeb.Api.Extensions;

/// <summary>
/// Wires Serilog (structured logging) and OpenTelemetry (distributed tracing +
/// metrics) onto WebApplicationBuilder in one call. OTLP export only activates
/// when Otel:Endpoint is configured — Development and Testing run with no
/// collector dependency, writing to the console and the rolling file configured
/// under Serilog:WriteTo.
///
/// The active trace id is enriched onto every log line and reused as the
/// <c>traceId</c> in RFC 7807 error responses (see ExceptionMiddleware), so one
/// value links the client-visible error, the application log entry and the
/// distributed trace across services.
/// </summary>
public static class ObservabilityExtensions
{
    public static WebApplicationBuilder AddObservability(this WebApplicationBuilder builder)
    {
        var serviceName = builder.Configuration["Otel:ServiceName"] ?? "saleeb-api";
        var otlpEndpoint = builder.Configuration["Otel:Endpoint"];

        builder.Host.UseSerilog((ctx, services, config) =>
        {
            config
                .ReadFrom.Configuration(ctx.Configuration)
                .ReadFrom.Services(services)
                .Enrich.FromLogContext()
                .Enrich.WithMachineName()
                .Enrich.WithSpan()
                .Enrich.WithProperty("ServiceName", serviceName)
                // Console template carries the active trace id; the rolling file sink (logs/saleeb-.log)
                // comes from the Serilog:WriteTo section in appsettings.json via ReadFrom.Configuration.
                .WriteTo.Console(
                    outputTemplate: "[{Timestamp:HH:mm:ss} {Level:u3}] {TraceId} {SourceContext}: {Message:lj}{NewLine}{Exception}");
        });

        var resourceBuilder = ResourceBuilder.CreateDefault().AddService(serviceName);

        builder.Services.AddOpenTelemetry()
            .WithTracing(tracing =>
            {
                tracing.SetResourceBuilder(resourceBuilder)
                    .AddAspNetCoreInstrumentation(o => o.Filter = ctx => !ctx.Request.Path.StartsWithSegments("/health"))
                    .AddHttpClientInstrumentation()
                    .AddSqlClientInstrumentation(o => o.RecordException = true);

                if (!string.IsNullOrWhiteSpace(otlpEndpoint))
                    tracing.AddOtlpExporter(o => o.Endpoint = new Uri(otlpEndpoint));
            })
            .WithMetrics(metrics =>
            {
                metrics.SetResourceBuilder(resourceBuilder)
                    .AddAspNetCoreInstrumentation()
                    .AddHttpClientInstrumentation()
                    .AddRuntimeInstrumentation()
                    .AddMeter(Saleeb.Application.Services.PushOutboxMetrics.MeterName);

                if (!string.IsNullOrWhiteSpace(otlpEndpoint))
                    metrics.AddOtlpExporter(o => o.Endpoint = new Uri(otlpEndpoint));
            });

        return builder;
    }
}
