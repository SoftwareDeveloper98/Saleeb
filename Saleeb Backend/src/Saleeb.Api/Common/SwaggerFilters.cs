using Microsoft.AspNetCore.Authorization;
using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;

namespace Saleeb.Api.Common;

/// <summary>Marks only the endpoints that really require a bearer token (everything except [AllowAnonymous]) so Swagger shows the lock icon correctly.</summary>
public sealed class BearerOperationFilter : IOperationFilter
{
    public void Apply(OpenApiOperation op, OperationFilterContext ctx)
    {
        var meta = ctx.ApiDescription.ActionDescriptor.EndpointMetadata;
        var anon = meta.OfType<IAllowAnonymous>().Any();
        var auth = meta.OfType<IAuthorizeData>().Any();
        if (anon || !auth) return;
        op.Security = new List<OpenApiSecurityRequirement> { new() { { new OpenApiSecurityScheme { Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" } }, Array.Empty<string>() } } };
        op.Responses.TryAdd("401", new OpenApiResponse { Description = "Missing or invalid token" });
        op.Responses.TryAdd("403", new OpenApiResponse { Description = "Role or permission does not allow this action" });
    }
}
