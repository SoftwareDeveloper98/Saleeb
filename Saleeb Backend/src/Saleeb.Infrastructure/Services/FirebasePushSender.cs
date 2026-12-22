using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Domain;
using Saleeb.Infrastructure.Persistence;

namespace Saleeb.Infrastructure.Services;

/// <summary>Best-effort FCM delivery. Inbox persistence remains authoritative; provider failures never undo it.</summary>
public sealed class FirebasePushSender : IPushSender
{
    private const int FcmBatchLimit = 500;
    private const string FirebaseAppName = "saleeb-fcm";
    private static readonly object AppLock = new();
    private static FirebaseApp? _app;

    private readonly IConfiguration _configuration;
    private readonly AppDbContext _db;
    private readonly ILogger<FirebasePushSender> _log;

    public FirebasePushSender(IConfiguration configuration, AppDbContext db, ILogger<FirebasePushSender> log)
    {
        _configuration = configuration;
        _db = db;
        _log = log;
    }

    public async Task SendAsync(IEnumerable<DeviceToken> tokens, string title, string body, CancellationToken ct, string? link = null)
    {
        var targets = tokens.Where(t => t.Enabled && !string.IsNullOrWhiteSpace(t.Token)).ToArray();
        if (targets.Length == 0) return;

        FirebaseMessaging messaging;
        try
        {
            messaging = FirebaseMessaging.GetMessaging(GetOrCreateApp());
        }
        catch (Exception ex)
        {
            // Missing configuration is intentionally a safe no-op for local/test deployments.
            _log.LogWarning("FCM is not configured; {DeviceCount} push notification(s) were not delivered ({ErrorType})", targets.Length, ex.GetType().Name);
            return;
        }

        var invalidTokens = new List<string>();
        var successes = 0;
        var failures = 0;
        foreach (var batch in targets.Chunk(FcmBatchLimit))
        {
            ct.ThrowIfCancellationRequested();
            try
            {
                var message = new MulticastMessage
                {
                    Tokens = batch.Select(t => t.Token).ToList(),
                    Notification = new FirebaseAdmin.Messaging.Notification { Title = title, Body = body },
                    Data = string.IsNullOrWhiteSpace(link) ? new Dictionary<string, string>() : new Dictionary<string, string> { ["link"] = link },
                    Android = new AndroidConfig { Priority = Priority.High },
                    Apns = new ApnsConfig { Aps = new Aps { Sound = "default" } },
                };
                var response = await messaging.SendEachForMulticastAsync(message, ct);
                successes += response.SuccessCount;
                failures += response.FailureCount;
                for (var i = 0; i < response.Responses.Count; i++)
                {
                    if (response.Responses[i].IsSuccess) continue;
                    if (response.Responses[i].Exception is FirebaseMessagingException fcmEx &&
                        fcmEx.MessagingErrorCode == MessagingErrorCode.Unregistered)
                        invalidTokens.Add(batch[i].Token);
                }
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested)
            {
                throw;
            }
            catch (Exception ex)
            {
                failures += batch.Length;
                // Do not log payload content, user identifiers, or registration tokens.
                _log.LogError("FCM batch failed for {DeviceCount} device(s) ({ErrorType})", batch.Length, ex.GetType().Name);
            }
        }

        if (invalidTokens.Count > 0)
        {
            try
            {
                await _db.DeviceTokens
                    .Where(t => invalidTokens.Contains(t.Token))
                    .ExecuteUpdateAsync(update => update.SetProperty(t => t.Enabled, false), ct);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                _log.LogWarning("Could not disable {DeviceCount} unregistered FCM token(s) ({ErrorType})", invalidTokens.Count, ex.GetType().Name);
            }
        }

        _log.LogInformation("FCM delivery completed: {Succeeded} succeeded, {Failed} failed, {InvalidTokens} stale token(s) disabled",
            successes, failures, invalidTokens.Count);
    }

    private FirebaseApp GetOrCreateApp()
    {
        if (_app is not null) return _app;
        lock (AppLock)
        {
            if (_app is not null) return _app;
            var projectId = _configuration["Firebase:ProjectId"];
            if (string.IsNullOrWhiteSpace(projectId))
                throw new InvalidOperationException("Firebase:ProjectId is not configured.");

            var serviceAccountJson = _configuration["Firebase:ServiceAccountJson"];
            var credential = string.IsNullOrWhiteSpace(serviceAccountJson)
                ? GoogleCredential.GetApplicationDefault()
                : GoogleCredential.FromJson(serviceAccountJson);
            _app = FirebaseApp.Create(new AppOptions { Credential = credential, ProjectId = projectId }, FirebaseAppName);
            return _app;
        }
    }
}
