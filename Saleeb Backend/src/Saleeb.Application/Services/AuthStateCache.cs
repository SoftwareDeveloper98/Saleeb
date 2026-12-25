using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Identity;

namespace Saleeb.Application.Services;

/// <summary>
/// Short-lived cache of the data the JWT validation hook needs (credential version + status), so a request does not hit the
/// database just to validate its bearer token. Entries are dropped immediately on every password change / reset / (de)activation
/// through <see cref="Invalidate"/>; the TTL is only a safety net (e.g. a second API instance, or a manual DB edit).
/// </summary>
public interface IAuthStateCache
{
    /// <summary>Returns true when the token (user id + credential version claim) is still valid.</summary>
    Task<bool> IsTokenValidAsync(Guid userId, string? credentialVersionClaim, CancellationToken ct = default);
    void Invalidate(Guid userId);
}

public sealed class AuthStateCache : IAuthStateCache
{
    public static readonly TimeSpan Ttl = TimeSpan.FromSeconds(30);
    private sealed record State(int Cv, string Status);
    private readonly IMemoryCache _cache; private readonly IIdentityDbContext _db;
    public AuthStateCache(IMemoryCache cache, IIdentityDbContext db) { _cache = cache; _db = db; }

    private static string Key(Guid id) => "auth.state." + id.ToString("N");

    public async Task<bool> IsTokenValidAsync(Guid userId, string? cvClaim, CancellationToken ct = default)
    {
        if (!_cache.TryGetValue(Key(userId), out State? s))
        {
            var u = await _db.Users.AsNoTracking().Where(x => x.Id == userId).Select(x => new State(x.CredentialVersion, x.Status)).FirstOrDefaultAsync(ct);
            // Unknown / deleted users are cached briefly too (negative caching stops token-replay from hammering the DB).
            s = u; _cache.Set(Key(userId), s, new MemoryCacheEntryOptions { AbsoluteExpirationRelativeToNow = Ttl, Size = null });
        }
        return s != null && s.Status == "active" && s.Cv.ToString() == cvClaim;
    }

    public void Invalidate(Guid userId) => _cache.Remove(Key(userId));
}
