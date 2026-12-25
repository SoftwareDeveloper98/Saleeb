using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Common;

public sealed class AppSettingConfiguration : IEntityTypeConfiguration<AppSetting>
{
    public void Configure(EntityTypeBuilder<AppSetting> e)
    {
        e.Property(x => x.Key).HasMaxLength(100);
        e.HasIndex(x => x.Key).IsUnique().HasFilter("[IsDeleted] = 0");
        e.Property(x => x.RowVersion).IsRowVersion();
    }
}
