using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Options;
using Saleeb.Application.Common;

namespace Saleeb.Api.Common;

/// <summary>Readiness probe for the upload/media storage folder: the directory must be usable and accept a write.</summary>
public sealed class StorageWritableHealthCheck : IHealthCheck
{
    private readonly string _configuredPath;
    public StorageWritableHealthCheck(IOptions<StorageOptions> options) { _configuredPath = options.Value.Path; }

    public async Task<HealthCheckResult> CheckHealthAsync(HealthCheckContext context, CancellationToken cancellationToken = default)
    {
        string probe;
        try
        {
            var path = Path.GetFullPath(_configuredPath);
            if (File.Exists(path)) return HealthCheckResult.Unhealthy($"Storage path '{path}' is a file, not a directory.");
            Directory.CreateDirectory(path);
            probe = Path.Combine(path, $".ready-{Guid.NewGuid():N}.tmp");
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            return HealthCheckResult.Unhealthy("Storage directory is not usable.", ex);
        }

        try
        {
            await File.WriteAllTextAsync(probe, "ok", cancellationToken);
            return HealthCheckResult.Healthy("Storage is writable.");
        }
        catch (OperationCanceledException) { throw; }
        catch (Exception ex)
        {
            return HealthCheckResult.Unhealthy("Storage directory is not writable.", ex);
        }
        finally
        {
            try { File.Delete(probe); } catch { /* best-effort probe cleanup */ }
        }
    }
}
