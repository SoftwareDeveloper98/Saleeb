using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class ContentSettingConfiguration : IEntityTypeConfiguration<ContentSetting>
{
    public void Configure(EntityTypeBuilder<ContentSetting> e)
    {
        e.Property(x => x.Key).HasMaxLength(60); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Key }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
