using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class CommentTemplateConfiguration : IEntityTypeConfiguration<CommentTemplate>
{
    public void Configure(EntityTypeBuilder<CommentTemplate> e)
    {
        e.Property(x => x.TextAr).HasMaxLength(320); e.Property(x => x.TextEn).HasMaxLength(320); e.Property(x => x.Emoji).HasMaxLength(16); e.HasOne<CommentCategory>().WithMany().HasForeignKey(x => x.CategoryId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.CategoryId, x.DisplayOrder });
    }
}
