using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class ConversationConfiguration : IEntityTypeConfiguration<Conversation>
{
    public void Configure(EntityTypeBuilder<Conversation> e)
    {
        e.Property(x => x.Type).HasMaxLength(10); e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.TitleEn).HasMaxLength(200); e.HasIndex(x => x.LastMessageAt);
    }
}
