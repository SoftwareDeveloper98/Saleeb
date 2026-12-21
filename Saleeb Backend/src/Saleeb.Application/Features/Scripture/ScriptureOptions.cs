namespace Saleeb.Application.Features.Scripture;

/// <summary>Configuration for the merged Scripture module (section <c>Scripture</c>).</summary>
public sealed class ScriptureOptions
{
    /// <summary>Edition served by the "current edition" endpoints. When empty the first imported edition is used.</summary>
    public string? DefaultEdition { get; set; }

    /// <summary>
    /// Optional GUID of the account allowed to import chapters. When empty, administrators may import.
    /// (Backend 2 used a configuration-only user id; keeping it configurable preserves that deployment model.)
    /// </summary>
    public string? ImporterUserId { get; set; }

    /// <summary>Optional display metadata per book code: NameAr, NameEn, Order, IsOldTestament.</summary>
    public Dictionary<string, BibleBookMetaOptions> Books { get; set; } = new();
}

public sealed class BibleBookMetaOptions
{
    public string? NameAr { get; set; }
    public string? NameEn { get; set; }
    public int? Order { get; set; }
    public bool? IsOldTestament { get; set; }
}

/// <summary>Configuration for the Agpeya prayers (section <c>Agpeya</c>). Text is never bundled.</summary>
public sealed class AgpeyaOptions
{
    public Dictionary<string, AgpeyaPrayerOptions> Hours { get; set; } = new();
}

public sealed class AgpeyaPrayerOptions
{
    public string Source { get; set; } = "";
    public AgpeyaSectionOptions[] Sections { get; set; } = Array.Empty<AgpeyaSectionOptions>();
}

public sealed class AgpeyaSectionOptions
{
    public string Title { get; set; } = "";
    public string[] Paragraphs { get; set; } = Array.Empty<string>();
}
