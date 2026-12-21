using Microsoft.Extensions.Options;

namespace Saleeb.Infrastructure.Services;

public sealed class LocalFileStorage : IFileStorage
{
    private readonly string _dir;
    public LocalFileStorage(IOptions<StorageOptions> o) { _dir = Path.GetFullPath(o.Value.Path); Directory.CreateDirectory(_dir); }

    public async Task<string> SaveAsync(string prefix, string extension, byte[] bytes, CancellationToken ct = default)
    {
        var name = $"{prefix}{Guid.NewGuid():N}{extension}";
        await File.WriteAllBytesAsync(Path.Combine(_dir, name), bytes, ct);
        return name;
    }

    public void Delete(string storedName)
    {
        if (string.IsNullOrEmpty(storedName) || storedName.Contains('/') || storedName.Contains('\\') || storedName.Contains("..")) return;
        try { File.Delete(Path.Combine(_dir, storedName)); } catch (IOException) { /* best effort */ }
    }
}
