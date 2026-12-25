using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.ChurchManagement;

public sealed class ClassServantConfiguration : IEntityTypeConfiguration<ClassServant>
{
    public void Configure(EntityTypeBuilder<ClassServant> e)
    {
        e.HasOne<ChurchClass>().WithMany().HasForeignKey(x => x.ClassId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Servant>().WithMany().HasForeignKey(x => x.ServantId).OnDelete(DeleteBehavior.Restrict);
        e.ToTable(t => t.HasCheckConstraint("CK_ClassServants_Dates", "[ToDate] IS NULL OR [ToDate] > [FromDate]"));
        e.HasIndex(x => new { x.ClassId, x.ServantId }).IsUnique().HasFilter("[ToDate] IS NULL AND [IsDeleted] = 0");
        e.HasIndex(x => new { x.ClassId, x.ServantId, x.FromDate }).IsUnique().HasFilter("[IsDeleted] = 0");
        e.HasIndex(x => x.ServantId);
    }
}
