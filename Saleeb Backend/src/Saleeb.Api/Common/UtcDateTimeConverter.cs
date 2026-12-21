using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Saleeb.Api.Common;

/// <summary>All dates are exchanged as ISO-8601 UTC ("2026-12-14T09:30:00Z").</summary>
public sealed class UtcDateTimeConverter : JsonConverter<DateTime>
{
    public override DateTime Read(ref Utf8JsonReader r, Type t, JsonSerializerOptions o)
    {
        var s = r.GetString();
        if (!DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal, out var d)) throw new JsonException($"Invalid date '{s}'.");
        return DateTime.SpecifyKind(d, DateTimeKind.Utc);
    }
    public override void Write(Utf8JsonWriter w, DateTime v, JsonSerializerOptions o) => w.WriteStringValue(DateTime.SpecifyKind(v, v.Kind == DateTimeKind.Local ? DateTimeKind.Local : DateTimeKind.Utc).ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture));
}

