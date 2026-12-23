namespace Saleeb.Application.Features;

/// <summary>Published legal document metadata (versions are bumped when counsel approves new copy).</summary>
public sealed record LegalDocumentInfo(string Key, string TitleEn, string TitleAr, string Path, string Version);

public static class LegalDocuments
{
    public const string CurrentVersion = "2026-12-23";
    public const string PrivacyKey = "privacy";
    public const string TermsKey = "terms";
    public const string CommunityStandardsKey = "community-standards";

    public static readonly IReadOnlyList<LegalDocumentInfo> All =
    [
        new(PrivacyKey, "Privacy Policy", "سياسة الخصوصية", "/privacy", CurrentVersion),
        new(TermsKey, "Terms of Use", "شروط الاستخدام", "/terms", CurrentVersion),
        new(CommunityStandardsKey, "Community Standards", "معايير المجتمع", "/community-standards", CurrentVersion),
    ];

    public static LegalDocumentInfo? Find(string? key) =>
        All.FirstOrDefault(d => string.Equals(d.Key, key, StringComparison.OrdinalIgnoreCase));
}

/// <summary>Legal/consent enforcement options. Production requires current-version consent and age/guardian capture.</summary>
public sealed record LegalOptions(bool RequireConsent, string Version);
