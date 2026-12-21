using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Saleeb.Application.Features;

public sealed record OnboardingDraftDto(JsonElement Config, bool HasChanges);

public interface IOnboardingService
{
    Task<JsonElement?> Published(CancellationToken ct);
    Task<OnboardingDraftDto?> Draft(CancellationToken ct);
    Task<OnboardingDraftDto> SaveDraft(JsonElement config, CancellationToken ct);
    Task<JsonElement> Publish(CancellationToken ct);
    Task<ApiResult> Discard(CancellationToken ct);
    Task<ApiResult> Reset(CancellationToken ct);
}

/// <summary>First-run onboarding pages: one app-wide config with a draft and a published copy (administrator only to change).</summary>
public sealed class OnboardingService : ServiceBase, IOnboardingService
{
    private const string Pub = "onboarding.published", Dr = "onboarding.draft";
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly ContentStore _store;
    public OnboardingService(IAppDbContext db, IAccessService a, ContentStore store) { _db = db; _a = a; _store = store; }

    private async Task AdminAsync(CancellationToken ct) { var s = await _a.ScopeAsync(ct); if (!s.IsAdmin) throw ApiException.Forbidden("Only the administrator edits onboarding."); }
    private Task<AppSetting?> Row(string key, CancellationToken ct) => _db.AppSettings.FirstOrDefaultAsync(x => x.Key == key, ct);
    private static JsonElement Parse(string j) => JsonDocument.Parse(j).RootElement.Clone();

    public async Task<JsonElement?> Published(CancellationToken ct) { var r = await Row(Pub, ct); return r == null ? null : Parse(r.Json); }

    public async Task<OnboardingDraftDto?> Draft(CancellationToken ct)
    {
        await AdminAsync(ct);
        var d = await Row(Dr, ct); var p = await Row(Pub, ct);
        if (d == null) return p == null ? null : new OnboardingDraftDto(Parse(p.Json), false);
        return new OnboardingDraftDto(Parse(d.Json), p == null || Norm(p.Json) != Norm(d.Json));
    }

    private static string Norm(string j) => JsonNode.Parse(j)?.ToJsonString() ?? "";

    private static void Validate(JsonElement c)
    {
        if (c.ValueKind != JsonValueKind.Object) throw ApiException.Validation("config", "Config must be an object.");
        if (!c.TryGetProperty("pages", out var pages) || pages.ValueKind != JsonValueKind.Array) throw ApiException.Validation("pages", "pages must be an array.");
        if (pages.GetArrayLength() > 20) throw ApiException.Validation("pages", "At most 20 pages.");
        if (c.GetRawText().Length > 200_000) throw ApiException.Validation("config", "Config is too large.");
    }

    public async Task<OnboardingDraftDto> SaveDraft(JsonElement config, CancellationToken ct)
    {
        await AdminAsync(ct); Validate(config);
        var d = await Row(Dr, ct); if (d == null) { d = new AppSetting { Key = Dr, CreatedBy = _a.UserId }; _db.AppSettings.Add(d); }
        d.Json = config.GetRawText(); d.UpdatedBy = _a.UserId; await _db.SaveChangesAsync(ct);
        return (await Draft(ct))!;
    }

    public async Task<JsonElement> Publish(CancellationToken ct)
    {
        await AdminAsync(ct);
        var d = await Row(Dr, ct) ?? throw ApiException.Conflict("There is no draft to publish.", "no_draft");
        var p = await Row(Pub, ct); if (p == null) { p = new AppSetting { Key = Pub, CreatedBy = _a.UserId }; _db.AppSettings.Add(p); }
        var node = JsonNode.Parse(d.Json)!.AsObject();
        var prevRev = p.Json.Length > 2 && JsonNode.Parse(p.Json) is JsonObject po && po["revision"] is JsonValue rv && rv.TryGetValue<int>(out var r0) ? r0 : 0;
        var draftRev = node["revision"] is JsonValue dv && dv.TryGetValue<int>(out var r1) ? r1 : 0;
        node["revision"] = Math.Max(draftRev, prevRev);   // an editor bumps `revision` to re-show onboarding; publishing never lowers it
        p.Json = node.ToJsonString(); p.UpdatedBy = _a.UserId; d.IsDeleted = true;
        await _db.SaveChangesAsync(ct); return Parse(p.Json);
    }

    public async Task<ApiResult> Discard(CancellationToken ct)
    { await AdminAsync(ct); var d = await Row(Dr, ct); if (d != null) { d.IsDeleted = true; await _db.SaveChangesAsync(ct); } return NoContent(); }

    /// <summary>Back to the shipped default: drops the published copy and the draft (clients fall back to the built-in pages).</summary>
    public async Task<ApiResult> Reset(CancellationToken ct)
    {
        await AdminAsync(ct);
        foreach (var r in await _db.AppSettings.Where(x => x.Key == Pub || x.Key == Dr).ToListAsync(ct)) r.IsDeleted = true;
        await _db.SaveChangesAsync(ct); return NoContent();
    }
}
