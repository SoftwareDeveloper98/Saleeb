using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Services;

public sealed class SystemClock : IClock { public DateTime UtcNow => DateTime.UtcNow; }

/// <summary>No push provider credentials are configured: delivery is logged. Plug FCM/APNs here (see docs/Deployment_Guide.md).</summary>
public sealed class LoggingPushSender : IPushSender
{
    private readonly ILogger<LoggingPushSender> _log;
    public LoggingPushSender(ILogger<LoggingPushSender> log) { _log = log; }
    public Task SendAsync(IEnumerable<DeviceToken> tokens, string title, string body, CancellationToken ct) { _log.LogInformation("Push (not delivered, no provider configured) to {Count} device(s): {Title}", tokens.Count(), title); return Task.CompletedTask; }
}

