using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Identity;

/// <summary>Narrow persistence surface for the account deletion use case, implemented by the shared AppDbContext.</summary>
public interface IAccountDeletionDbContext
{
    DbSet<AuditLog> AuditLogs { get; }
    DbSet<ChallengeSubmission> ChallengeSubmissions { get; }
    DbSet<ChatMessage> ChatMessages { get; }
    DbSet<ChatReaction> ChatReactions { get; }
    DbSet<CommentLike> CommentLikes { get; }
    DbSet<ConversationMember> ConversationMembers { get; }
    DbSet<DeviceToken> DeviceTokens { get; }
    DbSet<EventRegistration> EventRegistrations { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<Friendship> Friendships { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<MediaAsset> MediaAssets { get; }
    DbSet<Notification> Notifications { get; }
    DbSet<PasswordResetRequest> PasswordResetRequests { get; }
    DbSet<PostComment> PostComments { get; }
    DbSet<PostReaction> PostReactions { get; }
    DbSet<Post> Posts { get; }
    DbSet<PushOutboxMessage> PushOutboxMessages { get; }
    DbSet<RefreshToken> RefreshTokens { get; }
    DbSet<StudentPublishGrant> StudentPublishGrants { get; }
    DbSet<UserBlock> UserBlocks { get; }
    DbSet<UserConsent> UserConsents { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
