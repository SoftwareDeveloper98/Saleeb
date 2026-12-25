using System.Text.Json;

namespace Saleeb.Application.Modules.Identity.Football;

/// <summary>Curated global shortlist used by the international registration team picker.</summary>
internal static class InternationalFootballClubCatalog
{
    private static readonly Lazy<IReadOnlySet<Guid>> TopIds = new(Load);

    public static IReadOnlySet<Guid> Top150Ids => TopIds.Value;

    private static IReadOnlySet<Guid> Load()
    {
        using var stream = typeof(InternationalFootballClubCatalog).Assembly
            .GetManifestResourceStream("football.international.top150.json")
            ?? throw new InvalidOperationException("The international top-150 football club catalog is missing.");
        using var document = JsonDocument.Parse(stream);
        var ids = document.RootElement.EnumerateArray()
            .Select(row => row.GetProperty("id").GetGuid())
            .ToHashSet();
        if (ids.Count != 150)
            throw new InvalidOperationException("The international football club shortlist must contain 150 unique clubs.");
        return ids;
    }
}
