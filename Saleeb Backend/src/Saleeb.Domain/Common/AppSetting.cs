namespace Saleeb.Domain;

/// <summary>Generic key/value document (global feature switches). Json is validated by the owning service.</summary>
public class AppSetting : BaseEntity { public string Key { get; set; } = ""; public string Json { get; set; } = "{}"; public byte[] RowVersion { get; set; } = Array.Empty<byte>(); }
