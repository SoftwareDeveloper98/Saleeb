namespace Saleeb.Application.Features;

public sealed record LegalConsentStatusDto(
    string CurrentVersion,
    IReadOnlyList<LegalConsentItemDto> Consents,
    bool IsCurrent);

public sealed record LegalConsentItemDto(string DocumentKey, string Version, DateTime AcceptedAt, string Source, bool IsCurrent);
