using System.Net;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;

namespace Saleeb.Api;

/// <summary>Rejects unsafe Production configuration before the API opens listeners or initializes the database.</summary>
public static class ProductionDeploymentValidator
{
    public static void Validate(IConfiguration configuration, IHostEnvironment environment)
    {
        if (!environment.IsProduction()) return;
        if (configuration.GetValue("Deployment:AllowLocalPreview", false)) return;

        if (!string.Equals(configuration["Database:Provider"], "SqlServer", StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Production requires Database:Provider=SqlServer.");
        if (configuration.GetValue("Database:ApplyMigrationsOnStartup", true))
            throw new InvalidOperationException("Production startup migrations are disabled; apply migrations through the deployment job.");
        if (configuration.GetValue("Seed:DemoData", false))
            throw new InvalidOperationException("Production demo seeding must remain disabled.");
        if (configuration.GetValue("Swagger:Enabled", false))
            throw new InvalidOperationException("Swagger must be disabled in Production.");

        var replicas = configuration.GetValue("Deployment:ReplicaCount", 1);
        if (replicas != 1)
            throw new InvalidOperationException("Horizontal replicas are not supported yet: auth-state cache, rate limits, wheel locks and uploads are process/local-storage bound.");

        var publicStorage = configuration["Storage:PublicBaseUrl"];
        if (!IsPublicHttps(publicStorage))
            throw new InvalidOperationException("Production Storage:PublicBaseUrl must be a public HTTPS URL, not a placeholder or local address.");

        var origins = configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
        if (origins.Length == 0 || origins.Any(origin => !IsPublicHttpsOrigin(origin)))
            throw new InvalidOperationException("Production Cors:AllowedOrigins must contain only real HTTPS origins.");
    }

    private static bool IsPublicHttpsOrigin(string? value)
    {
        if (!Uri.TryCreate(value, UriKind.Absolute, out var uri)) return false;
        return uri.Scheme == Uri.UriSchemeHttps && string.IsNullOrEmpty(uri.UserInfo) &&
            uri.AbsolutePath == "/" && string.IsNullOrEmpty(uri.Query) &&
            string.IsNullOrEmpty(uri.Fragment) && IsPublicHost(uri.Host);
    }

    private static bool IsPublicHttps(string? value) =>
        Uri.TryCreate(value, UriKind.Absolute, out var uri) &&
        uri.Scheme == Uri.UriSchemeHttps && string.IsNullOrEmpty(uri.UserInfo) &&
        string.IsNullOrEmpty(uri.Query) && string.IsNullOrEmpty(uri.Fragment) &&
        IsPublicHost(uri.Host);

    private static bool IsPublicHost(string host)
    {
        if (string.IsNullOrWhiteSpace(host)) return false;
        var normalized = host.Trim().TrimEnd('.').ToLowerInvariant();
        if (normalized == "localhost" || normalized.EndsWith(".localhost", StringComparison.Ordinal) ||
            normalized.EndsWith(".local", StringComparison.Ordinal) ||
            normalized.EndsWith(".test", StringComparison.Ordinal) ||
            normalized.EndsWith(".invalid", StringComparison.Ordinal) ||
            normalized.EndsWith(".example", StringComparison.Ordinal) ||
            normalized.Contains("example.com", StringComparison.Ordinal) ||
            normalized.Contains("yourdomain", StringComparison.Ordinal) ||
            normalized.Contains("replace-with", StringComparison.Ordinal)) return false;

        // Production endpoints must be stable DNS names; literal IPs make
        // certificate rotation and App/Universal Link verification fragile.
        return normalized.Contains(".", StringComparison.Ordinal) &&
            !IPAddress.TryParse(normalized, out _);
    }
}
