using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;

namespace Saleeb.Application.Branding;

/// <summary>Branding as stored. <paramref name="LogoFile"/> is a stored file name (null = the logo shipped with the app); the API turns it into a URL.</summary>
public sealed record BrandingState(string Name, string Subtitle, string? LogoFile, string Version);

public interface IBrandingService
{
    Task<BrandingState> GetAsync(CancellationToken ct = default);
    Task<BrandingState> SaveAsync(string name, string subtitle, CancellationToken ct = default);
    Task<BrandingState> SetLogoAsync(string fileName, byte[] bytes, CancellationToken ct = default);
    Task<BrandingState> ResetAsync(CancellationToken ct = default);
}

/// <summary>
/// Use cases for the application branding (logo, name, subtitle). One configuration for the whole app.
/// Values live in AboutEntries (keys branding.*) and the logo in the file storage: no schema change was needed.
/// Reads are cached in memory and the cache is dropped on every change.
/// </summary>
public sealed class BrandingService : IBrandingService
{
    public const string DefaultName = "أسرة صليب", DefaultSubtitle = "على الله";
    public const long MaxLogoBytes = 2 * 1024 * 1024;
    public const int MinSide = 64, MaxSide = 4096;
    private const string KName = "branding.name", KSub = "branding.subtitle", KLogo = "branding.logo", CacheKey = "branding.state";
    private static readonly HashSet<string> Exts = new() { ".png", ".jpg", ".jpeg", ".webp" };

    private readonly IAppDbContext _db; private readonly ICurrentUser _user; private readonly IFileStorage _files; private readonly IMemoryCache _cache;
    public BrandingService(IAppDbContext db, ICurrentUser user, IFileStorage files, IMemoryCache cache) { _db = db; _user = user; _files = files; _cache = cache; }

    public async Task<BrandingState> GetAsync(CancellationToken ct = default)
    {
        if (_cache.TryGetValue(CacheKey, out BrandingState? hit) && hit != null) return hit;
        var rows = await _db.AboutEntries.AsNoTracking().Where(x => x.Key == KName || x.Key == KSub || x.Key == KLogo).ToListAsync(ct);
        string? V(string k) => rows.FirstOrDefault(r => r.Key == k)?.ValueAr;
        var logo = V(KLogo);
        var version = rows.Count == 0 ? "0" : rows.Max(r => (r.UpdatedAt ?? r.CreatedAt).Ticks).ToString();
        var state = new BrandingState(V(KName) ?? DefaultName, V(KSub) ?? DefaultSubtitle, string.IsNullOrEmpty(logo) ? null : logo, version);
        _cache.Set(CacheKey, state, TimeSpan.FromMinutes(5));
        return state;
    }

    public async Task<BrandingState> SaveAsync(string name, string subtitle, CancellationToken ct = default)
    {
        name = name.Trim(); subtitle = subtitle.Trim();
        if (name.Length is 0 or > 40) throw ApiException.Validation("name", "Name is required (up to 40 characters).");
        if (subtitle.Length is 0 or > 80) throw ApiException.Validation("subtitle", "Subtitle is required (up to 80 characters).");
        await SetAsync(KName, name, ct); await SetAsync(KSub, subtitle, ct);
        await _db.SaveChangesAsync(ct);
        return await ReloadAsync(ct);
    }

    public async Task<BrandingState> SetLogoAsync(string fileName, byte[] bytes, CancellationToken ct = default)
    {
        if (bytes.Length == 0) throw ApiException.Validation("file", "File is required.");
        var ext = Path.GetExtension(fileName).ToLowerInvariant();
        if (!Exts.Contains(ext)) throw ApiException.Validation("file", "Only PNG, JPEG or WebP images are supported.");
        if (bytes.Length > MaxLogoBytes) throw new ApiException(413, "file_too_large", "The logo must be at most 2 MB.");
        var (w, h) = ImageInspector.Size(bytes, ext) ?? throw ApiException.Validation("file", "File content does not match an image of that type.");
        if (w < MinSide || h < MinSide || w > MaxSide || h > MaxSide) throw ApiException.Validation("file", $"The logo must be between {MinSide} and {MaxSide} pixels per side.");

        var stored = await _files.SaveAsync("branding-", ext == ".jpeg" ? ".jpg" : ext, bytes, ct);
        var old = await _db.AboutEntries.AsNoTracking().Where(x => x.Key == KLogo).Select(x => x.ValueAr).FirstOrDefaultAsync(ct);
        await SetAsync(KLogo, stored, ct);
        await _db.SaveChangesAsync(ct);
        if (!string.IsNullOrEmpty(old)) _files.Delete(old);
        return await ReloadAsync(ct);
    }

    public async Task<BrandingState> ResetAsync(CancellationToken ct = default)
    {
        var rows = await _db.AboutEntries.Where(x => x.Key == KName || x.Key == KSub || x.Key == KLogo).ToListAsync(ct);
        var logo = rows.FirstOrDefault(r => r.Key == KLogo)?.ValueAr;
        foreach (var r in rows) { r.IsDeleted = true; r.UpdatedBy = _user.UserId; r.UpdatedAt = DateTime.UtcNow; }
        await _db.SaveChangesAsync(ct);
        if (!string.IsNullOrEmpty(logo)) _files.Delete(logo);
        return await ReloadAsync(ct);
    }

    private async Task<BrandingState> ReloadAsync(CancellationToken ct) { _cache.Remove(CacheKey); return await GetAsync(ct); }

    private async Task SetAsync(string key, string value, CancellationToken ct)
    {
        var e = await _db.AboutEntries.FirstOrDefaultAsync(x => x.Key == key, ct);
        if (e == null) { e = new AboutEntry { Key = key, CreatedBy = _user.UserId }; _db.AboutEntries.Add(e); }
        e.ValueAr = value; e.ValueEn = value; e.UpdatedBy = _user.UserId; e.UpdatedAt = DateTime.UtcNow;
    }
}
