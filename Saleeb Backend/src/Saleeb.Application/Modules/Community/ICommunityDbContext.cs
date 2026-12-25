using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Community;

/// <summary>Narrow persistence surface for the Community module, implemented by the shared AppDbContext.</summary>
public interface ICommunityDbContext
{
    DbSet<ChatMessage> ChatMessages { get; }
    DbSet<CommentLike> CommentLikes { get; }
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<ContentReport> ContentReports { get; }
    DbSet<ContentSave> ContentSaves { get; }
    DbSet<ContentSetting> ContentSettings { get; }
    DbSet<ContentShare> ContentShares { get; }
    DbSet<ConversationMember> ConversationMembers { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<PostComment> PostComments { get; }
    DbSet<PostReaction> PostReactions { get; }
    DbSet<Post> Posts { get; }
    DbSet<StudentPublishGrant> StudentPublishGrants { get; }
    DbSet<UserBlock> UserBlocks { get; }
    DbSet<User> Users { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
