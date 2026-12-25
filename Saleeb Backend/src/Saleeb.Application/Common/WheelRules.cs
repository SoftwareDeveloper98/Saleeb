using System.Text.Json.Nodes;

namespace Saleeb.Application.Common;

/// <summary>Pure validation rules for a wheel document (prizes, weights and fallback warnings).</summary>
public static class WheelRules
{
    private static string S(JsonNode? n, string d = "") => n is JsonValue v && v.TryGetValue<string>(out var s) ? s : d;
    private static bool B(JsonNode? n, bool d) => n is JsonValue v && v.TryGetValue<bool>(out var b) ? b : d;
    private static double D(JsonNode? n, double d) => n is JsonValue v ? (v.TryGetValue<double>(out var x) ? x : v.TryGetValue<int>(out var i) ? i : d) : d;
    private static int? I(JsonNode? n) => n is JsonValue v ? (v.TryGetValue<int>(out var i) ? i : v.TryGetValue<double>(out var x) ? (int)x : null) : null;
    private static bool TryAgain(JsonObject p) => S(p["category"]) == "none";
    private static List<JsonObject> Segments(JsonObject w) => (w["prizes"] as JsonArray)?.OfType<JsonObject>().Where(p => B(p["enabled"], true)).ToList() ?? new();

    public static (List<string> errors, List<string> warnings, double total, Dictionary<string, double> percent) Validate(JsonObject w)
    {
        var errors = new List<string>();
        var warnings = new List<string>();
        double total = 0;
        var bad = false;
        var enabled = Segments(w);
        foreach (var p in enabled)
        {
            var x = D(p["weight"], 1);
            if (!double.IsFinite(x)) { errors.Add("wheel.v.nonFinite"); bad = true; }
            else if (x < 0) { errors.Add("wheel.v.negative"); bad = true; }
            else total += x;
        }
        if (enabled.Count == 0) errors.Add("wheel.v.noneEnabled");
        else if (!bad && total <= 0) errors.Add("wheel.v.totalZero");
        if (enabled.Count == 1) warnings.Add("wheel.v.onePrize");
        if (enabled.Count > 0 && !enabled.Any(TryAgain)) warnings.Add("wheel.v.noFallback");
        if (enabled.Any(p => D(p["weight"], 1) == 0)) warnings.Add("wheel.v.zeroWeight");
        if (enabled.Any(p => !TryAgain(p) && I(p["quantity"]) == 0)) warnings.Add("wheel.v.soldOut");
        var live = enabled.Where(p => D(p["weight"], 1) > 0 && double.IsFinite(D(p["weight"], 1))).ToList();
        var lt = live.Sum(p => D(p["weight"], 1));
        var percent = enabled.ToDictionary(p => S(p["id"]), p => lt > 0 && D(p["weight"], 1) > 0 && double.IsFinite(D(p["weight"], 1)) ? D(p["weight"], 1) / lt * 100 : 0);
        return (errors.Distinct().ToList(), warnings, total, percent);
    }
}
