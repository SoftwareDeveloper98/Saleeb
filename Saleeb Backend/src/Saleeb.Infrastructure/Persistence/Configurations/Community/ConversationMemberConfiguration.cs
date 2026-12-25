using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class ConversationMemberConfiguration : IEntityTypeConfiguration<ConversationMember>
{
    public void Configure(EntityTypeBuilder<ConversationMember> e)
    {
        e.HasOne<Conversation>().WithMany().HasForeignKey(x => x.ConversationId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.ConversationId, x.UserId }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => x.UserId);
    }
}
