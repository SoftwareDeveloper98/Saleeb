using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Chat;

/// <summary>Narrow persistence surface for the Chat module, implemented by the shared AppDbContext.</summary>
public interface IChatDbContext
{
    DbSet<ChatMessage> ChatMessages { get; }
    DbSet<ChatReaction> ChatReactions { get; }
    DbSet<ContentReport> ContentReports { get; }
    DbSet<ConversationMember> ConversationMembers { get; }
    DbSet<Conversation> Conversations { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<UserBlock> UserBlocks { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
