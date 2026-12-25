using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class GuardianConfiguration : IEntityTypeConfiguration<Guardian>
{
    public void Configure(EntityTypeBuilder<Guardian> e)
    {
        e.Property(x => x.FullName).HasMaxLength(200).IsRequired();
        e.Property(x => x.PhoneNumber).HasMaxLength(25).IsRequired();
    }
}
