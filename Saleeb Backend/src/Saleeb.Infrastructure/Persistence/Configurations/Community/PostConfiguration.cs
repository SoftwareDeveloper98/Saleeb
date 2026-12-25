using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class PostConfiguration : IEntityTypeConfiguration<Post>
{
    public void Configure(EntityTypeBuilder<Post> e)
    {
        e.Property(x => x.Kind).HasMaxLength(16); e.Property(x => x.Status).HasMaxLength(16); e.Property(x => x.MediaUrl).HasMaxLength(500); e.Property(x => x.ThumbnailUrl).HasMaxLength(500); e.Property(x => x.TextEn).HasMaxLength(4000);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.FamilyId, x.Status, x.CreatedAt });
    }
}
