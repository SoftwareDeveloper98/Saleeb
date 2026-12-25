using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class ContentSaveConfiguration : IEntityTypeConfiguration<ContentSave>
{
    public void Configure(EntityTypeBuilder<ContentSave> e)
    {
        e.Property(x => x.Kind).HasMaxLength(12); e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.UserId, x.Kind, x.ContentId }).IsUnique().HasFilter("[IsDeleted] = 0"); e.HasIndex(x => new { x.UserId, x.CreatedAt });
    }
}
