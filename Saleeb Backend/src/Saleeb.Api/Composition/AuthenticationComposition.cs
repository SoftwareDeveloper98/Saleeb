using System.Security.Claims;
using System.Text;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Saleeb.Application.Common;
using Saleeb.Application.Services;

namespace Saleeb.Api.Composition;

/// <summary>Configures JWT bearer authentication, RFC 7807 auth failures and authorization.</summary>
public static class AuthenticationComposition
{
    public static WebApplicationBuilder AddSaleebAuthentication(this WebApplicationBuilder builder)
    {
        var cfg = builder.Configuration;
        var jwt = cfg.GetSection("Jwt").Get<JwtOptions>() ?? new JwtOptions();
        if (string.IsNullOrWhiteSpace(jwt.SigningKey) || jwt.SigningKey.Length < 32 ||
            jwt.SigningKey.Contains("CHANGE_ME", StringComparison.OrdinalIgnoreCase) ||
            jwt.SigningKey.Contains("example", StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Jwt:SigningKey must be a non-placeholder secret of at least 32 characters (set environment variable Jwt__SigningKey or use a secret store).");

        builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(o =>
        {
            o.MapInboundClaims = false;
            o.TokenValidationParameters = new TokenValidationParameters
            {
                ValidateIssuer = true, ValidIssuer = jwt.Issuer,
                ValidateAudience = true, ValidAudience = jwt.Audience,
                ValidateIssuerSigningKey = true, IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.SigningKey)),
                ValidateLifetime = true, ClockSkew = TimeSpan.FromSeconds(30),
                RoleClaimType = ClaimTypes.Role, NameClaimType = "sub",
            };
            o.Events = new JwtBearerEvents
            {
                // Reject access tokens issued before a password change / deactivation (credential version) without a DB hit on the happy path being avoidable.
                OnTokenValidated = async ctx =>
                {
                    var sub = ctx.Principal?.FindFirst("sub")?.Value; var cv = ctx.Principal?.FindFirst("cv")?.Value;
                    if (!Guid.TryParse(sub, out var id)) { ctx.Fail("bad subject"); return; }
                    var state = ctx.HttpContext.RequestServices.GetRequiredService<IAuthStateCache>();
                    if (!await state.IsTokenValidAsync(id, cv, ctx.HttpContext.RequestAborted)) ctx.Fail("token revoked");
                },
                // Every 401/403 uses the same RFC 7807 envelope as ApiException (code + errors + traceId).
                OnChallenge = async ctx =>
                {
                    var (code, title, www) = JwtProblem.Describe(ctx.AuthenticateFailure);
                    ctx.HandleResponse();
                    await ProblemResponse.WriteAsync(ctx.HttpContext, StatusCodes.Status401Unauthorized, code, title, configureHeaders: r => r.Headers.WWWAuthenticate = www);
                },
                OnForbidden = async ctx =>
                {
                    await ProblemResponse.WriteAsync(ctx.HttpContext, StatusCodes.Status403Forbidden, "forbidden", "You are not allowed to perform this action.");
                }
            };
        });
        builder.Services.AddAuthorization();
        builder.Services.AddHttpContextAccessor();
        return builder;
    }
}
