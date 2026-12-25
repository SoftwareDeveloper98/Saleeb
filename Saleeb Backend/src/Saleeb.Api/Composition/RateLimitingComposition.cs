using System.Globalization;
using System.Threading.RateLimiting;

namespace Saleeb.Api.Composition;

/// <summary>Configures the fixed-window rate limits for auth endpoints and authenticated writes.</summary>
public static class RateLimitingComposition
{
    public static WebApplicationBuilder AddSaleebRateLimiting(this WebApplicationBuilder builder)
    {
        var cfg = builder.Configuration;
        builder.Services.AddRateLimiter(o =>
        {
            o.RejectionStatusCode = 429;
            o.OnRejected = async (ctx, _) =>
            {
                var retryAfter = ctx.Lease.TryGetMetadata(MetadataName.RetryAfter, out var window)
                    ? Math.Max(1, (int)Math.Ceiling(window.TotalSeconds))
                    : 60;
                await ProblemResponse.WriteAsync(ctx.HttpContext, StatusCodes.Status429TooManyRequests, "rate_limited", "Too many requests. Please try again later.",
                    configureHeaders: r => r.Headers["Retry-After"] = retryAfter.ToString(CultureInfo.InvariantCulture));
            };
            o.AddPolicy("auth", ctx => RateLimitPartition.GetFixedWindowLimiter("ip:" + (ctx.Connection.RemoteIpAddress?.ToString() ?? "unknown"), _ => new FixedWindowRateLimiterOptions { PermitLimit = cfg.GetValue("RateLimit:AuthPerMinute", 20), Window = TimeSpan.FromMinutes(1) }));
            o.AddPolicy("write", ctx =>
            {
                // Authenticated writes are limited per account so several members behind one church/NAT IP
                // do not exhaust each other's budget; anonymous traffic still partitions by client IP.
                var sub = ctx.User.FindFirst("sub")?.Value;
                var key = !string.IsNullOrEmpty(sub) ? "user:" + sub : "ip:" + (ctx.Connection.RemoteIpAddress?.ToString() ?? "unknown");
                return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions { PermitLimit = cfg.GetValue("RateLimit:WritePerMinute", 120), Window = TimeSpan.FromMinutes(1) });
            });
        });
        return builder;
    }
}
