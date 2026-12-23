using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Services;

namespace Saleeb.Application.Features;

public sealed record ResetSubmit(string Identifier, bool StudentMode);
public sealed record ResetReject(string? Note);
public sealed record ResetNoteRequest(string Text);
public sealed record ResetSetPassword(string Password);

public interface IPasswordResetService
{
    Task SubmitAsync(ResetSubmit r, CancellationToken ct);
    Task<JsonArray> ListAsync(string? status, string? q, CancellationToken ct);
    Task<JsonObject> DetailAsync(Guid id, CancellationToken ct);
    Task<int> PendingCountAsync(CancellationToken ct);
    Task<ApiResult> StartReviewAsync(Guid id, CancellationToken ct);
    Task<ApiResult> ApproveAsync(Guid id, CancellationToken ct);
    Task<ApiResult> RejectAsync(Guid id, string? note, CancellationToken ct);
    Task<ApiResult> SetPasswordAsync(Guid id, string password, CancellationToken ct);
    Task<string> GenerateTemporaryAsync(Guid id, CancellationToken ct);
    Task<ApiResult> AddNoteAsync(Guid id, string text, CancellationToken ct);
    Task<ApiResult> CancelAsync(Guid id, CancellationToken ct);
    Task<JsonArray> HistoryAsync(Guid id, CancellationToken ct);
}

/// <summary>
/// Forgotten-password requests. Anyone may file one (the answer never says whether the account exists); only the people
/// above the account in the responsibility chain may process it, re-checked from the CURRENT assignments on every call:
/// Student: servant of its group, then assistant secretaries of the group, the family secretary, an admin.
/// Servant: assistant secretaries of its groups, the family secretary, an admin. Assistant secretary: secretary, admin.
/// Secretary: admin. Admin: nobody (no request is filed for an admin). Nobody handles their own request.
/// The new password is never stored or logged; a temporary one is returned once and the account must change it at next login.
/// </summary>
public sealed class PasswordResetService : ServiceBase, IPasswordResetService
{
    private static readonly TimeSpan Lifetime = TimeSpan.FromDays(7);
    private static readonly string[] Open = { "pending", "inReview", "approved" };
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly IPasswordService _pw; private readonly IAuthStateCache _auth; private readonly IClock _clock;

    public PasswordResetService(IAppDbContext db, IAccessService a, IPasswordService pw, IAuthStateCache auth, IClock clock) { _db = db; _a = a; _pw = pw; _auth = auth; _clock = clock; }

    private DateTime Now => DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);

    // ------------------------------------------------------------ filing (anonymous)
    public async Task SubmitAsync(ResetSubmit r, CancellationToken ct)
    {
        var id = (r.Identifier ?? "").Trim(); if (id.Length is 0 or > 100) return; // always the same answer: no account enumeration
        var u = await _db.Users.FirstOrDefaultAsync(x => (x.NationalId == id || x.Username == id || x.LegacyCode == id || x.Phone == id) && x.Status == "active", ct);
        if (u == null || u.Role == Roles.Admin) return;                       // admins recover independently
        if (r.StudentMode && u.Role != Roles.Student) return;                 // the student form only serves students
        if (await _db.PasswordResetRequests.AnyAsync(x => x.TargetUserId == u.Id && Open.Contains(x.Status) && x.ExpiresAt > Now, ct)) return;
        var fam = await _db.FamilyMembers.Where(m => m.UserId == u.Id).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        var identifierType = id == u.NationalId ? "nationalId" : id == u.Phone ? "phone" : id == u.LegacyCode ? "studentId" : "username";
        var req = new PasswordResetRequest { TargetUserId = u.Id, FamilyId = fam, IdentifierType = identifierType, ExpiresAt = Now + Lifetime };
        _db.PasswordResetRequests.Add(req);
        _db.PasswordResetEvents.Add(new PasswordResetEvent { RequestId = req.Id, ActorId = null, Action = "submitted", At = Now });
        await _db.SaveChangesAsync(ct);
    }

    // ------------------------------------------------------------ the chain
    private async Task<List<List<Guid>>> TiersAsync(User t, CancellationToken ct)
    {
        var now = Now;
        var fam = await _db.FamilyMembers.Where(m => m.UserId == t.Id).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        async Task<List<Guid>> Active(IQueryable<Guid> ids, string role) => await _db.Users.Where(u => ids.Contains(u.Id) && u.Role == role && u.Status == "active").OrderBy(u => u.CreatedAt).ThenBy(u => u.FullName).ThenBy(u => u.Id).Select(u => u.Id).ToListAsync(ct);
        IQueryable<Guid> InGroups(IQueryable<Guid> groups, string assignmentRole) => _db.GroupAssignments.Where(a => groups.Contains(a.GroupId) && a.AssignmentRole == assignmentRole && (a.To == null || a.To > now)).Select(a => a.UserId);
        IQueryable<Guid> GroupsOf(Guid user, string assignmentRole) => _db.GroupAssignments.Where(a => a.UserId == user && a.AssignmentRole == assignmentRole && (a.To == null || a.To > now)).Select(a => a.GroupId);
        var secretaries = fam == null ? new List<Guid>() : await Active(_db.FamilyMembers.Where(m => m.FamilyId == fam).Select(m => m.UserId), Roles.Secretary);
        var admins = await _db.Users.Where(u => u.Role == Roles.Admin && u.Status == "active").Select(u => u.Id).ToListAsync(ct);
        List<List<Guid>> raw = t.Role switch
        {
            Roles.Student => new() { await Active(InGroups(GroupsOf(t.Id, "student"), "servant"), Roles.Servant), await Active(InGroups(GroupsOf(t.Id, "student"), "assistant_secretary"), Roles.AssistantSecretary), secretaries, admins },
            Roles.Servant => new() { await Active(InGroups(GroupsOf(t.Id, "servant"), "assistant_secretary"), Roles.AssistantSecretary), secretaries, admins },
            Roles.AssistantSecretary => new() { secretaries, admins },
            Roles.Secretary => new() { admins },
            _ => new(),
        };
        var seen = new HashSet<Guid>(); var res = new List<List<Guid>>();
        foreach (var tier in raw) { var d = tier.Where(seen.Add).ToList(); if (d.Count > 0) res.Add(d); }
        return res;
    }

    private async Task<(PasswordResetRequest req, User target, bool canProcess, List<List<Guid>> tiers)> LoadAsync(Guid id, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (s.IsStudent) throw ApiException.Forbidden();
        var req = await _db.PasswordResetRequests.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Request");
        var target = await _db.Users.FirstOrDefaultAsync(u => u.Id == req.TargetUserId, ct) ?? throw ApiException.NotFound("Request");
        var tiers = await TiersAsync(target, ct);
        var can = s.UserId != target.Id && tiers.Any(t => t.Contains(s.UserId));
        if (!can) throw ApiException.NotFound("Request"); // not in the chain: the request does not exist for you
        if (Open.Contains(req.Status) && req.ExpiresAt <= Now) { req.Status = "expired"; req.Resolution = "expired"; req.ProcessedAt = Now; _db.PasswordResetEvents.Add(new PasswordResetEvent { RequestId = req.Id, Action = "expired", At = Now }); await _db.SaveChangesAsync(ct); }
        return (req, target, true, tiers);
    }

    private async Task GuardOpenAsync(PasswordResetRequest r, string permission, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("password_resets." + permission, r.FamilyId, ct);
        if (!Open.Contains(r.Status)) throw ApiException.Conflict($"The request is {r.Status}.", "request_closed");
    }

    private void Log(PasswordResetRequest r, string action, string? detail = null) => _db.PasswordResetEvents.Add(new PasswordResetEvent { RequestId = r.Id, ActorId = _a.UserId, Action = action, Detail = detail, At = Now });

    private void Close(PasswordResetRequest r, string status, string resolution) { r.Status = status; r.Resolution = resolution; r.ProcessedBy = _a.UserId; r.ProcessedAt = Now; }

    // ------------------------------------------------------------ reading
    private async Task<JsonObject> ToJson(PasswordResetRequest r, User t, List<List<Guid>> tiers, bool full, CancellationToken ct)
    {
        var famInfo = r.FamilyId == null ? null : await _db.Families.Where(f => f.Id == r.FamilyId).Select(f => new { f.Name, f.NameEn }).FirstOrDefaultAsync(ct);
        var famName = famInfo?.Name ?? "";
        var now = Now;
        var g = await (from a in _db.GroupAssignments where a.UserId == t.Id && (a.To == null || a.To > now) join gr in _db.Groups on a.GroupId equals gr.Id join st in _db.Stages on gr.StageId equals st.Id select new { Group = gr.Name, GroupEn = gr.NameEn, Stage = st.Name, StageEn = st.NameEn }).FirstOrDefaultAsync(ct);
        var ids = tiers.SelectMany(x => x).Concat(r.ProcessedBy == null ? Array.Empty<Guid>() : new[] { r.ProcessedBy.Value }).Distinct().ToList();
        var names = await _db.Users.Where(u => ids.Contains(u.Id)).Select(u => new { u.Id, N = u.DisplayName ?? u.FullName }).ToDictionaryAsync(u => u.Id, u => u.N, ct);
        string N(Guid i) => names.TryGetValue(i, out var n) ? n : "";
        var j = new JsonObject
        {
            ["id"] = r.Id.ToString(), ["targetUserId"] = t.Id.ToString(), ["targetName"] = t.DisplayName ?? t.FullName, ["targetAccountId"] = t.LegacyCode ?? t.Username ?? t.Phone ?? "", ["targetRole"] = t.Role,
            ["status"] = r.Status, ["requestedAt"] = r.CreatedAt.ToString("o"), ["identifierType"] = r.IdentifierType, ["familyName"] = famName, ["stageName"] = g?.Stage ?? "", ["groupName"] = g?.Group ?? "",
            ["familyNameEn"] = famInfo?.NameEn ?? "", ["stageNameEn"] = g?.StageEn ?? "", ["groupNameEn"] = g?.GroupEn ?? "",
            ["managerNames"] = new JsonArray((tiers.FirstOrDefault() ?? new()).Select(i => (JsonNode?)N(i)).ToArray()), ["handlerNames"] = new JsonArray(tiers.SelectMany(x => x).Select(i => (JsonNode?)N(i)).ToArray()),
            ["processedAt"] = r.ProcessedAt?.ToString("o"), ["processedByName"] = r.ProcessedBy == null ? null : N(r.ProcessedBy.Value), ["resolution"] = r.Resolution, ["canProcess"] = Open.Contains(r.Status), ["expiresAt"] = r.ExpiresAt.ToString("o"),
        };
        var notes = new JsonArray();
        if (full)
        {
            var ev = await _db.PasswordResetEvents.Where(e => e.RequestId == r.Id && e.Action == "note").OrderBy(e => e.At).ToListAsync(ct);
            var an = ev.Where(e => e.ActorId != null).Select(e => e.ActorId!.Value).Distinct().ToList();
            var auth = await _db.Users.Where(u => an.Contains(u.Id)).Select(u => new { u.Id, N = u.DisplayName ?? u.FullName }).ToDictionaryAsync(u => u.Id, u => u.N, ct);
            foreach (var e in ev) notes.Add(new JsonObject { ["at"] = e.At.ToString("o"), ["byName"] = e.ActorId != null && auth.TryGetValue(e.ActorId.Value, out var n) ? n : "", ["text"] = e.Detail ?? "" });
        }
        j["notes"] = notes; return j;
    }

    public async Task<JsonArray> ListAsync(string? status, string? q, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (s.IsStudent) throw ApiException.Forbidden();
        await _a.RequirePermissionAsync("password_resets.view", null, ct);
        var query = _db.PasswordResetRequests.AsQueryable();
        if (!s.IsAdmin) query = query.Where(r => r.FamilyId != null && s.FamilyIds.Contains(r.FamilyId.Value));
        if (!string.IsNullOrWhiteSpace(status)) query = query.Where(r => r.Status == status);
        var rows = await query.OrderByDescending(r => r.CreatedAt).Take(300).ToListAsync(ct);
        var res = new JsonArray(); var now = Now;
        foreach (var r in rows)
        {
            var t = await _db.Users.FirstOrDefaultAsync(u => u.Id == r.TargetUserId, ct); if (t == null || t.Id == s.UserId) continue;
            var tiers = await TiersAsync(t, ct); if (!tiers.Any(x => x.Contains(s.UserId))) continue;
            if (Open.Contains(r.Status) && r.ExpiresAt <= now) { r.Status = "expired"; r.Resolution = "expired"; r.ProcessedAt = now; _db.PasswordResetEvents.Add(new PasswordResetEvent { RequestId = r.Id, Action = "expired", At = now }); }
            if (!string.IsNullOrWhiteSpace(status) && r.Status != status) continue;
            var j = await ToJson(r, t, tiers, false, ct);
            if (!string.IsNullOrWhiteSpace(q) && !(S(j["targetName"]).Contains(q, StringComparison.OrdinalIgnoreCase) || S(j["targetAccountId"]).Contains(q, StringComparison.OrdinalIgnoreCase))) continue;
            res.Add(j);
        }
        await _db.SaveChangesAsync(ct); return res;
    }
    private static string S(JsonNode? n) => n?.GetValue<string>() ?? "";

    public async Task<JsonObject> DetailAsync(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("password_resets.view", null, ct);
        var (r, t, _, tiers) = await LoadAsync(id, ct); return await ToJson(r, t, tiers, true, ct);
    }

    public async Task<int> PendingCountAsync(CancellationToken ct) => (await ListAsync("pending", null, ct)).Count;

    // ------------------------------------------------------------ processing
    public async Task<ApiResult> StartReviewAsync(Guid id, CancellationToken ct)
    {
        var (r, _, _, _) = await LoadAsync(id, ct); await GuardOpenAsync(r, "start_review", ct);
        if (r.Status != "pending") throw ApiException.Conflict("Only a pending request can be put in review.", "invalid_transition");
        r.Status = "inReview"; Log(r, "review_started"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> ApproveAsync(Guid id, CancellationToken ct)
    {
        var (r, _, _, _) = await LoadAsync(id, ct); await GuardOpenAsync(r, "approve", ct);
        if (r.Status == "approved") return NoContent();
        r.Status = "approved"; Log(r, "approved"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> RejectAsync(Guid id, string? note, CancellationToken ct)
    {
        var (r, _, _, _) = await LoadAsync(id, ct); await GuardOpenAsync(r, "reject", ct);
        if (note is { Length: > 500 }) throw ApiException.Validation("note", "The note is too long (max 500).");
        Close(r, "rejected", "rejected"); Log(r, "rejected", note); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> CancelAsync(Guid id, CancellationToken ct)
    {
        var (r, _, _, _) = await LoadAsync(id, ct); await GuardOpenAsync(r, "reject", ct);
        Close(r, "cancelled", "cancelled"); Log(r, "cancelled"); await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> AddNoteAsync(Guid id, string text, CancellationToken ct)
    {
        var (r, _, _, _) = await LoadAsync(id, ct); await _a.RequirePermissionAsync("password_resets.add_note", r.FamilyId, ct);
        text = (text ?? "").Trim(); if (text.Length is 0 or > 1000) throw ApiException.Validation("text", "A note needs 1-1000 characters.");
        Log(r, "note", text); await _db.SaveChangesAsync(ct); return NoContent();
    }

    private async Task Apply(PasswordResetRequest r, User t, string password, string resolution, CancellationToken ct)
    {
        t.PasswordHash = _pw.Hash(password); t.MustChangePassword = true; t.CredentialVersion++;
        await _db.RefreshTokens.Where(x => x.UserId == t.Id && x.RevokedAt == null).ExecuteUpdateAsync(u => u.SetProperty(x => x.RevokedAt, Now), ct); // sign the account out everywhere
        Close(r, "completed", resolution); Log(r, resolution); // the password itself is never written anywhere
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.reset_password", Entity = "User", EntityId = t.Id.ToString() });
        await _db.SaveChangesAsync(ct); _auth.Invalidate(t.Id);
    }

    public async Task<ApiResult> SetPasswordAsync(Guid id, string password, CancellationToken ct)
    {
        var (r, t, _, _) = await LoadAsync(id, ct); await GuardOpenAsync(r, "set_password", ct);
        _pw.Validate(password); await Apply(r, t, password, "password_set", ct); return NoContent();
    }

    public async Task<string> GenerateTemporaryAsync(Guid id, CancellationToken ct)
    {
        var (r, t, _, _) = await LoadAsync(id, ct); await GuardOpenAsync(r, "generate_temporary", ct);
        var temp = AccountsService.Generate(); await Apply(r, t, temp, "temporary_generated", ct); return temp;
    }

    public async Task<JsonArray> HistoryAsync(Guid id, CancellationToken ct)
    {
        var (r, _, _, _) = await LoadAsync(id, ct); await _a.RequirePermissionAsync("password_resets.view_history", r.FamilyId, ct);
        var ev = await _db.PasswordResetEvents.Where(e => e.RequestId == r.Id).OrderBy(e => e.At).ToListAsync(ct);
        var an = ev.Where(e => e.ActorId != null).Select(e => e.ActorId!.Value).Distinct().ToList();
        var names = await _db.Users.Where(u => an.Contains(u.Id)).Select(u => new { u.Id, N = u.DisplayName ?? u.FullName }).ToDictionaryAsync(u => u.Id, u => u.N, ct);
        return new JsonArray(ev.Select(e => (JsonNode)new JsonObject { ["id"] = e.Id.ToString(), ["requestId"] = r.Id.ToString(), ["actorName"] = e.ActorId != null && names.TryGetValue(e.ActorId.Value, out var n) ? n : "", ["action"] = e.Action, ["at"] = e.At.ToString("o"), ["detail"] = e.Detail ?? "" }).ToArray());
    }
}
