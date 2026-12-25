using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Interaction;

/// <summary>Narrow persistence surface for the Interaction module, implemented by the shared AppDbContext.</summary>
public interface IInteractionDbContext
{
    DbSet<CommentCategory> CommentCategories { get; }
    DbSet<CommentTemplate> CommentTemplates { get; }
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<ContentSave> ContentSaves { get; }
    DbSet<ContentSetting> ContentSettings { get; }
    DbSet<ContentShare> ContentShares { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<Friendship> Friendships { get; }
    DbSet<PostComment> PostComments { get; }
    DbSet<PostReaction> PostReactions { get; }
    DbSet<Post> Posts { get; }
    DbSet<StudentPublishGrant> StudentPublishGrants { get; }
    DbSet<User> Users { get; }
    ChangeTracker ChangeTracker { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
