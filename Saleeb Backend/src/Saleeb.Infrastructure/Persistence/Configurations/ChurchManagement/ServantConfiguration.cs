using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class ServantConfiguration : IEntityTypeConfiguration<Servant>
{
    public void Configure(EntityTypeBuilder<Servant> e)
    {
        e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => x.UserId).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
