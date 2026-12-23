namespace Saleeb.Application.Common;

public sealed class JwtOptions
{
    public string Issuer { get; set; } = "";
    public string Audience { get; set; } = "";
    public string SigningKey { get; set; } = "";
    public int AccessMinutes { get; set; } = 15;
    public int RefreshDays { get; set; } = 30;
}

public sealed class StorageOptions
{
    public string Path { get; set; } = "storage";
    public string PublicBaseUrl { get; set; } = "";
    public long MaxImageBytes { get; set; } = 5 * 1024 * 1024;
    public long MaxVideoBytes { get; set; } = 50 * 1024 * 1024;
    public int MaxFilesPerUser { get; set; } = 500;
    public long MaxBytesPerUser { get; set; } = 512L * 1024 * 1024;
}

