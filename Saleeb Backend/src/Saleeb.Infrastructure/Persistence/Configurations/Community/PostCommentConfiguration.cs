using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class PostCommentConfiguration : IEntityTypeConfiguration<PostComment>
{
    public void Configure(EntityTypeBuilder<PostComment> e)
    {
        e.Property(x => x.Text).HasMaxLength(2000); e.HasOne<Post>().WithMany().HasForeignKey(x => x.PostId).OnDelete(DeleteBehavior.Restrict); e.HasOne<User>().WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.PostId, x.CreatedAt });

        e.Property(x => x.TextAr).HasMaxLength(400); e.Property(x => x.TextEn).HasMaxLength(400);
    }
}
