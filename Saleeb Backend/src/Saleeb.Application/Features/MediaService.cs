using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace Saleeb.Application.Features;

/// <summary>A file received by the API, independent of the web framework.</summary>
public sealed record UploadedFile(string FileName, string ContentType, long Length, Stream Content);

public interface IMediaService
{
    Task<ApiResult> Upload(UploadedFile? file, Guid? familyId, string publicBaseUrl, CancellationToken ct);
    Task<PagedResult<MediaDto>> List(PageQuery p, Guid? familyId, string publicBaseUrl, CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
}

/// <summary>Upload validation (size, extension, declared type, magic bytes) and storage under a random name.</summary>
public sealed class MediaService : ServiceBase, IMediaService
{
    private static readonly Dictionary<string, (string Mime, string Kind)> Allowed = new()
    { [".jpg"] = ("image/jpeg", "image"), [".jpeg"] = ("image/jpeg", "image"), [".png"] = ("image/png", "image"), [".webp"] = ("image/webp", "image"), [".gif"] = ("image/gif", "image"), [".mp4"] = ("video/mp4", "video"), [".mov"] = ("video/quicktime", "video"), [".webm"] = ("video/webm", "video") };
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly StorageOptions _st;
    public MediaService(IAppDbContext db, IAccessService a, IOptions<StorageOptions> st) { _db = db; _a = a; _st = st.Value; }

    internal static bool MagicOk(string ext, byte[] h) => ext switch
    {
        ".jpg" or ".jpeg" => h.Length > 3 && h[0] == 0xFF && h[1] == 0xD8 && h[2] == 0xFF,
        ".png" => h.Length > 7 && h[0] == 0x89 && h[1] == 0x50 && h[2] == 0x4E && h[3] == 0x47,
        ".gif" => h.Length > 5 && h[0] == 'G' && h[1] == 'I' && h[2] == 'F',
        ".webp" => h.Length > 11 && h[0] == 'R' && h[1] == 'I' && h[2] == 'F' && h[3] == 'F' && h[8] == 'W' && h[9] == 'E' && h[10] == 'B' && h[11] == 'P',
        ".mp4" or ".mov" => h.Length > 11 && h[4] == 'f' && h[5] == 't' && h[6] == 'y' && h[7] == 'p',
        ".webm" => h.Length > 3 && h[0] == 0x1A && h[1] == 0x45 && h[2] == 0xDF && h[3] == 0xA3,
        _ => false
    };

    private string Url(string baseUrl, string stored) => (string.IsNullOrEmpty(_st.PublicBaseUrl) ? baseUrl.TrimEnd('/') : _st.PublicBaseUrl.TrimEnd('/')) + "/media/" + stored;

    public async Task<ApiResult> Upload(UploadedFile? file, Guid? familyId, string publicBaseUrl, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct);
        if (familyId.HasValue) await _a.EnsureFamilyAsync(familyId.Value, ct);
        if (!s.IsStudent) await _a.RequirePermissionAsync("media.upload", familyId, ct);
        if (file == null || file.Length == 0) throw ApiException.Validation("file", "File is required.");
        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (!Allowed.TryGetValue(ext, out var info)) throw ApiException.Validation("file", "Unsupported file type.");
        if (!string.Equals(file.ContentType, info.Mime, StringComparison.OrdinalIgnoreCase) && !(info.Kind == "video" && file.ContentType.StartsWith("video/"))) throw ApiException.Validation("file", "Content type does not match the extension.");
        var max = info.Kind == "image" ? _st.MaxImageBytes : _st.MaxVideoBytes;
        if (file.Length > max) throw new ApiException(413, "file_too_large", $"Maximum size is {max / (1024 * 1024)} MB.");
        var head = new byte[16];
        var n = await file.Content.ReadAsync(head, ct);
        if (n < 12 || !MagicOk(ext, head)) throw ApiException.Validation("file", "File content does not match its type.");

        // Per-user storage quota (active assets only; deleted uploads no longer count).
        var owned = _db.MediaAssets.Where(m => m.OwnerId == s.UserId);
        var existingFiles = await owned.CountAsync(ct);
        var existingBytes = await owned.SumAsync(m => (long?)m.Size, ct) ?? 0;
        if (_st.MaxFilesPerUser > 0 && existingFiles >= _st.MaxFilesPerUser)
            throw new ApiException(409, "storage_quota_exceeded", "Upload limit reached. Delete old media before uploading more.");
        if (_st.MaxBytesPerUser > 0 && existingBytes + file.Length > _st.MaxBytesPerUser)
            throw new ApiException(409, "storage_quota_exceeded", "Storage quota reached. Delete old media before uploading more.");

        var stored = $"{Guid.NewGuid():N}{ext}";
        var dir = Path.GetFullPath(_st.Path); Directory.CreateDirectory(dir);
        long storedSize;
        if (info.Kind == "image")
        {
            // Buffer images, strip EXIF/XMP/text metadata (GPS, device identifiers), then write.
            using var buffer = new MemoryStream((int)Math.Min(Math.Max(file.Length, n), 8 * 1024 * 1024));
            buffer.Write(head, 0, n);
            await file.Content.CopyToAsync(buffer, ct);
            var sanitized = MediaMetadataSanitizer.Sanitize(ext, buffer.ToArray());
            storedSize = sanitized.Length;
            await File.WriteAllBytesAsync(Path.Combine(dir, stored), sanitized, ct);
        }
        else
        {
            await using var fs = new FileStream(Path.Combine(dir, stored), FileMode.CreateNew);
            await fs.WriteAsync(head.AsMemory(0, n), ct);          // the header bytes already consumed for the magic-number check
            await file.Content.CopyToAsync(fs, ct);
            storedSize = file.Length;
        }
        var m = new MediaAsset { OwnerId = s.UserId, FamilyId = familyId, FileName = Path.GetFileName(file.FileName), StoredName = stored, ContentType = info.Mime, Size = storedSize, Kind = info.Kind, CreatedBy = s.UserId };
        _db.MediaAssets.Add(m); await _db.SaveChangesAsync(ct);
        var url = Url(publicBaseUrl, stored);
        return Created(url, new MediaDto(m.Id, url, m.FileName, m.ContentType, m.Size, m.Kind));
    }

    public async Task<PagedResult<MediaDto>> List(PageQuery p, Guid? familyId, string publicBaseUrl, CancellationToken ct)
    {
        var me = _a.UserId; var q = _db.MediaAssets.AsQueryable();
        if (_a.Role != Roles.Admin) q = q.Where(m => m.OwnerId == me);
        if (familyId.HasValue) q = q.Where(m => m.FamilyId == familyId);
        var page = await q.OrderByDescending(m => m.CreatedAt).ToPagedAsync(p, m => new { m.Id, m.StoredName, m.FileName, m.ContentType, m.Size, m.Kind }, ct);
        return new PagedResult<MediaDto> { Items = page.Items.Select(m => new MediaDto(m.Id, Url(publicBaseUrl, m.StoredName), m.FileName, m.ContentType, m.Size, m.Kind)).ToList(), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
    }

    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var m = await _db.MediaAssets.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Media");
        if (m.OwnerId != _a.UserId) { if (m.FamilyId == null && _a.Role != Roles.Admin) throw ApiException.NotFound("Media"); await _a.EnsureFamilyAsync(m.FamilyId ?? Guid.Empty, ct); await _a.RequirePermissionAsync("media.delete", m.FamilyId, ct); }
        m.IsDeleted = true; await _db.SaveChangesAsync(ct);
        try { File.Delete(Path.Combine(Path.GetFullPath(_st.Path), m.StoredName)); } catch (IOException) { }
        return NoContent();
    }
}
