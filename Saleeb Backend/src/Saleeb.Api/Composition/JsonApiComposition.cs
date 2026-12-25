using System.Text.Json;
using System.Text.Json.Serialization;

namespace Saleeb.Api.Composition;

/// <summary>Configures MVC controllers, camelCase JSON, enum strings and UTC date serialization.</summary>
public static class JsonApiComposition
{
    public static WebApplicationBuilder AddSaleebJsonApi(this WebApplicationBuilder builder)
    {
        builder.Services.AddControllers()
            .ConfigureApiBehaviorOptions(o => o.InvalidModelStateResponseFactory = ValidationFormat.Factory)
            .AddJsonOptions(o =>
            {
                o.JsonSerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.CamelCase;
                o.JsonSerializerOptions.DictionaryKeyPolicy = JsonNamingPolicy.CamelCase;
                o.JsonSerializerOptions.DefaultIgnoreCondition = JsonIgnoreCondition.Never;
                o.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter(JsonNamingPolicy.CamelCase));
                o.JsonSerializerOptions.Converters.Add(new UtcDateTimeConverter());
            });
        return builder;
    }
}
