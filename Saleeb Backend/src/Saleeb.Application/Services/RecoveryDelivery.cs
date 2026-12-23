using System.Net;
using System.Net.Http.Headers;
using System.Net.Mail;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Logging;
using Saleeb.Domain;

namespace Saleeb.Application.Services;

/// <summary>
/// Configuration for out-of-band delivery of password recovery codes. Providers are optional in
/// Development/Testing (the code is echoed by the demo response) and expected in Production,
/// where the staff-assisted reset queue remains the documented fallback when no provider is configured.
/// </summary>
public sealed record RecoveryDeliveryOptions
{
    /// <summary><c>none</c> (default), <c>webhook</c> (SMS/WhatsApp/email bridge), or <c>smtp</c>.</summary>
    public string Provider { get; init; } = "none";
    public string? WebhookUrl { get; init; }
    public string? WebhookToken { get; init; }
    public string? SmtpHost { get; init; }
    public int SmtpPort { get; init; } = 587;
    public bool SmtpUseSsl { get; init; } = true;
    public string? SmtpUsername { get; init; }
    public string? SmtpPassword { get; init; }
    public string FromAddress { get; init; } = "no-reply@saleeb.app";
    public string FromName { get; init; } = "Osrety";
    public int TimeoutSeconds { get; init; } = 5;
    public int MaxAttempts { get; init; } = 3;
    /// <summary>Minimum seconds between code issues for the same account in non-demo mode (0 disables).</summary>
    public int CooldownSeconds { get; init; } = 60;
}

public sealed record RecoveryDeliveryResult(bool Delivered, string Channel, string Outcome)
{
    public const string Sent = "sent";
    public const string NotConfigured = "not_configured";
    public const string NoDestination = "no_destination";
    public const string Failed = "failed";
}

/// <summary>Delivers a password recovery code out-of-band (SMS/WhatsApp/email). Never log the code.</summary>
public interface IRecoverySender
{
    Task<RecoveryDeliveryResult> SendAsync(User user, string code, CancellationToken ct = default);
}

public sealed class RecoverySender : IRecoverySender
{
    private readonly RecoveryDeliveryOptions _o;
    private readonly ILogger<RecoverySender> _log;
    private readonly HttpClient _http;
    public RecoveryDeliveryResult? LastResult { get; private set; }

    public RecoverySender(RecoveryDeliveryOptions options, ILogger<RecoverySender> log)
    {
        _o = options;
        _log = log;
        _http = new HttpClient { Timeout = TimeSpan.FromSeconds(Math.Clamp(options.TimeoutSeconds, 1, 30)) };
    }

    public async Task<RecoveryDeliveryResult> SendAsync(User user, string code, CancellationToken ct = default)
    {
        var provider = (_o.Provider ?? "none").Trim().ToLowerInvariant();
        if (provider.Length == 0 || provider == "none" || provider == "disabled")
        {
            LastResult = new RecoveryDeliveryResult(false, provider.Length == 0 ? "none" : provider, RecoveryDeliveryResult.NotConfigured);
            return LastResult;
        }
        RecoveryDeliveryResult result;
        if (provider == "webhook")
        {
            if (string.IsNullOrWhiteSpace(_o.WebhookUrl) || !Uri.TryCreate(_o.WebhookUrl, UriKind.Absolute, out var uri) ||
                (uri.Scheme != Uri.UriSchemeHttps && !uri.IsLoopback))
                result = new RecoveryDeliveryResult(false, provider, RecoveryDeliveryResult.NotConfigured);
            else if (string.IsNullOrWhiteSpace(user.Phone) && string.IsNullOrWhiteSpace(user.Email))
                result = new RecoveryDeliveryResult(false, provider, RecoveryDeliveryResult.NoDestination);
            else
                result = await SendWebhookAsync(uri, user, code, ct);
        }
        else if (provider == "smtp")
        {
            if (string.IsNullOrWhiteSpace(_o.SmtpHost) || string.IsNullOrWhiteSpace(_o.FromAddress))
                result = new RecoveryDeliveryResult(false, provider, RecoveryDeliveryResult.NotConfigured);
            else if (string.IsNullOrWhiteSpace(user.Email))
                result = new RecoveryDeliveryResult(false, provider, RecoveryDeliveryResult.NoDestination);
            else
                result = await SendSmtpAsync(user, code, ct);
        }
        else
        {
            result = new RecoveryDeliveryResult(false, provider, RecoveryDeliveryResult.NotConfigured);
        }
        LastResult = result;
        if (!result.Delivered)
            _log.LogWarning("Password recovery delivery via {Provider} did not complete ({Outcome})", provider, result.Outcome);
        return result;
    }

    private async Task<RecoveryDeliveryResult> SendWebhookAsync(Uri uri, User user, string code, CancellationToken ct)
    {
        var attempts = Math.Clamp(_o.MaxAttempts, 1, 5);
        using var body = new StringContent(JsonSerializer.Serialize(new
        {
            channel = string.IsNullOrWhiteSpace(user.Phone) ? "email" : "sms",
            phone = user.Phone,
            email = user.Email,
            userId = user.Id,
            purpose = "password_recovery",
            code,
            expiresInMinutes = 10,
        }), Encoding.UTF8, "application/json");
        for (var attempt = 1; attempt <= attempts; attempt++)
        {
            try
            {
                using var req = new HttpRequestMessage(HttpMethod.Post, uri) { Content = body };
                if (!string.IsNullOrWhiteSpace(_o.WebhookToken))
                    req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _o.WebhookToken);
                req.Headers.TryAddWithoutValidation("Idempotency-Key", $"recovery-{user.Id:N}-{attempt}");
                using var res = await _http.SendAsync(req, HttpCompletionOption.ResponseHeadersRead, ct);
                if (res.IsSuccessStatusCode)
                {
                    _log.LogInformation("Password recovery code sent via webhook ({StatusCode})", (int)res.StatusCode);
                    return new RecoveryDeliveryResult(true, "webhook", RecoveryDeliveryResult.Sent);
                }
                _log.LogWarning("Password recovery webhook returned {StatusCode} (attempt {Attempt}/{Max})", (int)res.StatusCode, attempt, attempts);
                if ((int)res.StatusCode is >= 400 and < 500 && (int)res.StatusCode != 429) break;
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested) { return new RecoveryDeliveryResult(false, "webhook", RecoveryDeliveryResult.Failed); }
            catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException)
            {
                _log.LogWarning("Password recovery webhook failed ({ErrorType}, attempt {Attempt}/{Max})", ex.GetType().Name, attempt, attempts);
            }
            if (attempt < attempts) await Task.Delay(TimeSpan.FromMilliseconds(200 * attempt), ct);
        }
        return new RecoveryDeliveryResult(false, "webhook", RecoveryDeliveryResult.Failed);
    }

    private async Task<RecoveryDeliveryResult> SendSmtpAsync(User user, string code, CancellationToken ct)
    {
        var attempts = Math.Clamp(_o.MaxAttempts, 1, 5);
        for (var attempt = 1; attempt <= attempts; attempt++)
        {
            try
            {
                using var msg = new MailMessage
                {
                    From = new MailAddress(_o.FromAddress, _o.FromName),
                    Subject = "Osrety password recovery code",
                    Body = "Your Osrety password recovery code is " + code + ". It expires in 10 minutes. If you did not request it, ignore this message.",
                    IsBodyHtml = false,
                };
                msg.To.Add(user.Email!);
                using var client = new SmtpClient(_o.SmtpHost, _o.SmtpPort) { EnableSsl = _o.SmtpUseSsl, DeliveryMethod = SmtpDeliveryMethod.Network };
                if (!string.IsNullOrWhiteSpace(_o.SmtpUsername))
                    client.Credentials = new NetworkCredential(_o.SmtpUsername, _o.SmtpPassword ?? "");
                await client.SendMailAsync(msg, ct);
                _log.LogInformation("Password recovery code sent via smtp");
                return new RecoveryDeliveryResult(true, "smtp", RecoveryDeliveryResult.Sent);
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested) { return new RecoveryDeliveryResult(false, "smtp", RecoveryDeliveryResult.Failed); }
            catch (Exception ex) when (ex is SmtpException or InvalidOperationException or IOException)
            {
                _log.LogWarning("Password recovery smtp failed ({ErrorType}, attempt {Attempt}/{Max})", ex.GetType().Name, attempt, attempts);
            }
            if (attempt < attempts) await Task.Delay(TimeSpan.FromMilliseconds(200 * attempt), ct);
        }
        return new RecoveryDeliveryResult(false, "smtp", RecoveryDeliveryResult.Failed);
    }
}
