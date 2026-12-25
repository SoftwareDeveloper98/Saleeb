using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class HomePublicationConfiguration : IEntityTypeConfiguration<HomePublication>
{
    public void Configure(EntityTypeBuilder<HomePublication> e)
    {
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.PublishedAt });
    }
}
