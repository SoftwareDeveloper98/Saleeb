using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class CommentCategoryConfiguration : IEntityTypeConfiguration<CommentCategory>
{
    public void Configure(EntityTypeBuilder<CommentCategory> e)
    {
        e.Property(x => x.NameAr).HasMaxLength(80); e.Property(x => x.NameEn).HasMaxLength(80); e.Property(x => x.Emoji).HasMaxLength(16); e.Property(x => x.Scope).HasMaxLength(12); e.HasIndex(x => new { x.FamilyId, x.DisplayOrder });
    }
}
