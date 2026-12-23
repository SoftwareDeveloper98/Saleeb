using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IModerationService
{
    Task<ApiResult> Report(Guid familyId, string targetType, Guid targetId, string reason, string? mediaUrl, CancellationToken ct, string? reasonEn = null);
    Task<PagedResult<ReportDto>> Reports(Guid familyId, PageQuery p, string? status, CancellationToken ct);
    Task<ReportDto> Resolve(Guid familyId, Guid reportId, ResolveReport w, CancellationToken ct);
    Task<ReportDto> AddNote(Guid familyId, Guid reportId, string text, CancellationToken ct);
    Task<List<ModerationLogDto>> History(Guid familyId, CancellationToken ct);
    Task<BlockState> Block(Guid userId, bool block, CancellationToken ct);
    Task<CommentLikeState> ToggleCommentLike(Guid commentId, CancellationToken ct);
}

/// <summary>Reports on posts, comments, profiles and photos; the moderators' review (remove, warn, notes, history); blocking users; comment likes.</summary>
public sealed class ModerationService : ServiceBase, IModerationService
{
    private static readonly string[] Types = { "post", "comment", "profile", "media", "chat_message" };
    private readonly IAppDbContext _db; private readonly IAccessService _a; private readonly INotifier _notify; private readonly IClock _clock;
    public ModerationService(IAppDbContext db, IAccessService a, INotifier n, IClock c) { _db = db; _a = a; _notify = n; _clock = c; }

    private void Log(Guid fam, Guid report, string action, string detail) => _db.ContentAudits.Add(new ContentAuditRec { Kind = "report", ContentId = report.ToString(), FamilyId = fam, ActorId = _a.UserId, Action = action, Detail = detail, CreatedBy = _a.UserId });

    public async Task<ApiResult> Report(Guid familyId, string targetType, Guid targetId, string reason, string? mediaUrl, CancellationToken ct, string? reasonEn = null)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var me = _a.UserId;
        if (!Types.Contains(targetType)) throw ApiException.Validation("targetType", "Target must be post, comment, profile, media or chat_message.");
        Guid? owner;
        switch (targetType)
        {
            case "post":
            case "media":
                var p = await _db.Posts.Where(x => x.Id == targetId && x.FamilyId == familyId && x.Status == "published").Select(x => new { x.AuthorId, x.MediaUrl }).FirstOrDefaultAsync(ct) ?? throw ApiException.NotFound("Post");
                owner = p.AuthorId;
                if (targetType == "media" && (string.IsNullOrWhiteSpace(mediaUrl) || mediaUrl != p.MediaUrl)) throw ApiException.Validation("mediaUrl", "That media is not part of the post.");
                break;
            case "comment":
                var c = await (from cm in _db.PostComments join po in _db.Posts on cm.PostId equals po.Id where cm.Id == targetId && po.FamilyId == familyId select new { cm.AuthorId }).FirstOrDefaultAsync(ct) ?? throw ApiException.NotFound("Comment");
                owner = c.AuthorId; break;
            case "chat_message":
                var chatMessage = await _db.ChatMessages
                    .Where(m => m.Id == targetId && _db.ConversationMembers.Any(member =>
                        member.ConversationId == m.ConversationId && member.UserId == me))
                    .Select(m => new { m.SenderId })
                    .FirstOrDefaultAsync(ct) ?? throw ApiException.NotFound("Message");
                owner = chatMessage.SenderId;
                break;
            default:
                if (!await _db.FamilyMembers.AnyAsync(m => m.FamilyId == familyId && m.UserId == targetId, ct)) throw ApiException.NotFound("Profile");
                owner = targetId; break;
        }
        // Chat moderation lets any conversation participant (including the sender) flag a message for review;
        // posts, comments, profiles and media still reject self-reports.
        if (targetType != "chat_message" && owner == me) throw ApiException.Validation("targetId", "You cannot report your own content.");
        if (await _db.ContentReports.AnyAsync(r => r.TargetType == targetType && r.TargetId == targetId && r.ReporterId == me && r.Status == "open", ct)) throw ApiException.Conflict("You already reported this.", "duplicate_report");
        _db.ContentReports.Add(new ContentReport { FamilyId = familyId, ReporterId = me, TargetType = targetType, TargetId = targetId, Reason = reason.Trim(), ReasonEn = string.IsNullOrWhiteSpace(reasonEn) ? null : reasonEn.Trim(), OwnerId = owner, MediaUrl = targetType == "media" ? mediaUrl : null, CreatedBy = me });
        await _db.SaveChangesAsync(ct); return StatusCode(201, new MessageDto("Reported."));
    }

    private async Task<List<ReportDto>> Map(Guid familyId, List<ContentReport> rows, CancellationToken ct)
    {
        var userIds = rows.SelectMany(r => new Guid?[] { r.ReporterId, r.OwnerId, r.HandledBy }).Where(x => x != null).Select(x => x!.Value).Distinct().ToList();
        var names = await _db.Users.Where(u => userIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        var rid = rows.Select(r => r.Id.ToString()).ToList();
        var logs = await _db.ContentAudits.Where(l => l.Kind == "report" && l.FamilyId == familyId && rid.Contains(l.ContentId)).OrderBy(l => l.CreatedAt).ToListAsync(ct);
        var actorIds = logs.Select(l => l.ActorId).Distinct().ToList();
        var actors = await _db.Users.Where(u => actorIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        var postIds = rows.Where(r => r.TargetType is "post" or "media").Select(r => r.TargetId).ToList();
        var posts = await _db.Posts.IgnoreQueryFilters().Where(p => postIds.Contains(p.Id)).ToDictionaryAsync(p => p.Id, p => p.Text ?? "", ct);
        var commentIds = rows.Where(r => r.TargetType == "comment").Select(r => r.TargetId).ToList();
        var comments = await _db.PostComments.IgnoreQueryFilters().Where(c => commentIds.Contains(c.Id)).ToDictionaryAsync(c => c.Id, c => c.Text, ct);
        var chatMessageIds = rows.Where(r => r.TargetType == "chat_message").Select(r => r.TargetId).ToList();
        var chatMessages = await _db.ChatMessages.IgnoreQueryFilters()
            .Where(m => chatMessageIds.Contains(m.Id))
            .ToDictionaryAsync(m => m.Id, m => m.Text, ct);
        string N(Guid? id) => id != null && names.TryGetValue(id.Value, out var n) ? n : "";
        return rows.Select(r =>
        {
            var excerpt = r.TargetType switch { "post" or "media" => posts.GetValueOrDefault(r.TargetId, ""), "comment" => comments.GetValueOrDefault(r.TargetId, ""), "chat_message" => chatMessages.GetValueOrDefault(r.TargetId, ""), "profile" => N(r.TargetId), _ => "" };
            var mine = logs.Where(l => l.ContentId == r.Id.ToString()).ToList();
            return new ReportDto(r.Id, r.TargetType, r.TargetId, r.Reason, r.Status, r.ReporterId, N(r.ReporterId), r.CreatedAt, r.Resolution, excerpt, r.OwnerId, r.OwnerId == null ? null : N(r.OwnerId), r.MediaUrl,
                r.HandledBy == null ? null : N(r.HandledBy), r.ReviewedAt, r.Warned, mine.Any(l => l.Action == "removed"),
                mine.Where(l => l.Action == "noted").Select(l => new ReportNoteDto(l.CreatedAt, actors.GetValueOrDefault(l.ActorId, ""), l.Detail)).ToList(), r.ReasonEn);
        }).ToList();
    }

    public async Task<PagedResult<ReportDto>> Reports(Guid familyId, PageQuery p, string? status, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comments", familyId, ct);
        var q = _db.ContentReports.Where(r => r.FamilyId == familyId);
        if (!string.IsNullOrWhiteSpace(status)) q = q.Where(r => r.Status == status);
        var page = await q.OrderByDescending(r => r.CreatedAt).ToPagedAsync(p, r => r, ct);
        return new PagedResult<ReportDto> { Items = await Map(familyId, page.Items.ToList(), ct), Page = page.Page, PageSize = page.PageSize, TotalCount = page.TotalCount, TotalPages = page.TotalPages, HasNext = page.HasNext, HasPrevious = page.HasPrevious };
    }

    public async Task<ReportDto> Resolve(Guid familyId, Guid reportId, ResolveReport w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.manage_comments", familyId, ct);
        if (w.Action is not ("dismiss" or "resolve" or "hide" or "delete")) throw ApiException.Validation("action", "Action must be dismiss, resolve, hide or delete.");
        var r = await _db.ContentReports.FirstOrDefaultAsync(x => x.Id == reportId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Report");
        if (r.Status != "open") throw ApiException.Conflict("Already handled.", "already_handled");
        var remove = w.Action is "hide" or "delete";
        if (remove) await _a.RequirePermissionAsync("reports.remove_content", familyId, ct);
        if (w.Warn) await _a.RequirePermissionAsync("reports.warn_user", familyId, ct);
        if (!string.IsNullOrWhiteSpace(w.Note)) await _a.RequirePermissionAsync("reports.add_notes", familyId, ct);
        if (remove)
        {
            switch (r.TargetType)
            {
                case "post": { var post = await _db.Posts.FirstOrDefaultAsync(x => x.Id == r.TargetId && x.FamilyId == familyId, ct); if (post != null) { if (w.Action == "hide") post.Status = "hidden"; else post.IsDeleted = true; } break; }
                case "media": { var post = await _db.Posts.FirstOrDefaultAsync(x => x.Id == r.TargetId && x.FamilyId == familyId, ct); if (post != null) post.MediaUrl = null; break; }
                case "comment": { var c = await _db.PostComments.FirstOrDefaultAsync(x => x.Id == r.TargetId, ct); if (c != null) c.IsDeleted = true; break; }
                case "chat_message": { var message = await _db.ChatMessages.FirstOrDefaultAsync(x => x.Id == r.TargetId, ct); if (message != null) message.IsDeleted = true; break; }
                default: throw ApiException.Validation("action", "A profile cannot be removed; warn the user instead.");
            }
            Log(familyId, r.Id, "removed", r.TargetType);
        }
        if (w.Warn && r.OwnerId != null)
        {
            await _notify.SendAsync(r.OwnerId.Value, "تنبيه من الإدارة", "تم الإبلاغ عن محتوى منك ومراجعته. من فضلك التزم بقواعد المجتمع.", "warning", ct, "/shared/notifications", "Notice from administration", "Content of yours was reported and reviewed. Please follow the community rules.");
            r.Warned = true; Log(familyId, r.Id, "warned", r.OwnerId.Value.ToString());
        }
        if (!string.IsNullOrWhiteSpace(w.Note)) Log(familyId, r.Id, "noted", w.Note.Trim());
        r.Status = w.Action == "dismiss" ? "dismissed" : "resolved"; r.HandledBy = _a.UserId; r.ReviewedAt = _clock.UtcNow; r.Resolution = w.Action;
        Log(familyId, r.Id, w.Action == "dismiss" ? "dismissed" : "approved", w.Action);
        await _db.SaveChangesAsync(ct);
        return (await Map(familyId, new() { r }, ct))[0];
    }

    public async Task<ReportDto> AddNote(Guid familyId, Guid reportId, string text, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("reports.add_notes", familyId, ct);
        var r = await _db.ContentReports.FirstOrDefaultAsync(x => x.Id == reportId && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Report");
        if (string.IsNullOrWhiteSpace(text)) throw ApiException.Validation("text", "The note is empty.");
        Log(familyId, r.Id, "noted", text.Trim()); await _db.SaveChangesAsync(ct);
        return (await Map(familyId, new() { r }, ct))[0];
    }

    public async Task<List<ModerationLogDto>> History(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("reports.view_history", familyId, ct);
        var rows = await _db.ContentAudits.Where(l => l.Kind == "report" && l.FamilyId == familyId).OrderByDescending(l => l.CreatedAt).Take(500).ToListAsync(ct);
        var ids = rows.Select(l => l.ActorId).Distinct().ToList();
        var names = await _db.Users.Where(u => ids.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.DisplayName ?? u.FullName, ct);
        return rows.Select(l => new ModerationLogDto(l.CreatedAt, names.GetValueOrDefault(l.ActorId, ""), l.Action, Guid.Parse(l.ContentId), l.Detail)).ToList();
    }

    public async Task<BlockState> Block(Guid userId, bool block, CancellationToken ct)
    {
        var me = _a.UserId;
        if (userId == me) throw ApiException.Validation("userId", "You cannot block yourself.");
        if (!await _db.Users.AnyAsync(u => u.Id == userId, ct)) throw ApiException.NotFound("User");
        var rows = await _db.UserBlocks.Where(b => b.BlockerId == me && b.BlockedId == userId).ToListAsync(ct);
        if (block && rows.Count == 0) _db.UserBlocks.Add(new UserBlock { BlockerId = me, BlockedId = userId, CreatedBy = me });
        if (!block) foreach (var b in rows) b.IsDeleted = true;
        try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { _db.ChangeTracker.Clear(); }
        return new BlockState(block);
    }

    public async Task<CommentLikeState> ToggleCommentLike(Guid commentId, CancellationToken ct)
    {
        var me = _a.UserId;
        var c = await (from cm in _db.PostComments join po in _db.Posts on cm.PostId equals po.Id where cm.Id == commentId select new { po.FamilyId }).FirstOrDefaultAsync(ct) ?? throw ApiException.NotFound("Comment");
        await _a.EnsureFamilyAsync(c.FamilyId, ct);
        var rows = await _db.CommentLikes.Where(l => l.CommentId == commentId && l.UserId == me).ToListAsync(ct);
        var liked = rows.Count == 0;
        if (liked) _db.CommentLikes.Add(new CommentLike { CommentId = commentId, UserId = me, CreatedBy = me }); else foreach (var l in rows) l.IsDeleted = true;
        try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { _db.ChangeTracker.Clear(); }
        return new CommentLikeState(liked, await _db.CommentLikes.CountAsync(l => l.CommentId == commentId, ct));
    }
}
