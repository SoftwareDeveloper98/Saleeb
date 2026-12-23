using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface ICommunityService
{
    Task<PagedResult<PostDto>> Posts(Guid familyId, PageQuery p, string? kind, Guid? authorId, Guid? aroundId, CancellationToken ct);
    Task<PostDto> GetPost(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> Create(Guid familyId, PostWrite w, CancellationToken ct);
    Task<PostDto> Update(Guid familyId, Guid id, PostWrite w, CancellationToken ct);
    Task<ApiResult> Delete(Guid familyId, Guid id, CancellationToken ct);
    Task<ApiResult> Moderate(Guid familyId, Guid id, string op, CancellationToken ct);
    Task<ReactionState> Like(Guid familyId, Guid id, CancellationToken ct);
    Task<ReactionState> Unlike(Guid familyId, Guid id, CancellationToken ct);
    Task<PagedResult<CommentDto>> Comments(Guid familyId, Guid id, PageQuery p, CancellationToken ct);
    Task<ApiResult> Comment(Guid familyId, Guid id, CommentWrite w, CancellationToken ct);
    Task<ApiResult> DeleteComment(Guid familyId, Guid id, Guid commentId, CancellationToken ct);
    Task<List<PublishGrantDto>> Grants(Guid familyId, CancellationToken ct);
    Task<PublishGrantDto> Grant(Guid familyId, GrantWrite w, CancellationToken ct);
    Task<ApiResult> Revoke(Guid familyId, Guid studentId, string kind = "community", CancellationToken ct = default);
}

public sealed class CommunityService : ServiceBase, ICommunityService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;

    public CommunityService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }


    private async Task<bool> CanModerateAsync(Guid familyId, CancellationToken ct) => !(await _a.ScopeAsync(ct)).IsStudent && await _a.CanPermitAsync("community.manage_comments", familyId, ct);

    public async Task<PagedResult<PostDto>> Posts(Guid familyId, PageQuery p, string? kind, Guid? authorId, Guid? aroundId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct); var me = s.UserId;
        if (!s.IsStudent) await _a.RequirePermissionAsync("community.view", familyId, ct);
        var mod = await CanModerateAsync(familyId, ct);
        var editAny = !s.IsStudent && await _a.CanPermitAsync("community.edit_any", familyId, ct);
        var delAny = !s.IsStudent && await _a.CanPermitAsync("community.delete_any", familyId, ct);
        var q = _db.Posts.Where(x => x.FamilyId == familyId);
        q = q.Where(x => !_db.UserBlocks.Any(b => b.BlockerId == me && b.BlockedId == x.AuthorId));
        if (!mod) q = q.Where(x => x.Status == "published" || x.AuthorId == me);
        var reelsFeed = string.Equals(kind, "reel", StringComparison.OrdinalIgnoreCase) || string.Equals(kind, "reels", StringComparison.OrdinalIgnoreCase);
        if (reelsFeed) q = q.Where(x => x.Kind == "video" || x.Kind == "photo");
        else if (!string.IsNullOrWhiteSpace(kind)) q = q.Where(x => x.Kind == kind);
        if (authorId.HasValue) q = q.Where(x => x.AuthorId == authorId);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(x => (x.Text != null && EF.Functions.Like(x.Text, Text.Like(p.Q!), "\\")) || (x.TextEn != null && EF.Functions.Like(x.TextEn, Text.Like(p.Q!), "\\")));
        // Reels use newest-first ordering; stable tie-breaking prevents pagination overlap.
        q = reelsFeed
            ? q.OrderByDescending(x => x.CreatedAt).ThenByDescending(x => x.Id)
            : q.OrderByDescending(x => x.Pinned).ThenByDescending(x => x.CreatedAt).ThenByDescending(x => x.Id);
        if (reelsFeed && aroundId.HasValue)
        {
            var anchor = await q.Where(x => x.Id == aroundId.Value).Select(x => new { x.CreatedAt, x.Id }).FirstOrDefaultAsync(ct)
                ?? throw ApiException.NotFound("Reel");
            var newerCount = await q.CountAsync(x => x.CreatedAt > anchor.CreatedAt, ct);
            // Let the database apply the same GUID tie-break order as the feed query.
            var tiedIds = await q.Where(x => x.CreatedAt == anchor.CreatedAt).OrderByDescending(x => x.Id).Select(x => x.Id).ToListAsync(ct);
            var anchorOffset = tiedIds.IndexOf(anchor.Id);
            if (anchorOffset < 0) throw ApiException.NotFound("Reel");
            var rank = newerCount + anchorOffset;
            p.Page = rank / Math.Clamp(p.PageSize, 1, PageQuery.MaxPageSize) + 1;
        }
        var res = await q.ToPagedAsync(p, x => new PostDto(x.Id, x.FamilyId, x.AuthorId, _db.Users.Where(u => u.Id == x.AuthorId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", _db.Users.Where(u => u.Id == x.AuthorId).Select(u => u.Avatar).FirstOrDefault(), x.Kind, x.Text, x.MediaUrl, x.Pinned, x.Status, x.CreatedAt,
            _db.PostReactions.Count(r => r.PostId == x.Id), _db.PostComments.Count(c => c.PostId == x.Id), _db.PostReactions.Any(r => r.PostId == x.Id && r.UserId == me), editAny || x.AuthorId == me, delAny || x.AuthorId == me, _db.PostReactions.Where(r => r.PostId == x.Id && r.UserId == me).Select(r => r.Reaction).FirstOrDefault(), null, 0, false, null, x.DurationSeconds, x.ThumbnailUrl, x.TextEn), ct);
        var ids = res.Items.Select(i => i.Id).ToList();
        var authorIds = res.Items.Select(i => i.AuthorId).Distinct().ToList();
        var authorRoles = await _db.Users.Where(u => authorIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.Role, ct);
        var counts = await _db.PostReactions.Where(r => ids.Contains(r.PostId)).GroupBy(r => new { r.PostId, r.Reaction }).Select(g => new { g.Key.PostId, g.Key.Reaction, N = g.Count() }).ToListAsync(ct);
        var shares = await _db.ContentShares.Where(x => ids.Contains(x.ContentId)).GroupBy(x => x.ContentId).Select(g => new { Id = g.Key, N = g.Count() }).ToListAsync(ct);
        var saved = (await _db.ContentSaves.Where(x => x.UserId == me && ids.Contains(x.ContentId)).Select(x => x.ContentId).ToListAsync(ct)).ToHashSet();
        return new PagedResult<PostDto> { Items = res.Items.Select(i => i with { AuthorRole = authorRoles.GetValueOrDefault(i.AuthorId, Roles.Student), Reactions = counts.Where(c => c.PostId == i.Id).ToDictionary(c => c.Reaction, c => c.N), Shares = shares.FirstOrDefault(x => x.Id == i.Id)?.N ?? 0, SavedByMe = saved.Contains(i.Id) }).ToList(), Page = res.Page, PageSize = res.PageSize, TotalCount = res.TotalCount, TotalPages = res.TotalPages, HasNext = res.HasNext, HasPrevious = res.HasPrevious };
    }

    public async Task<ApiResult> Create(Guid familyId, PostWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); var s = await _a.ScopeAsync(ct);
        if (w.Kind is not ("text" or "photo" or "video")) throw ApiException.Validation("kind", "Kind must be text, photo or video.");
        if (string.IsNullOrWhiteSpace(w.Text) && string.IsNullOrWhiteSpace(w.MediaUrl)) throw ApiException.Validation("text", "A post needs text or media.");
        if (w.Kind != "text" && string.IsNullOrWhiteSpace(w.MediaUrl)) throw ApiException.Validation("mediaUrl", "Photo/video posts need mediaUrl.");
        // Every photo/video post is surfaced in the Reels feed, so publishing uses
        // the independent Reels grant and permission rather than Community's text-post grant.
        var publishingKind = w.Kind == "text" ? "community" : "reels";
        if (s.IsStudent)
        {
            if (!await PublishPolicy.StudentMayAsync(_db, familyId, s.UserId, publishingKind, ct)) throw ApiException.Forbidden("You are not allowed to publish. Ask a servant.");
        }
        else await _a.RequirePermissionAsync(publishingKind == "reels" ? "community.reels_create" : "community.create", familyId, ct);
        var post = new Post { FamilyId = familyId, AuthorId = s.UserId, Kind = w.Kind, Text = w.Text?.Trim(), TextEn = string.IsNullOrWhiteSpace(w.TextEn) ? null : w.TextEn.Trim(), MediaUrl = MediaReference.Validate(w.MediaUrl, "mediaUrl"), DurationSeconds = w.DurationSeconds, ThumbnailUrl = MediaReference.Validate(w.ThumbnailUrl, "thumbnailUrl"), CreatedBy = s.UserId };
        _db.Posts.Add(post); await _db.SaveChangesAsync(ct);
        return Created("", await One(post.Id, familyId, ct));
    }


    private async Task<PostDto> One(Guid id, Guid familyId, CancellationToken ct)
    {
        var me = _a.UserId;
        var x = await _db.Posts.FirstAsync(p => p.Id == id, ct);
        var u = await _db.Users.Where(u => u.Id == x.AuthorId).Select(u => new { Name = u.DisplayName ?? u.FullName, u.Avatar, u.Role }).FirstAsync(ct);
        return new PostDto(x.Id, x.FamilyId, x.AuthorId, u.Name, u.Avatar, x.Kind, x.Text, x.MediaUrl, x.Pinned, x.Status, x.CreatedAt, await _db.PostReactions.CountAsync(a => a.PostId == id, ct), await _db.PostComments.CountAsync(a => a.PostId == id, ct), await _db.PostReactions.AnyAsync(a => a.PostId == id && a.UserId == me, ct), true, true, null, null, 0, false, u.Role, x.DurationSeconds, x.ThumbnailUrl, x.TextEn);
    }


    public async Task<PostDto> GetPost(Guid familyId, Guid id, CancellationToken ct)
    {
        var x = await Load(familyId, id, ct); var s = await _a.ScopeAsync(ct); var me = s.UserId;
        if (!s.IsStudent) await _a.RequirePermissionAsync("community.view", familyId, ct);
        var editAny = !s.IsStudent && await _a.CanPermitAsync("community.edit_any", familyId, ct);
        var delAny = !s.IsStudent && await _a.CanPermitAsync("community.delete_any", familyId, ct);
        var u = await _db.Users.Where(u => u.Id == x.AuthorId).Select(u => new { Name = u.DisplayName ?? u.FullName, u.Avatar, u.Role }).FirstAsync(ct);
        return new PostDto(x.Id, x.FamilyId, x.AuthorId, u.Name, u.Avatar, x.Kind, x.Text, x.MediaUrl, x.Pinned, x.Status, x.CreatedAt,
            await _db.PostReactions.CountAsync(a => a.PostId == id, ct), await _db.PostComments.CountAsync(a => a.PostId == id, ct), await _db.PostReactions.AnyAsync(a => a.PostId == id && a.UserId == me, ct), editAny || x.AuthorId == me, delAny || x.AuthorId == me, await _db.PostReactions.Where(a => a.PostId == id && a.UserId == me).Select(a => a.Reaction).FirstOrDefaultAsync(ct),
            (await _db.PostReactions.Where(a => a.PostId == id).GroupBy(a => a.Reaction).Select(g => new { g.Key, N = g.Count() }).ToListAsync(ct)).ToDictionary(g => g.Key, g => g.N), 0, false, u.Role, x.DurationSeconds, x.ThumbnailUrl, x.TextEn);
    }

    private async Task<Post> Load(Guid familyId, Guid id, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        var p = await _db.Posts.FirstOrDefaultAsync(x => x.Id == id && x.FamilyId == familyId, ct) ?? throw ApiException.NotFound("Post");
        if (p.Status == "hidden" && p.AuthorId != _a.UserId && !await CanModerateAsync(familyId, ct)) throw ApiException.NotFound("Post");
        return p;
    }

    public async Task<PostDto> Update(Guid familyId, Guid id, PostWrite w, CancellationToken ct)
    {
        var p = await Load(familyId, id, ct); var s = await _a.ScopeAsync(ct);
        var own = p.AuthorId == s.UserId && (s.IsStudent || await _a.CanPermitAsync("community.edit_own", familyId, ct));
        if (!own) await _a.RequirePermissionAsync("community.edit_any", familyId, ct);
        if (string.IsNullOrWhiteSpace(w.Text) && string.IsNullOrWhiteSpace(w.MediaUrl)) throw ApiException.Validation("text", "A post needs text or media.");
        p.Text = w.Text?.Trim(); p.MediaUrl = MediaReference.Validate(w.MediaUrl, "mediaUrl"); p.UpdatedBy = s.UserId;
        if (w.TextEn != null) p.TextEn = string.IsNullOrWhiteSpace(w.TextEn) ? null : w.TextEn.Trim();
        if (w.DurationSeconds.HasValue) p.DurationSeconds = w.DurationSeconds;
        if (w.ThumbnailUrl != null) p.ThumbnailUrl = MediaReference.Validate(w.ThumbnailUrl, "thumbnailUrl");
        await _db.SaveChangesAsync(ct); return await One(id, familyId, ct);
    }

    public async Task<ApiResult> Delete(Guid familyId, Guid id, CancellationToken ct)
    {
        var p = await Load(familyId, id, ct); var s = await _a.ScopeAsync(ct);
        var own = p.AuthorId == s.UserId && (s.IsStudent || await _a.CanPermitAsync("community.delete_own", familyId, ct));
        if (!own) await _a.RequirePermissionAsync("community.delete_any", familyId, ct);
        p.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> Moderate(Guid familyId, Guid id, string op, CancellationToken ct)
    {
        var p = await Load(familyId, id, ct);
        if (op is "pin" or "unpin") { await _a.RequirePermissionAsync("community.publish", familyId, ct); p.Pinned = op == "pin"; }
        else { await _a.RequirePermissionAsync("community.manage_comments", familyId, ct); p.Status = op == "hide" ? "hidden" : "published"; }
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ReactionState> Like(Guid familyId, Guid id, CancellationToken ct)
    {
        var p = await Load(familyId, id, ct); var me = _a.UserId;
        if (!await _db.PostReactions.AnyAsync(r => r.PostId == id && r.UserId == me, ct))
        {
            _db.PostReactions.Add(new PostReaction { PostId = id, UserId = me, CreatedBy = me });
            try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { /* concurrent duplicate: unique index makes it idempotent */ _db.ChangeTracker.Clear(); }
        }
        return new ReactionState(await _db.PostReactions.CountAsync(r => r.PostId == id, ct), true);
    }

    public async Task<ReactionState> Unlike(Guid familyId, Guid id, CancellationToken ct)
    {
        await Load(familyId, id, ct); var me = _a.UserId;
        await _db.PostReactions.IgnoreQueryFilters().Where(r => r.PostId == id && r.UserId == me).ExecuteDeleteAsync(ct);
        return new ReactionState(await _db.PostReactions.CountAsync(r => r.PostId == id, ct), false);
    }

    public async Task<PagedResult<CommentDto>> Comments(Guid familyId, Guid id, PageQuery p, CancellationToken ct)
    {
        await Load(familyId, id, ct); var me = _a.UserId; var mod = await CanModerateAsync(familyId, ct);
        return await _db.PostComments.Where(c => c.PostId == id && !_db.UserBlocks.Any(b => b.BlockerId == me && b.BlockedId == c.AuthorId)).OrderBy(c => c.CreatedAt).ToPagedAsync(p, c => new CommentDto(c.Id, c.PostId, c.AuthorId, _db.Users.Where(u => u.Id == c.AuthorId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", c.ParentId, c.Text, c.CreatedAt, mod || c.AuthorId == me, c.TextAr, c.TextEn, c.PredefinedId, _db.CommentLikes.Count(l => l.CommentId == c.Id), _db.CommentLikes.Any(l => l.CommentId == c.Id && l.UserId == me), _db.Users.Where(u => u.Id == c.AuthorId).Select(u => u.Role).FirstOrDefault() ?? Roles.Student), ct);
    }

    public async Task<ApiResult> Comment(Guid familyId, Guid id, CommentWrite w, CancellationToken ct)
    {
        await Load(familyId, id, ct); var me = _a.UserId;
        if (string.IsNullOrWhiteSpace(w.Text)) throw ApiException.Validation("text", "Comment cannot be empty.");
        if (w.ParentId.HasValue && !await _db.PostComments.AnyAsync(c => c.Id == w.ParentId && c.PostId == id, ct)) throw ApiException.Validation("parentId", "Parent comment not found.");
        var c = new PostComment { PostId = id, AuthorId = me, ParentId = w.ParentId, Text = w.Text.Trim(), TextEn = string.IsNullOrWhiteSpace(w.TextEn) ? null : w.TextEn.Trim(), CreatedBy = me };
        _db.PostComments.Add(c); await _db.SaveChangesAsync(ct);
        var author = await _db.Users.Where(u => u.Id == me).Select(u => new { Name = u.DisplayName ?? u.FullName, u.Role }).FirstAsync(ct);
        return Created("", new CommentDto(c.Id, id, me, author.Name, c.ParentId, c.Text, c.CreatedAt, true, TextEn: c.TextEn, AuthorRole: author.Role));
    }

    public async Task<ApiResult> DeleteComment(Guid familyId, Guid id, Guid commentId, CancellationToken ct)
    {
        await Load(familyId, id, ct);
        var c = await _db.PostComments.FirstOrDefaultAsync(x => x.Id == commentId && x.PostId == id, ct) ?? throw ApiException.NotFound("Comment");
        if (c.AuthorId != _a.UserId && !await CanModerateAsync(familyId, ct)) throw ApiException.Forbidden("You cannot delete this comment.");
        c.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<List<PublishGrantDto>> Grants(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.students_community_create", familyId, ct);
        var ids = await _a.StudentIdsInScopeAsync(familyId, ct);
        return await _db.StudentPublishGrants.Where(g => g.FamilyId == familyId && g.Allowed && ids.Contains(g.StudentId)).Select(g => new PublishGrantDto(g.StudentId, _db.Users.Where(u => u.Id == g.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstOrDefault() ?? "", g.Kind)).ToListAsync(ct);
    }

    public async Task<PublishGrantDto> Grant(Guid familyId, GrantWrite w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.students_community_create", familyId, ct);
        await _a.EnsureStudentAsync(w.StudentId, familyId, ct);
        if (w.Kind is not ("community" or "reels" or "profile")) throw ApiException.Validation("kind", "Kind must be community, reels or profile.");
        var own = await _db.StudentPublishGrants.FirstOrDefaultAsync(g => g.FamilyId == familyId && g.StudentId == w.StudentId && g.Kind == w.Kind, ct);
        if (own == null) _db.StudentPublishGrants.Add(new StudentPublishGrant { FamilyId = familyId, StudentId = w.StudentId, Kind = w.Kind, GrantedBy = _a.UserId, CreatedBy = _a.UserId });
        else own.Allowed = true;
        await _db.SaveChangesAsync(ct);
        var n = await _db.Users.Where(u => u.Id == w.StudentId).Select(u => u.DisplayName ?? u.FullName).FirstAsync(ct);
        return new PublishGrantDto(w.StudentId, n, w.Kind);
    }

    public async Task<ApiResult> Revoke(Guid familyId, Guid studentId, string kind = "community", CancellationToken ct = default)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _a.RequirePermissionAsync("community.students_community_create", familyId, ct);
        await _a.EnsureStudentAsync(studentId, familyId, ct);
        var gs = await _db.StudentPublishGrants.Where(g => g.FamilyId == familyId && g.StudentId == studentId && g.Kind == kind).ToListAsync(ct);
        if (gs.Count == 0) _db.StudentPublishGrants.Add(new StudentPublishGrant { FamilyId = familyId, StudentId = studentId, Kind = kind, Allowed = false, GrantedBy = _a.UserId, CreatedBy = _a.UserId });   // an explicit "no" also beats a family default of yes
        foreach (var g in gs) g.Allowed = false;
        await _db.SaveChangesAsync(ct); return NoContent();
    }
}
