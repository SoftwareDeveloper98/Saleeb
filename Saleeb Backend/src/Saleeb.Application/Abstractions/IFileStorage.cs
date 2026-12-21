namespace Saleeb.Application.Abstractions;

/// <summary>Where uploaded files live. The default implementation is a folder on disk (Storage:Path), served read-only under /media.</summary>
public interface IFileStorage
{
    /// <summary>Stores the bytes under a new random name (<paramref name="prefix"/> + guid + extension) and returns that name.</summary>
    Task<string> SaveAsync(string prefix, string extension, byte[] bytes, CancellationToken ct = default);
    /// <summary>Removes a stored file; names that try to leave the folder are ignored.</summary>
    void Delete(string storedName);
}
