using Microsoft.OpenApi.Models;

namespace Saleeb.Api.Composition;

/// <summary>Configures Swagger metadata, bearer security and stable schema ids.</summary>
public static class SwaggerComposition
{
    public static WebApplicationBuilder AddSaleebSwagger(this WebApplicationBuilder builder)
    {
        builder.Services.AddEndpointsApiExplorer();
        builder.Services.AddSwaggerGen(o =>
        {
            o.SwaggerDoc("v1", new OpenApiInfo { Title = "Osrety API", Version = "v1", Description = "Backend for the Osrety (أسرتي) Flutter application. All lists are paginated server-side. Errors use RFC 7807 with `code`, `errors` and `traceId`." });
            o.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme { Type = SecuritySchemeType.Http, Scheme = "bearer", BearerFormat = "JWT", Description = "Paste the access token (no 'Bearer ' prefix)." });
            o.OperationFilter<BearerOperationFilter>();
            var xml = Path.Combine(AppContext.BaseDirectory, "Saleeb.Api.xml");
            if (File.Exists(xml)) o.IncludeXmlComments(xml, true);
            var appXml = Path.Combine(AppContext.BaseDirectory, "Saleeb.Application.xml");   // DTO summaries now live in the Application project
            if (File.Exists(appXml)) o.IncludeXmlComments(appXml, true);
            // Schema ids stay exactly what they were before the DTOs moved to the Application project (keeps generated clients / docs stable).
            o.CustomSchemaIds(t => t.FullName!.Replace("Saleeb.Application.Features.", "Features.").Replace("Saleeb.Api.", "").Replace(", Saleeb.Application,", ", Saleeb.Api,").Replace("+", "."));
            o.SupportNonNullableReferenceTypes();
        });
        return builder;
    }
}
