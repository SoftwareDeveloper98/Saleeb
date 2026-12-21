using Microsoft.Extensions.Options;

namespace Saleeb.Application.Features.Scripture;

public interface IAgpeyaService
{
    IReadOnlyList<AgpeyaHourDto> Hours();
    /// <summary>Returns null until authorized prayer text is supplied through configuration.</summary>
    AgpeyaPrayerDto? Prayer(string hourId);
}

/// <summary>
/// The seven canonical Agpeya hours. Their order and suggested times are fixed metadata;
/// prayer text comes only from configuration (<c>Agpeya:Hours:{id}</c>) and is never bundled.
/// </summary>
public sealed class AgpeyaService : IAgpeyaService
{
    private static readonly AgpeyaHourDto[] CanonicalHours =
    {
        new("prime", 1, "باكر", "Prime", "06:00", false),
        new("terce", 2, "الساعة الثالثة", "Terce", "09:00", false),
        new("sext", 3, "الساعة السادسة", "Sext", "12:00", false),
        new("none", 4, "الساعة التاسعة", "None", "15:00", false),
        new("vespers", 5, "الغروب", "Vespers", "17:00", false),
        new("compline", 6, "النوم", "Compline", "18:00", false),
        new("midnight", 7, "نصف الليل", "Midnight", "00:00", false)
    };

    private readonly AgpeyaOptions _options;

    public AgpeyaService(IOptions<AgpeyaOptions> options) => _options = options.Value;

    public IReadOnlyList<AgpeyaHourDto> Hours() =>
        CanonicalHours.Select(hour => hour with { HasText = Read(hour.Id) is not null }).ToList();

    public AgpeyaPrayerDto? Prayer(string hourId)
    {
        var hour = CanonicalHours.FirstOrDefault(h => h.Id == hourId);
        if (hour is null || Read(hour.Id) is not { } prayer) return null;
        return new AgpeyaPrayerDto(hour with { HasText = true }, prayer.Source, prayer.Sections);
    }

    private AgpeyaPrayerOptions? Read(string hourId)
    {
        var configured = _options.Hours.FirstOrDefault(x => x.Key.Equals(hourId, StringComparison.OrdinalIgnoreCase)).Value;
        if (configured is null || string.IsNullOrWhiteSpace(configured.Source) || configured.Sections is not { Length: > 0 }) return null;
        var valid = configured.Sections.All(section => section is not null
            && !string.IsNullOrWhiteSpace(section.Title)
            && section.Paragraphs is { Length: > 0 }
            && !section.Paragraphs.Any(string.IsNullOrWhiteSpace));
        return valid ? configured : null;
    }
}
