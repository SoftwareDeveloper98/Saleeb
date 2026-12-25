using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity;

/// <summary>Shared identity lookups, token issue, National ID resolution and recovery-code storage helpers.</summary>
public sealed class IdentitySupport
{
    public const string RecoveryKeyPrefix = "auth.recovery.";
    public static readonly TimeSpan RecoveryLifetime = TimeSpan.FromMinutes(10);
    public const int RecoveryMaxAttempts = 5;
    public const string DemoRecoveryCode = "123456";

    private readonly IIdentityDbContext _db;
    private readonly ITokenService _tokens;
    private readonly IQrTokenService _qr;
    private readonly RecoveryOptions _recovery;

    public IdentitySupport(IIdentityDbContext db, ITokenService tokens, IQrTokenService qr, RecoveryOptions recovery)
    {
        _db = db;
        _tokens = tokens;
        _qr = qr;
        _recovery = recovery;
    }

    public IIdentityDbContext Db => _db;
    public RecoveryOptions Recovery => _recovery;
    public ITokenService Tokens => _tokens;

    /// <summary>Login is exclusively by a 14-digit National ID.</summary>
    public async Task<User?> FindByNationalIdAsync(string? nationalId, CancellationToken ct)
    {
        var id = (nationalId ?? "").Trim();
        if (!NationalIdRules.IsValid(id)) return null;
        return await _db.Users.AsNoTracking().FirstOrDefaultAsync(x => x.NationalId == id, ct);
    }

    /// <summary>Recovery needs a tracked account so confirmation persists the password change.</summary>
    public async Task<User?> FindByIdentifierAsync(string? identifier, CancellationToken ct)
    {
        var id = (identifier ?? "").Trim();
        if (!NationalIdRules.IsValid(id)) return null;
        return await _db.Users.FirstOrDefaultAsync(x => x.NationalId == id && x.Status == "active", ct);
    }

    /// <summary>Uses the supplied 14-digit National ID when present (rejecting duplicates) or generates a unique one for self-registration.</summary>
    public Task<string> ResolveNationalIdAsync(string? supplied, CancellationToken ct) => NationalIdRules.ResolveNewAsync(_db.Users, supplied, ct);

    public static string RecoveryKey(Guid userId) => RecoveryKeyPrefix + userId;

    public static string RecoveryHash(Guid userId, string code)
    {
        var bytes = Encoding.UTF8.GetBytes(userId.ToString("N") + ":" + code.Trim());
        return Convert.ToHexString(SHA256.HashData(bytes));
    }

    public static RecoveryPayload? ReadRecovery(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return null;
        try { return JsonSerializer.Deserialize<RecoveryPayload>(json); }
        catch (JsonException) { return null; }
    }

    public static string WriteRecovery(RecoveryPayload p) => JsonSerializer.Serialize(p);

    public async Task<AuthResponse> IssueAsync(User u, string? deviceId, CancellationToken ct, RefreshToken? replaced = null)
    {
        var (token, hash) = _tokens.NewRefreshToken();
        var rt = new RefreshToken { UserId = u.Id, TokenHash = hash, DeviceId = deviceId, ExpiresAt = DateTime.UtcNow.AddDays(_tokens.RefreshDays) };
        _db.RefreshTokens.Add(rt);
        if (replaced != null) replaced.ReplacedByTokenId = rt.Id;
        await _db.SaveChangesAsync(ct);
        return new AuthResponse(await UserMapper.ToDtoAsync(_db, u, ct, _qr), _tokens.CreateAccessToken(u), token, _tokens.AccessSeconds);
    }
}

public sealed record RecoveryPayload(string Hash, DateTime ExpiresAt, int Attempts, DateTime? IssuedAt = null);
