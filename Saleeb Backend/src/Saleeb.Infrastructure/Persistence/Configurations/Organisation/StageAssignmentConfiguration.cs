using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class StageAssignmentConfiguration : IEntityTypeConfiguration<StageAssignment>
{
    public void Configure(EntityTypeBuilder<StageAssignment> e)
    {
        e.HasOne<Stage>().WithMany().HasForeignKey(x => x.StageId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.StageId, x.UserId });
        e.HasIndex(x => x.UserId);
    }
}
