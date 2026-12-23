using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IGamificationSubmissionsService
{
    Task<ApiResult> Submit(Guid familyId, Guid id, SubmitRequest r, CancellationToken ct);
    Task<PagedResult<SubmissionDto>> Submissions(Guid familyId, PageQuery p, string? status, Guid? challengeId, CancellationToken ct);
    Task<SubmissionDto> Review(Guid familyId, Guid submissionId, ReviewRequest r, CancellationToken ct);
}

public sealed class GamificationSubmissionsService : ServiceBase, IGamificationSubmissionsService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IPointsService _points;
    private readonly INotifier _notify;
    private readonly IClock _clock;

    public GamificationSubmissionsService(IAppDbContext db, IAccessService a, IPointsService p, INotifier n, IClock c) { _db = db; _a = a; _points = p; _notify = n; _clock = c; }



    public async Task<ApiResult> Submit(Guid familyId, Guid id, SubmitRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (!s.IsStudent) throw ApiException.Forbidden("Only students submit challenges.");
        var c = await _db.Challenges.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Challenge");
        var now = _clock.UtcNow;
        if (c.Status != "active" || now < c.StartsAt || now >= c.EndsAt) throw ApiException.Conflict("The challenge is not open.", "challenge_closed");
        var targets = await _db.GamiTargets.Where(t => t.TargetId == c.Id).Select(t => new { t.GroupId, t.StudentId }).ToListAsync(ct);
        if (targets.Count > 0) { if (!targets.Any(t => (t.GroupId.HasValue && s.GroupIds.Contains(t.GroupId.Value)) || t.StudentId == s.UserId)) throw ApiException.NotFound("Challenge"); }
        else if (c.GroupId.HasValue && !s.GroupIds.Contains(c.GroupId.Value)) throw ApiException.NotFound("Challenge");
        if (string.IsNullOrWhiteSpace(r.Text) && string.IsNullOrWhiteSpace(r.TextEn) && string.IsNullOrWhiteSpace(r.MediaUrl)) throw ApiException.Validation("text", "Provide text or media.");
        if (await _db.ChallengeSubmissions.AnyAsync(x => x.ChallengeId == id && x.StudentId == s.UserId && x.Status != "cancelled" && x.Status != "rejected", ct)) throw ApiException.Conflict("You already submitted this challenge.", "duplicate_submission");
        var sub = new ChallengeSubmission { ChallengeId = id, FamilyId = familyId, StudentId = s.UserId, Text = r.Text, TextEn = r.TextEn, MediaUrl = MediaReference.Validate(r.MediaUrl, "mediaUrl"), CreatedBy = s.UserId };
        _db.ChallengeSubmissions.Add(sub); await _db.SaveChangesAsync(ct);
        if (!c.RequiresReview) await ApproveAsync(sub, c, null, null, ct);
        var name = await _db.Users.Where(u => u.Id == s.UserId).Select(u => u.DisplayName ?? u.FullName).FirstAsync(ct);
        var titleEn = await TitleEnAsync(id, ct);
        return Created($"api/v1/families/{familyId}/gamification/submissions/{sub.Id}", new SubmissionDto(sub.Id, id, c.Title, s.UserId, name, sub.Text, sub.MediaUrl, sub.Status, sub.ReviewNote, sub.CreatedAt, sub.ReviewedAt, c.Points, titleEn, sub.TextEn));
    }


    public async Task<PagedResult<SubmissionDto>> Submissions(Guid familyId, PageQuery p, string? status, Guid? challengeId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var s = await _a.ScopeAsync(ct);
        var q = _db.ChallengeSubmissions.Where(x => x.FamilyId == familyId);
        if (s.IsStudent) { var me = s.UserId; q = q.Where(x => x.StudentId == me); }
        else { await _a.RequirePermissionAsync("gamification.challenges_review_submissions", familyId, ct); var ids = await _a.StudentIdsInScopeAsync(familyId, ct); q = q.Where(x => ids.Contains(x.StudentId)); }
        if (!string.IsNullOrWhiteSpace(status)) q = q.Where(x => x.Status == status);
        if (challengeId.HasValue) q = q.Where(x => x.ChallengeId == challengeId);
        q = p.Desc ? q.OrderBy(x => x.CreatedAt) : q.OrderByDescending(x => x.CreatedAt);
        var page = await q.ToPagedAsync(p, x => new SubmissionDto(x.Id, x.ChallengeId, _db.Challenges.Where(c => c.Id == x.ChallengeId).Select(c => c.Title).FirstOrDefault() ?? "", x.StudentId, _db.Users.Where(u => u.Id == x.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", x.Text, x.MediaUrl, x.Status, x.ReviewNote, x.CreatedAt, x.ReviewedAt, _db.Challenges.Where(c => c.Id == x.ChallengeId).Select(c => c.Points).FirstOrDefault(), null, x.TextEn), ct);
        var cids = page.Items.Select(x => x.ChallengeId).Distinct().ToList();
        var extras = await _db.GamiExtras.Where(x => cids.Contains(x.TargetId)).Select(x => new { x.TargetId, x.Json }).ToDictionaryAsync(x => x.TargetId, x => x.Json, ct);
        return new PagedResult<SubmissionDto> { Items = page.Items.Select(x => x with { ChallengeTitleEn = extras.TryGetValue(x.ChallengeId, out var j) ? TitleEnFromJson(j) : null }).ToList(), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
    }


    public async Task<SubmissionDto> Review(Guid familyId, Guid submissionId, ReviewRequest r, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        await _a.RequirePermissionAsync(r.Approve ? "gamification.challenges_approve" : "gamification.challenges_reject", familyId, ct);
        var sub = await _db.ChallengeSubmissions.FirstOrDefaultAsync(x => x.Id == submissionId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Submission");
        await _a.EnsureStudentAsync(sub.StudentId, familyId, ct);
        if (sub.Status != "pending") throw ApiException.Conflict("The submission was already reviewed.", "already_reviewed");
        var c = await _db.Challenges.FirstAsync(x => x.Id == sub.ChallengeId, ct);
        if (r.Approve) await ApproveAsync(sub, c, _a.UserId, r.Note, ct);
        else
        {
            sub.Status = "rejected"; sub.ReviewedBy = _a.UserId; sub.ReviewNote = r.Note; sub.ReviewedAt = DateTime.UtcNow;
            await _db.SaveChangesAsync(ct);
            await _notify.SendAsync(sub.StudentId, "تم رفض مشاركتك", "Your submission was rejected", "challenge", ct, null, "Your submission was rejected", "Your submission was rejected");
        }
        var name = await _db.Users.Where(u => u.Id == sub.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstAsync(ct);
        var titleEn = await TitleEnAsync(c.Id, ct);
        return new SubmissionDto(sub.Id, c.Id, c.Title, sub.StudentId, name, sub.Text, sub.MediaUrl, sub.Status, sub.ReviewNote, sub.CreatedAt, sub.ReviewedAt, c.Points, titleEn, sub.TextEn);
    }



    private async Task ApproveAsync(ChallengeSubmission sub, Challenge c, Guid? reviewer, string? note, CancellationToken ct)
    {
        sub.Status = "approved"; sub.ReviewedBy = reviewer; sub.ReviewNote = note; sub.ReviewedAt = DateTime.UtcNow;
        var titleEn = await TitleEnAsync(c.Id, ct);
        var tx = await _points.AwardAsync(sub.FamilyId, sub.StudentId, c.Points, $"Challenge: {c.Title}", "challenge", sub.Id, reviewer, ct, $"Challenge: {titleEn ?? c.Title}");
        sub.AwardTxId = tx.Id;
        await _db.SaveChangesAsync(ct);
        await _notify.SendAsync(sub.StudentId, "تم اعتماد مشاركتك", $"Your submission was approved (+{c.Points})", "challenge", ct, null, "Your submission was approved", $"Your submission was approved (+{c.Points})");
    }

    private async Task<string?> TitleEnAsync(Guid challengeId, CancellationToken ct)
    {
        var json = await _db.GamiExtras.Where(x => x.TargetId == challengeId).Select(x => x.Json).FirstOrDefaultAsync(ct);
        return TitleEnFromJson(json);
    }

    private static string? TitleEnFromJson(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return null;
        try
        {
            using var d = System.Text.Json.JsonDocument.Parse(json);
            if (d.RootElement.ValueKind == System.Text.Json.JsonValueKind.Object && d.RootElement.TryGetProperty("titleEn", out var t) && t.ValueKind == System.Text.Json.JsonValueKind.String)
            {
                var s = t.GetString();
                return string.IsNullOrWhiteSpace(s) ? null : s;
            }
        }
        catch (System.Text.Json.JsonException) { }
        return null;
    }
}
