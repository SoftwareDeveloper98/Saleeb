using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class ChurchConfiguration : IEntityTypeConfiguration<Church>
{
    public void Configure(EntityTypeBuilder<Church> e)
    {
        e.Property(x => x.Name).HasMaxLength(200); e.Property(x => x.NameEn).HasMaxLength(200); e.Property(x => x.Code).HasMaxLength(40);
    }
}
