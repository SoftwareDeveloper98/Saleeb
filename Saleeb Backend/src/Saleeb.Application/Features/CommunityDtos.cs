using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record PostDto(Guid Id, Guid FamilyId, Guid AuthorId, string AuthorName, string? AuthorAvatar, string Kind, string? Text, string? MediaUrl, bool Pinned, string Status, DateTime CreatedAt, int Likes, int Comments, bool LikedByMe, bool CanEdit, bool CanDelete, string? MyReaction = null, Dictionary<string, int>? Reactions = null, int Shares = 0, bool SavedByMe = false, string? AuthorRole = null, int? DurationSeconds = null, string? ThumbnailUrl = null, string? TextEn = null);

public sealed record PostWrite([StringLength(4000)] string? Text, [StringLength(500)] string? MediaUrl, string Kind = "text", [Range(0, 86400)] int? DurationSeconds = null, [StringLength(500)] string? ThumbnailUrl = null, [StringLength(4000)] string? TextEn = null);

public sealed record CommentDto(Guid Id, Guid PostId, Guid AuthorId, string AuthorName, Guid? ParentId, string Text, DateTime CreatedAt, bool CanDelete, string? TextAr = null, string? TextEn = null, Guid? PredefinedId = null, int Likes = 0, bool LikedByMe = false, string? AuthorRole = null);

public sealed record CommentWrite([Required, StringLength(1000, MinimumLength = 1)] string Text, Guid? ParentId, [StringLength(1000)] string? TextEn = null);

public sealed record ReactionState(int Likes, bool LikedByMe);

public sealed record ReportWrite([Required, StringLength(500, MinimumLength = 3)] string Reason, [StringLength(500)] string? ReasonEn = null);

public sealed record ReportNoteDto(DateTime At, string AuthorName, string Text);
public sealed record ReportDto(Guid Id, string TargetType, Guid TargetId, string Reason, string Status, Guid ReporterId, string ReporterName, DateTime CreatedAt, string? Resolution,
    string Excerpt = "", Guid? OwnerId = null, string? OwnerName = null, string? MediaUrl = null, string? ReviewerName = null, DateTime? ReviewedAt = null, bool Warned = false, bool ContentRemoved = false, List<ReportNoteDto>? Notes = null, string? ReasonEn = null);
public sealed record ReportCreate([Required] string TargetType, [Required] Guid TargetId, [Required, StringLength(500, MinimumLength = 3)] string Reason, [StringLength(500)] string? MediaUrl = null, [StringLength(500)] string? ReasonEn = null);
public sealed record ReportNoteWrite([Required, StringLength(500, MinimumLength = 1)] string Text);
public sealed record ModerationLogDto(DateTime At, string ActorName, string Action, Guid ReportId, string Detail);
public sealed record BlockState(bool Blocked);
public sealed record CommentLikeState(bool Liked, int Likes);

public sealed record ResolveReport([Required] string Action, [StringLength(300)] string? Note, bool Warn = false);
 // dismiss | resolve | hide | delete
public sealed record PublishGrantDto(Guid StudentId, string StudentName, string Kind);

public sealed record GrantWrite([Required] Guid StudentId, string Kind = "community");
