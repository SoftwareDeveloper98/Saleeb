using System.Text.Json;
using System.Text.Json.Serialization;

namespace Saleeb.Application.Features.Scripture;

// Import / catalog contracts (ported from Backend 2's Scripture module).
public sealed record BibleVerseInput(int Number, string Text);
public sealed record BibleChapterInput(string Edition, string BookCode, string BookName, int Number, IReadOnlyList<BibleVerseInput> Verses);
public sealed record BibleBookDto(string Code, string Name);
public sealed record BibleChapterDto(int Number, IReadOnlyList<BibleVerseInput> Verses);

// Reading contracts (ported from Backend 2's Bible reading endpoints).
public sealed record ChapterRequest(string BookCode, int Chapter);
public sealed record VerseRef(string BookCode, int Chapter, int Verse);
public sealed record BookmarkInput(VerseRef? Ref);
public sealed record BibleBookInfoDto(string Code, string? NameAr, string? NameEn, int Chapters, bool? IsOldTestament, int Order);
public sealed record BibleHomeDto(
    IReadOnlyList<BibleBookInfoDto> Books,
    IReadOnlyList<string> Available,
    [property: JsonConverter(typeof(ReadChaptersConverter))] IReadOnlyDictionary<string, IReadOnlyList<int>> ReadChapters,
    VerseRef? LastRead);

/// <summary>
/// Preserves book-code casing (<c>"JHN"</c>, not <c>"jhn"</c>) for the read-chapters map. The API's global
/// <c>DictionaryKeyPolicy</c> camel-cases dictionary keys, which would break Backend 2's contract for this field.
/// </summary>
public sealed class ReadChaptersConverter : JsonConverter<IReadOnlyDictionary<string, IReadOnlyList<int>>>
{
    public override IReadOnlyDictionary<string, IReadOnlyList<int>> Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
    {
        var result = new Dictionary<string, IReadOnlyList<int>>();
        if (reader.TokenType != JsonTokenType.StartObject) throw new JsonException("Expected an object.");
        while (reader.Read())
        {
            if (reader.TokenType == JsonTokenType.EndObject) return result;
            var key = reader.GetString() ?? "";
            var chapters = JsonSerializer.Deserialize<List<int>>(ref reader, options) ?? new List<int>();
            result[key] = chapters;
        }
        throw new JsonException("Unexpected end of JSON.");
    }

    public override void Write(Utf8JsonWriter writer, IReadOnlyDictionary<string, IReadOnlyList<int>> value, JsonSerializerOptions options)
    {
        writer.WriteStartObject();
        foreach (var (key, chapters) in value)
        {
            writer.WritePropertyName(key); // exact key, bypassing DictionaryKeyPolicy
            writer.WriteStartArray();
            foreach (var chapter in chapters) writer.WriteNumberValue(chapter);
            writer.WriteEndArray();
        }
        writer.WriteEndObject();
    }
}
public sealed record BibleChapterResponse(BibleBookInfoDto Book, int Chapter, IReadOnlyList<string> Verses);
public sealed record BibleSearchHit(VerseRef Ref, string Text);
public sealed record BibleBookmarkDto(VerseRef Ref, string Text, DateTime CreatedAt);

// Agpeya contracts.
public sealed record AgpeyaHourDto(string Id, int Order, string NameAr, string NameEn, string Time, bool HasText);
public sealed record AgpeyaPrayerDto(AgpeyaHourDto Hour, string Source, IReadOnlyList<AgpeyaSectionOptions> Sections);
