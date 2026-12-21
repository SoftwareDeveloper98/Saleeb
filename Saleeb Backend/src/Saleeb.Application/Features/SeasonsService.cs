using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Saleeb.Application.Features;

public interface ISeasonsService
{
    Task<JsonObject> Catalog(CancellationToken ct);
    Task<ApiResult> SaveSettings(JsonObject settings, CancellationToken ct);
    Task<ApiResult> SaveSeason(string id, JsonObject season, CancellationToken ct);
    Task<ApiResult> DeleteSeason(string id, CancellationToken ct);
    Task<ApiResult> SaveTheme(string id, JsonObject theme, CancellationToken ct);
    Task<ApiResult> DeleteTheme(string id, CancellationToken ct);
    Task<ApiResult> SaveContent(string seasonId, JsonObject content, CancellationToken ct);
    Task<ApiResult> Reset(CancellationToken ct);
}

/// <summary>
/// The seasonal calendar (occasions), their looks (themes) and words (content): a built-in default catalog shipped with the server,
/// plus the administrator's edits kept as one document (`seasons.edits`) and the schedule/override settings (`seasons.settings`).
/// Reading is public (the look is applied before sign-in); every change is administrator-only.
/// </summary>
public sealed class SeasonsService : ServiceBase, ISeasonsService
{
    private const string EditsKey = "seasons.edits", SettingsKey = "seasons.settings";
    private readonly IAppDbContext _db; private readonly IAccessService _a;
    public SeasonsService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }

    private static JsonObject Default()
    {
        using var s = typeof(SeasonsService).Assembly.GetManifestResourceStream("seasons.default.json") ?? throw new InvalidOperationException("Embedded seasons default is missing.");
        return JsonNode.Parse(s)!.AsObject();
    }

    private async Task AdminAsync(CancellationToken ct) { var s = await _a.ScopeAsync(ct); if (!s.IsAdmin) throw ApiException.Forbidden("Only the administrator edits seasons."); }
    private async Task<JsonObject> Edits(CancellationToken ct)
    {
        var r = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == EditsKey, ct);
        var o = r == null ? new JsonObject() : (JsonNode.Parse(r.Json) as JsonObject ?? new JsonObject());
        foreach (var k in new[] { "seasons", "themes", "content" }) o[k] ??= new JsonObject();
        o["deleted"] ??= new JsonArray();
        return o;
    }
    private async Task Put(string key, JsonObject value, CancellationToken ct)
    {
        var r = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == key, ct);
        if (r == null) { r = new AppSetting { Key = key, CreatedBy = _a.UserId }; _db.AppSettings.Add(r); }
        r.Json = value.ToJsonString(); r.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct);
    }

    private static JsonObject Clone(JsonNode n) => JsonNode.Parse(n.ToJsonString())!.AsObject();

    public async Task<JsonObject> Catalog(CancellationToken ct)
    {
        var d = Default(); var e = await Edits(ct);
        var seasons = new Dictionary<string, JsonObject>(); var themes = new Dictionary<string, JsonObject>(); var content = new Dictionary<string, JsonObject>();
        foreach (var n in d["seasons"]!.AsArray()) seasons[n!["id"]!.GetValue<string>()] = Clone(n!);
        foreach (var n in d["themes"]!.AsArray()) themes[n!["id"]!.GetValue<string>()] = Clone(n!);
        foreach (var n in d["content"]!.AsArray()) content[n!["seasonId"]!.GetValue<string>()] = Clone(n!);
        foreach (var kv in e["seasons"]!.AsObject()) seasons[kv.Key] = Clone(kv.Value!);
        foreach (var kv in e["themes"]!.AsObject()) themes[kv.Key] = Clone(kv.Value!);
        foreach (var kv in e["content"]!.AsObject()) content[kv.Key] = Clone(kv.Value!);
        foreach (var id in e["deleted"]!.AsArray().Select(x => x!.GetValue<string>()))
        {
            if (seasons.TryGetValue(id, out var s) && s["builtIn"]?.GetValue<bool>() != true) seasons.Remove(id);
            if (themes.TryGetValue(id, out var t) && t["builtIn"]?.GetValue<bool>() != true) themes.Remove(id);
            content.Remove(id);
        }
        var set = await _db.AppSettings.FirstOrDefaultAsync(x => x.Key == SettingsKey, ct);
        return new JsonObject
        {
            ["seasons"] = new JsonArray(seasons.Values.Select(v => (JsonNode)v).ToArray()),
            ["themes"] = new JsonArray(themes.Values.Select(v => (JsonNode)v).ToArray()),
            ["content"] = new JsonArray(content.Values.Select(v => (JsonNode)v).ToArray()),
            ["settings"] = set == null ? new JsonObject() : JsonNode.Parse(set.Json),
        };
    }

    private static void Name(JsonObject o)
    {
        if (string.IsNullOrWhiteSpace(o["nameAr"]?.GetValue<string>()) && string.IsNullOrWhiteSpace(o["nameEn"]?.GetValue<string>())) throw ApiException.Validation("name", "seasons.needName");
    }

    public async Task<ApiResult> SaveSettings(JsonObject settings, CancellationToken ct)
    { await AdminAsync(ct); if (settings.ToJsonString().Length > 100_000) throw ApiException.Validation("settings", "Too large."); await Put(SettingsKey, settings, ct); return NoContent(); }

    public async Task<ApiResult> SaveSeason(string id, JsonObject season, CancellationToken ct)
    {
        await AdminAsync(ct); Name(season); season["id"] = id;
        var e = await Edits(ct); e["seasons"]![id] = season; Remove(e, id); await Put(EditsKey, e, ct); return NoContent();
    }

    private static void Remove(JsonObject e, string id) { var a = e["deleted"]!.AsArray(); foreach (var x in a.Where(x => x!.GetValue<string>() == id).ToList()) a.Remove(x); }

    public async Task<ApiResult> DeleteSeason(string id, CancellationToken ct)
    {
        await AdminAsync(ct); var cat = await Catalog(ct);
        var s = cat["seasons"]!.AsArray().FirstOrDefault(x => x!["id"]!.GetValue<string>() == id) ?? throw ApiException.NotFound("Season");
        if (s["builtIn"]?.GetValue<bool>() == true) throw ApiException.Validation("id", "seasons.cannotDeleteBuiltIn");
        var e = await Edits(ct); e["seasons"]!.AsObject().Remove(id); e["content"]!.AsObject().Remove(id); e["deleted"]!.AsArray().Add(id); await Put(EditsKey, e, ct); return NoContent();
    }

    public async Task<ApiResult> SaveTheme(string id, JsonObject theme, CancellationToken ct)
    {
        await AdminAsync(ct); Name(theme); theme["id"] = id;
        var e = await Edits(ct); e["themes"]![id] = theme; Remove(e, id); await Put(EditsKey, e, ct); return NoContent();
    }

    public async Task<ApiResult> DeleteTheme(string id, CancellationToken ct)
    {
        await AdminAsync(ct); var cat = await Catalog(ct);
        var t = cat["themes"]!.AsArray().FirstOrDefault(x => x!["id"]!.GetValue<string>() == id) ?? throw ApiException.NotFound("Theme");
        if (t["builtIn"]?.GetValue<bool>() == true) throw ApiException.Validation("id", "seasons.cannotDeleteBuiltIn");
        if (cat["seasons"]!.AsArray().Any(x => x!["themeId"]?.GetValue<string>() == id)) throw ApiException.Conflict("A season still uses this theme.", "theme_in_use");
        var e = await Edits(ct); e["themes"]!.AsObject().Remove(id); e["deleted"]!.AsArray().Add(id); await Put(EditsKey, e, ct); return NoContent();
    }

    public async Task<ApiResult> SaveContent(string seasonId, JsonObject content, CancellationToken ct)
    { await AdminAsync(ct); content["seasonId"] = seasonId; var e = await Edits(ct); e["content"]![seasonId] = content; await Put(EditsKey, e, ct); return NoContent(); }

    public async Task<ApiResult> Reset(CancellationToken ct)
    {
        await AdminAsync(ct);
        foreach (var r in await _db.AppSettings.Where(x => x.Key == EditsKey || x.Key == SettingsKey).ToListAsync(ct)) r.IsDeleted = true;
        await _db.SaveChangesAsync(ct); return NoContent();
    }
}
