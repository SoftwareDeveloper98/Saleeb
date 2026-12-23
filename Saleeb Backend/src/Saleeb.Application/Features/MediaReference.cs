namespace Saleeb.Application.Features;

/// <summary>
/// Validates client-supplied media references before they are persisted. Device-local paths and
/// dangerous URI schemes must never reach the database: pickers upload through
/// <c>POST /api/v1/media</c> first and send the returned URL instead.
/// </summary>
internal static class MediaReference
{
    public static string? Validate(string? value, string field)
    {
        if (string.IsNullOrWhiteSpace(value)) return null;
        var v = value.Trim();
        if (IsLocalOrUnsafe(v))
            throw ApiException.Validation(field, "Media must be uploaded through /api/v1/media or be a public URL.");
        return v;
    }

    internal static bool IsLocalOrUnsafe(string v)
    {
        var lower = v.ToLowerInvariant();
        if (lower.StartsWith("file:") || lower.StartsWith("content:") || lower.StartsWith("blob:") ||
            lower.StartsWith("data:") || lower.StartsWith("javascript:") || lower.StartsWith("vbscript:"))
            return true;
        if (lower.StartsWith("media://")) return true;
        foreach (var prefix in new[] { "/data/", "/storage/", "/var/", "/private/", "/tmp/", "/cache/", "/users/", "/home/", "/mnt/", "/sdcard/" })
            if (lower.StartsWith(prefix)) return true;
        // Windows drive paths (C:\... or C:/...).
        if (v.Length >= 3 && char.IsLetter(v[0]) && v[1] == ':' && (v[2] == '\\' || v[2] == '/')) return true;
        // Protocol-relative or non-http schemes other than server-relative paths are rejected.
        if (lower.StartsWith("//")) return true;
        if (lower.Contains("://") && !lower.StartsWith("http://") && !lower.StartsWith("https://")) return true;
        return false;
    }
}
